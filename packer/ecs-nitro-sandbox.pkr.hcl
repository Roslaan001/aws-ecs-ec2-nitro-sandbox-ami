packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = "= 1.8.4"
    }
  }
}

variable "aws_region" { type = string }

variable "architecture" {
  type = string
  validation {
    condition     = contains(["x86_64", "arm64"], var.architecture)
    error_message = "Architecture must be x86_64 or arm64."
  }
}

variable "build_instance_type" { type = string }
variable "build_subnet_id" { type = string }
variable "build_source_cidr" { type = string }
variable "ami_version" { type = string }

variable "firecracker_version" {
  type    = string
  default = "1.18.0"
}

variable "sandbox_memory_pool_gib" {
  type    = number
  default = 4
  validation {
    condition     = var.sandbox_memory_pool_gib >= 1 && var.sandbox_memory_pool_gib <= 16 && floor(var.sandbox_memory_pool_gib) == var.sandbox_memory_pool_gib
    error_message = "Sandbox memory pool must be a whole number from 1 to 16 GiB."
  }
}

locals {
  ecs_ami_parameter  = var.architecture == "arm64" ? "/aws/service/ecs/optimized-ami/amazon-linux-2023/arm64/recommended/image_id" : "/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id"
  firecracker_arch   = var.architecture == "arm64" ? "aarch64" : "x86_64"
  firecracker_sha256 = var.architecture == "arm64" ? "2a6130ff0338901ff9d7fbd73ce046c6b1c6123889dc84a34d678aa53bd0c0c2" : "1ac8eec866dd5eea14efecf6323e22b23eea24054545338a5b34bc5bca6623cd"
}

data "amazon-parameterstore" "base_ami" {
  name   = local.ecs_ami_parameter
  region = var.aws_region
}

source "amazon-ebs" "ecs_nitro_sandbox" {
  region                                = var.aws_region
  source_ami                            = data.amazon-parameterstore.base_ami.value
  instance_type                         = var.build_instance_type
  subnet_id                             = var.build_subnet_id
  associate_public_ip_address           = true
  temporary_security_group_source_cidrs = [var.build_source_cidr]
  ssh_username                          = "ec2-user"
  ssh_timeout                           = "20m"
  ssh_clear_authorized_keys             = true
  ami_name                              = "Roslaan-ECS-EC2-Nitro-Sandbox-AL2023-${var.architecture}-${var.ami_version}"
  ami_description                       = "Amazon ECS-optimized AL2023 with Nitro Sandbox kernel support and Firecracker ${var.firecracker_version}; memory pool ${var.sandbox_memory_pool_gib} GiB"
  imds_support                          = "v2.0"
  ena_support                           = true
  encrypt_boot                          = false

  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = false
    delete_on_termination = true
  }

  run_tags = {
    Name        = "packer-ecs-nitro-sandbox-${var.ami_version}"
    ManagedBy   = "Packer"
    ImageFamily = "ecs-ec2-nitro-sandbox"
  }

  tags = {
    Name                 = "Roslaan-ECS-EC2-Nitro-Sandbox-AL2023-${var.architecture}-${var.ami_version}"
    ManagedBy            = "Packer"
    ImageFamily          = "ecs-ec2-nitro-sandbox"
    Architecture         = var.architecture
    BaseAMI              = "{{ .SourceAMI }}"
    FirecrackerVersion   = var.firecracker_version
    SandboxMemoryPoolGiB = format("%d", var.sandbox_memory_pool_gib)
  }
}

build {
  sources = ["source.amazon-ebs.ecs_nitro_sandbox"]

  provisioner "shell" {
    script          = "${path.root}/../scripts/provision.sh"
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} sudo -E bash '{{ .Path }}'"
    environment_vars = [
      "ARCHITECTURE=${var.architecture}",
      "FIRECRACKER_ARCH=${local.firecracker_arch}",
      "FIRECRACKER_VERSION=${var.firecracker_version}",
      "FIRECRACKER_SHA256=${local.firecracker_sha256}",
      "SANDBOX_MEMORY_POOL_GIB=${var.sandbox_memory_pool_gib}",
      "IMAGE_FAMILY=ecs-ec2"
    ]
  }

  post-processor "manifest" {
    output     = "${path.root}/../build/manifest.json"
    strip_path = true
    custom_data = {
      image_family = "ecs-ec2-nitro-sandbox"
    }
  }
}
