#!/usr/bin/env bash
set -euo pipefail
export AWS_RETRY_MODE="${AWS_RETRY_MODE:-standard}"
export AWS_MAX_ATTEMPTS="${AWS_MAX_ATTEMPTS:-2}"

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_region="${SOURCE_REGION:-${AWS_REGION:-}}"
source_manifest="${SOURCE_MANIFEST:-}"
target_regions_input="${TARGET_REGIONS:-all-enabled}"
publish_public="${PUBLISH_PUBLIC:-true}"
skip_unavailable_regions="${SKIP_UNAVAILABLE_REGIONS:-true}"

aws_cli() {
  aws --cli-connect-timeout 5 --cli-read-timeout 30 "$@"
}

if [[ -z "${source_region}" || -z "${source_manifest}" || ! -f "${source_manifest}" ]]; then
  echo "Set SOURCE_REGION and SOURCE_MANIFEST to the built AMI manifest." >&2
  exit 2
fi
if [[ "${publish_public}" != "true" && "${publish_public}" != "false" ]]; then
  echo "PUBLISH_PUBLIC must be true or false." >&2
  exit 2
fi
if [[ "${skip_unavailable_regions}" != "true" && "${skip_unavailable_regions}" != "false" ]]; then
  echo "SKIP_UNAVAILABLE_REGIONS must be true or false." >&2
  exit 2
fi

source_ami_id="$(jq -er '.ami_id' "${source_manifest}")"
source_ami_name="$(jq -er '.ami_name' "${source_manifest}")"
architecture="$(jq -er '.architecture' "${source_manifest}")"
variant="$(jq -er '.variant' "${source_manifest}")"
version_stamp="$(jq -er '.ami_version' "${source_manifest}")"
if [[ ! "${version_stamp}" =~ ^[0-9]{8}(-[0-9]+)?$ ]]; then
  echo "ami_version must start with YYYYMMDD and may include a run ID." >&2
  exit 2
fi

if [[ "${target_regions_input}" == "all-enabled" ]]; then
  regions_text="$(aws_cli ec2 describe-regions --region "${source_region}" --all-regions --query 'Regions[?OptInStatus==`opt-in-not-required` || OptInStatus==`opted-in`].RegionName' --output text)"
  mapfile -t target_regions < <(tr '\t' '\n' <<< "${regions_text}")
else
  IFS=',' read -r -a target_regions <<< "${target_regions_input}"
fi
if (( ${#target_regions[@]} == 0 )); then
  echo "No enabled target Regions found." >&2
  exit 2
fi

current_region=""
restore_public_block=false
restore_region_block() {
  if [[ "${restore_public_block}" == "true" ]]; then
    aws_cli ec2 enable-image-block-public-access --region "${current_region}" --image-block-public-access-state block-new-sharing >/dev/null || true
    restore_public_block=false
  fi
}
trap restore_region_block EXIT

for target_region in "${target_regions[@]}"; do
  target_region="$(xargs <<< "${target_region}")"
  if [[ ! "${target_region}" =~ ^[a-z]{2}(-[a-z]+)+-[0-9]+$ ]]; then
    echo "Invalid Region name: ${target_region}" >&2
    exit 2
  fi

  if [[ "${target_region}" != "${source_region}" ]]; then
    probe_error_file="$(mktemp)"
    if ! aws_cli ec2 describe-images --region "${target_region}" --owners self --max-items 1 --query 'Images[0].ImageId' --output text >/dev/null 2>"${probe_error_file}"; then
      probe_error="$(cat "${probe_error_file}")"
      rm -f "${probe_error_file}"
      if [[ "${skip_unavailable_regions}" == "true" && "${probe_error}" =~ (Connect.timeout|Read.timeout|Could.not.connect.to.endpoint|Could.not.resolve.host|EndpointConnectionError|ServiceUnavailable) ]]; then
        echo "SKIPPED_REGION=${target_region} reason=EC2 endpoint unavailable"
        continue
      fi
      printf '%s\n' "${probe_error}" >&2
      exit 1
    fi
    rm -f "${probe_error_file}"
  fi

  if [[ "${target_region}" == "${source_region}" ]]; then
    target_ami_id="${source_ami_id}"
    target_ami_name="${source_ami_name}"
  else
    target_ami_name="${source_ami_name}-copy-${source_ami_id}"
    target_ami_id="$(aws_cli ec2 describe-images --region "${target_region}" --owners self --filters "Name=name,Values=${target_ami_name}" --query 'Images[0].ImageId' --output text)"
    if [[ "${target_ami_id}" == "None" || -z "${target_ami_id}" ]]; then
      target_ami_id="$(aws_cli ec2 copy-image --region "${target_region}" --source-region "${source_region}" --source-image-id "${source_ami_id}" --name "${target_ami_name}" --description "${variant} Nitro Sandbox parent AMI copied from ${source_region}" --query ImageId --output text)"
    fi
    aws_cli ec2 wait image-available --region "${target_region}" --image-ids "${target_ami_id}"
  fi

  encrypted_volumes="$(aws_cli ec2 describe-images --region "${target_region}" --image-ids "${target_ami_id}" --query 'Images[0].BlockDeviceMappings[].Ebs.Encrypted' --output text)"
  if [[ "${publish_public}" == "true" && "${encrypted_volumes}" == *True* ]]; then
    echo "${target_ami_id} in ${target_region} has encrypted snapshots and cannot be public." >&2
    exit 1
  fi

  if [[ "${publish_public}" == "true" ]]; then
    current_region="${target_region}"
    block_state="$(aws_cli ec2 get-image-block-public-access-state --region "${target_region}" --query ImageBlockPublicAccessState --output text)"
    if [[ "${block_state}" == "block-new-sharing" ]]; then
      aws_cli ec2 disable-image-block-public-access --region "${target_region}"
      restore_public_block=true
      deadline=$((SECONDS + 600))
      until [[ "$(aws_cli ec2 get-image-block-public-access-state --region "${target_region}" --query ImageBlockPublicAccessState --output text)" == "unblocked" ]]; do
        if (( SECONDS >= deadline )); then
          echo "Timed out waiting to disable AMI sharing block in ${target_region}." >&2
          exit 1
        fi
        sleep 15
      done
    fi
    aws_cli ec2 modify-image-attribute --region "${target_region}" --image-id "${target_ami_id}" --launch-permission 'Add=[{Group=all}]'
    is_public="$(aws_cli ec2 describe-images --region "${target_region}" --image-ids "${target_ami_id}" --query 'Images[0].Public' --output text)"
    if [[ "${is_public}" != "True" ]]; then
      echo "AMI ${target_ami_id} did not become public in ${target_region}." >&2
      exit 1
    fi
    restore_region_block
  fi

  manifest_path="${repo_root}/releases/${variant}-${target_region}-${architecture}-${version_stamp}.json"
  jq --arg region "${target_region}" --arg ami_id "${target_ami_id}" --arg ami_name "${target_ami_name}" --arg published_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg source_region "${source_region}" --arg source_ami_id "${source_ami_id}" --argjson public "${publish_public}" '. + {region:$region,ami_id:$ami_id,ami_name:$ami_name,public:$public,published_at:$published_at} | if $region == $source_region then del(.copied_from_region,.copied_from_ami_id) else . + {copied_from_region:$source_region,copied_from_ami_id:$source_ami_id} end' "${source_manifest}" > "${manifest_path}.tmp"
  mv "${manifest_path}.tmp" "${manifest_path}"
  echo "REGION_AMI_ID=${target_region}=${target_ami_id}"
  echo "MANIFEST=releases/$(basename "${manifest_path}")"
done
