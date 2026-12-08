#!/usr/bin/env bash
set -euo pipefail

required_kernel="6.18.51-120.162.amzn2023"
release_base="https://github.com/firecracker-microvm/firecracker/releases/download/v${FIRECRACKER_VERSION}"
archive="/tmp/firecracker-v${FIRECRACKER_VERSION}-${FIRECRACKER_ARCH}.tgz"
checksum_file="${archive}.sha256.txt"

# AL2023 already provides curl-minimal. Installing curl alongside it causes a
# package conflict, so use the preinstalled curl-minimal binary.
dnf install -y aws-nitro-enclaves-cli kernel6.18 tar gzip

installed_kernel="$(rpm -q --qf '%{VERSION}-%{RELEASE}' kernel6.18 | sort -V | tail -n 1)"
if [[ "$(printf '%s\n' "${required_kernel}" "${installed_kernel}" | sort -V | head -n 1)" != "${required_kernel}" ]]; then
  echo "kernel6.18 ${installed_kernel} is older than required ${required_kernel}" >&2
  exit 1
fi

kernel_release="$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}' kernel6.18 | sort -V | tail -n 1)"
kernel_image="/boot/vmlinuz-${kernel_release}"
test -s "${kernel_image}"
grubby --set-default "${kernel_image}"
grubby --update-kernel=ALL --args="nitro_enclaves.mempool=${SANDBOX_MEMORY_POOL_GIB}G@0"

curl --fail --location --silent --show-error "${release_base}/firecracker-v${FIRECRACKER_VERSION}-${FIRECRACKER_ARCH}.tgz" --output "${archive}"
printf '%s  %s\n' "${FIRECRACKER_SHA256}" "${archive}" | sha256sum --check --status

tar -xzf "${archive}" -C /tmp
release_dir="/tmp/release-v${FIRECRACKER_VERSION}-${FIRECRACKER_ARCH}"
install -m 0755 "${release_dir}/firecracker-v${FIRECRACKER_VERSION}-${FIRECRACKER_ARCH}" /usr/local/bin/firecracker
install -m 0755 "${release_dir}/jailer-v${FIRECRACKER_VERSION}-${FIRECRACKER_ARCH}" /usr/local/bin/jailer

firecracker --version
jailer --version
nitro-cli --version

if [[ "${IMAGE_FAMILY}" == "ecs-ec2" ]]; then
  # The source AMI's agent may have registered this temporary build instance.
  systemctl stop ecs || true
  rm -f /var/lib/ecs/data/agent.db
  install -d -m 0755 /var/lib/ecs/data
  systemctl enable ecs
fi

rm -rf "${release_dir}" "${archive}"
dnf clean all
