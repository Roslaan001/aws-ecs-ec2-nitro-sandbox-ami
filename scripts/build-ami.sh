#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
aws_region="${AWS_REGION:-}"
architecture="${ARCH:-x86_64}"
subnet_id="${BUILD_SUBNET_ID:-}"
source_cidr="${BUILD_SOURCE_CIDR:-}"
ami_version="${AMI_VERSION:-$(date -u +%Y%m%d)}"
firecracker_version="${FIRECRACKER_VERSION:-1.18.0}"
memory_pool_gib="${SANDBOX_MEMORY_POOL_GIB:-4}"

if [[ -z "${aws_region}" || -z "${subnet_id}" ]]; then
  echo "Set AWS_REGION and BUILD_SUBNET_ID." >&2
  exit 2
fi
if [[ ! "${architecture}" =~ ^(x86_64|arm64)$ ]]; then
  echo "ARCH must be x86_64 or arm64." >&2
  exit 2
fi
if [[ -z "${source_cidr}" ]]; then
  public_ip="$(curl --fail --silent --show-error https://checkip.amazonaws.com | tr -d '\r\n')"
  source_cidr="${public_ip}/32"
fi
if [[ ! "${source_cidr}" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/32$ ]]; then
  echo "BUILD_SOURCE_CIDR must be a single IPv4 /32." >&2
  exit 2
fi

build_instance_type="${BUILD_INSTANCE_TYPE:-}"
if [[ -z "${build_instance_type}" ]]; then
  if [[ "${architecture}" == "arm64" ]]; then
    build_instance_type="m7g.large"
  else
    build_instance_type="m7i.large"
  fi
fi

for tool in aws packer jq curl; do
  command -v "${tool}" >/dev/null || { echo "Missing required tool: ${tool}" >&2; exit 2; }
done

cd "${repo_root}"
config="packer/ecs-nitro-sandbox.pkr.hcl"
packer init "${config}"
packer fmt -check "${config}"
packer validate \
  -var="aws_region=${aws_region}" \
  -var="architecture=${architecture}" \
  -var="build_instance_type=${build_instance_type}" \
  -var="build_subnet_id=${subnet_id}" \
  -var="build_source_cidr=${source_cidr}" \
  -var="ami_version=${ami_version}" \
  -var="firecracker_version=${firecracker_version}" \
  -var="sandbox_memory_pool_gib=${memory_pool_gib}" \
  "${config}"

mkdir -p build releases
packer build \
  -var="aws_region=${aws_region}" \
  -var="architecture=${architecture}" \
  -var="build_instance_type=${build_instance_type}" \
  -var="build_subnet_id=${subnet_id}" \
  -var="build_source_cidr=${source_cidr}" \
  -var="ami_version=${ami_version}" \
  -var="firecracker_version=${firecracker_version}" \
  -var="sandbox_memory_pool_gib=${memory_pool_gib}" \
  "${config}" | tee build/packer.log

ami_id="$(jq -er '.builds | last | .artifact_id | split(":")[-1]' build/manifest.json)"
base_ami_parameter="/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id"
if [[ "${architecture}" == "arm64" ]]; then
  base_ami_parameter="/aws/service/ecs/optimized-ami/amazon-linux-2023/arm64/recommended/image_id"
fi
base_ami_id="$(aws ssm get-parameter --region "${aws_region}" --name "${base_ami_parameter}" --query Parameter.Value --output text)"
image_name="$(aws ec2 describe-images --region "${aws_region}" --image-ids "${ami_id}" --query 'Images[0].Name' --output text)"
encrypted="$(aws ec2 describe-images --region "${aws_region}" --image-ids "${ami_id}" --query 'Images[0].BlockDeviceMappings[].Ebs.Encrypted' --output text)"
if [[ "${encrypted}" == *True* ]]; then
  echo "Public AMI snapshots must be unencrypted." >&2
  exit 1
fi

manifest="releases/ecs-ec2-${aws_region}-${architecture}-${ami_version}.json"
jq -n \
  --arg variant "ecs-ec2" \
  --arg region "${aws_region}" \
  --arg architecture "${architecture}" \
  --arg ami_id "${ami_id}" \
  --arg ami_name "${image_name}" \
  --arg source_ami_id "${base_ami_id}" \
  --arg ami_version "${ami_version}" \
  --arg firecracker_version "${firecracker_version}" \
  --arg memory_pool_gib "${memory_pool_gib}" \
  --arg built_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  '{variant:$variant,region:$region,architecture:$architecture,ami_version:$ami_version,ami_id:$ami_id,ami_name:$ami_name,source_ami_id:$source_ami_id,firecracker_version:$firecracker_version,sandbox_memory_pool_gib:($memory_pool_gib|tonumber),public:false,encrypted:false,built_at:$built_at}' \
  > "${manifest}"

echo "AMI_ID=${ami_id}"
echo "MANIFEST=${manifest}"
