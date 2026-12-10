# ECS on EC2 Nitro Sandbox parent AMI

Published Amazon ECS-optimized Amazon Linux 2023 AMIs with Nitro Sandbox host prerequisites installed. **You do not need to build the AMI or run this repository's scripts to use a published image.** The Packer pipeline starts from AWS's recommended regional ECS-optimized AMI, adds the supported AL2023 kernel, Nitro Enclaves CLI, and Firecracker, then publishes unencrypted AMI copies to selected AWS Regions.

## Support boundary

This image is for **self-managed ECS container instances on EC2**. It includes the ECS agent and host software needed for an operator-managed Firecracker Nitro Sandbox runtime. It does **not** enable ECS's native `ISOLATED_SANDBOX` or `CONFIDENTIAL_SANDBOX` task modes. AWS supports those task modes only on ECS Managed Instances, which use an AWS-managed Bottlerocket image. A custom AMI cannot change that service boundary. [AWS ECS sandbox requirements](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ict-getting-started.html)

For ordinary ECS on EC2, AWS already publishes and updates ECS-optimized AMIs. Use this image only when you need the additional Nitro Sandbox host components on a self-managed node. [AWS ECS AMI guidance](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ecs-optimized_AMI.html)

## One-click Launch Template (CloudFormation)

Because `EnclaveOptions.Enabled = true` and the instance type are EC2 launch-time settings (not AMI attributes), you can create a ready-to-use ECS on EC2 Launch Template with Nitro Enclaves enabled, IMDSv2 hop limit `2`, optional `ECS_CLUSTER` user data, and automatic 33-Region AMI lookup (`amd64` / `x86_64` or `arm64` Graviton) in one click:

[![Launch Stack](https://s3.amazonaws.com/cloudformation-examples/cloudformation-launch-stack.png)](https://console.aws.amazon.com/cloudformation/home#/stacks/quickcreate?templateURL=https://roslaan-nitro-sandbox-templates.s3.eu-west-2.amazonaws.com/ecs-ec2/launch-template.yaml&stackName=ecs-ec2-nitro-sandbox-launch-template)

Switch to your target AWS Region in the console, pick `amd64` (`m8i.xlarge` default) or `arm64` (`m8g.xlarge` default), optionally provide your `EcsClusterName` and IAM instance profile, and click **Create stack**. Template source: [`cloudformation/launch-template.yaml`](cloudformation/launch-template.yaml).

## Use a published AMI

For `x86_64` and `arm64` (Graviton) with the 4 GiB default sandbox memory pool, select the AMI ID for your AWS Region. The image is public in 33 of the 34 enabled commercial AWS Regions. `me-south-1` is omitted because its EC2 endpoint timed out during publication.

| AWS Region | ECS on EC2 x86_64 AMI | ECS on EC2 arm64 (Graviton) AMI |
| --- | --- | --- |
| `af-south-1` | [`ami-0f4ee02e2d085504a`](releases/ecs-ec2-af-south-1-x86_64-20261208-1.json) | [`ami-0acd3b0c6264bf4f5`](releases/ecs-ec2-af-south-1-arm64-20261209-1.json) |
| `ap-east-1` | [`ami-01388d6be8394a332`](releases/ecs-ec2-ap-east-1-x86_64-20261208-1.json) | [`ami-051fe1303a573a9ab`](releases/ecs-ec2-ap-east-1-arm64-20261209-1.json) |
| `ap-east-2` | [`ami-0ae78e8c3c994b11c`](releases/ecs-ec2-ap-east-2-x86_64-20261208-1.json) | [`ami-078fa646c71b8f222`](releases/ecs-ec2-ap-east-2-arm64-20261209-1.json) |
| `ap-northeast-1` | [`ami-0012e40e8f852c2bf`](releases/ecs-ec2-ap-northeast-1-x86_64-20261208-1.json) | [`ami-0a5ec5f7e63cbe5d4`](releases/ecs-ec2-ap-northeast-1-arm64-20261209-1.json) |
| `ap-northeast-2` | [`ami-05dc075d29562e5fb`](releases/ecs-ec2-ap-northeast-2-x86_64-20261208-1.json) | [`ami-0c585f564b92d4037`](releases/ecs-ec2-ap-northeast-2-arm64-20261209-1.json) |
| `ap-northeast-3` | [`ami-0935f3ebe2c032c14`](releases/ecs-ec2-ap-northeast-3-x86_64-20261208-1.json) | [`ami-0e9ebd020a082a188`](releases/ecs-ec2-ap-northeast-3-arm64-20261209-1.json) |
| `ap-south-1` | [`ami-00d1426eae64421a6`](releases/ecs-ec2-ap-south-1-x86_64-20261208-1.json) | [`ami-09964376cc5875ff0`](releases/ecs-ec2-ap-south-1-arm64-20261209-1.json) |
| `ap-south-2` | [`ami-0f7ffae25211c71af`](releases/ecs-ec2-ap-south-2-x86_64-20261208-1.json) | [`ami-087efd7e14e0f48b5`](releases/ecs-ec2-ap-south-2-arm64-20261209-1.json) |
| `ap-southeast-1` | [`ami-082b9bd14d76dae6e`](releases/ecs-ec2-ap-southeast-1-x86_64-20261208-1.json) | [`ami-01a14b6e8746e1a7d`](releases/ecs-ec2-ap-southeast-1-arm64-20261209-1.json) |
| `ap-southeast-2` | [`ami-04cde28a49a4ee4b1`](releases/ecs-ec2-ap-southeast-2-x86_64-20261208-1.json) | [`ami-0ecd227599366d680`](releases/ecs-ec2-ap-southeast-2-arm64-20261209-1.json) |
| `ap-southeast-3` | [`ami-0718b61c59ff3e3e4`](releases/ecs-ec2-ap-southeast-3-x86_64-20261208-1.json) | [`ami-0cc5b8aa7acbad1b7`](releases/ecs-ec2-ap-southeast-3-arm64-20261209-1.json) |
| `ap-southeast-4` | [`ami-02c2ebd62bf5d3ac5`](releases/ecs-ec2-ap-southeast-4-x86_64-20261208-1.json) | [`ami-08f3e88bd18350880`](releases/ecs-ec2-ap-southeast-4-arm64-20261209-1.json) |
| `ap-southeast-5` | [`ami-0ca87ddfbf5f3ad7e`](releases/ecs-ec2-ap-southeast-5-x86_64-20261208-1.json) | [`ami-0e770f794087b2e12`](releases/ecs-ec2-ap-southeast-5-arm64-20261209-1.json) |
| `ap-southeast-6` | [`ami-045fa7f007283d5de`](releases/ecs-ec2-ap-southeast-6-x86_64-20261208-1.json) | [`ami-0967dc68121e13bef`](releases/ecs-ec2-ap-southeast-6-arm64-20261209-1.json) |
| `ap-southeast-7` | [`ami-0dab5e9e8a06a8099`](releases/ecs-ec2-ap-southeast-7-x86_64-20261208-1.json) | [`ami-08671232abfe7cc5b`](releases/ecs-ec2-ap-southeast-7-arm64-20261209-1.json) |
| `ca-central-1` | [`ami-0b6837d879b0aea09`](releases/ecs-ec2-ca-central-1-x86_64-20261208-1.json) | [`ami-016abf4717d99b6cc`](releases/ecs-ec2-ca-central-1-arm64-20261209-1.json) |
| `ca-west-1` | [`ami-077712e5f68ae30f4`](releases/ecs-ec2-ca-west-1-x86_64-20261208-1.json) | [`ami-0809772e48e7a6504`](releases/ecs-ec2-ca-west-1-arm64-20261209-1.json) |
| `eu-central-1` | [`ami-05da1cef36f3d2678`](releases/ecs-ec2-eu-central-1-x86_64-20261208-1.json) | [`ami-0d8093d8e4a166310`](releases/ecs-ec2-eu-central-1-arm64-20261209-1.json) |
| `eu-central-2` | [`ami-08a852884d55af210`](releases/ecs-ec2-eu-central-2-x86_64-20261208-1.json) | [`ami-0b31259fa98fa788c`](releases/ecs-ec2-eu-central-2-arm64-20261209-1.json) |
| `eu-north-1` | [`ami-0e9b3d3e30fb4f8e9`](releases/ecs-ec2-eu-north-1-x86_64-20261208-1.json) | [`ami-028b52cef5483f6ce`](releases/ecs-ec2-eu-north-1-arm64-20261209-1.json) |
| `eu-south-1` | [`ami-03370149f45e1a096`](releases/ecs-ec2-eu-south-1-x86_64-20261208-1.json) | [`ami-082c2d1040e397b4f`](releases/ecs-ec2-eu-south-1-arm64-20261209-1.json) |
| `eu-south-2` | [`ami-047d328e92a9f52e7`](releases/ecs-ec2-eu-south-2-x86_64-20261208-1.json) | [`ami-0c36e960ffe734e86`](releases/ecs-ec2-eu-south-2-arm64-20261209-1.json) |
| `eu-west-1` | [`ami-07fbc305109997ccc`](releases/ecs-ec2-eu-west-1-x86_64-20261208-1.json) | [`ami-0b447e6663638d1e3`](releases/ecs-ec2-eu-west-1-arm64-20261209-1.json) |
| `eu-west-2` | [`ami-0df7bde2715d9183a`](releases/ecs-ec2-eu-west-2-x86_64-20261208-1.json) | [`ami-0c9d531258c461a7f`](releases/ecs-ec2-eu-west-2-arm64-20261209-1.json) |
| `eu-west-3` | [`ami-0ff0dfa7d302cc1ff`](releases/ecs-ec2-eu-west-3-x86_64-20261208-1.json) | [`ami-0f92a8fc08d381306`](releases/ecs-ec2-eu-west-3-arm64-20261209-1.json) |
| `il-central-1` | [`ami-041a23b0b313687d9`](releases/ecs-ec2-il-central-1-x86_64-20261208-1.json) | [`ami-0ab2d1693613e43c0`](releases/ecs-ec2-il-central-1-arm64-20261209-1.json) |
| `me-central-1` | [`ami-0ff6452fc8b9055cc`](releases/ecs-ec2-me-central-1-x86_64-20261208-1.json) | [`ami-0ca3d4f9dd2bf2516`](releases/ecs-ec2-me-central-1-arm64-20261209-1.json) |
| `mx-central-1` | [`ami-02e2e26c225c69c2b`](releases/ecs-ec2-mx-central-1-x86_64-20261208-1.json) | [`ami-0ad858333e98b6b14`](releases/ecs-ec2-mx-central-1-arm64-20261209-1.json) |
| `sa-east-1` | [`ami-0ce3297871a785225`](releases/ecs-ec2-sa-east-1-x86_64-20261208-1.json) | [`ami-0ec42b7cc82b7ddc1`](releases/ecs-ec2-sa-east-1-arm64-20261209-1.json) |
| `us-east-1` | [`ami-0d71cebea46d4f603`](releases/ecs-ec2-us-east-1-x86_64-20261208-1.json) | [`ami-0ca721b014f4b38e8`](releases/ecs-ec2-us-east-1-arm64-20261209-1.json) |
| `us-east-2` | [`ami-075e9aeb8a62ba73c`](releases/ecs-ec2-us-east-2-x86_64-20261208-1.json) | [`ami-06665c0049ed5a721`](releases/ecs-ec2-us-east-2-arm64-20261209-1.json) |
| `us-west-1` | [`ami-0dfa2899ba1db84d6`](releases/ecs-ec2-us-west-1-x86_64-20261208-1.json) | [`ami-039fc6d348f74f4cd`](releases/ecs-ec2-us-west-1-arm64-20261209-1.json) |
| `us-west-2` | [`ami-0c5a236882db2161f`](releases/ecs-ec2-us-west-2-x86_64-20261208-1.json) | [`ami-014f682133697d30a`](releases/ecs-ec2-us-west-2-arm64-20261209-1.json) |

### In the EC2 console

1. Switch to a Region with a published AMI and open **EC2 → Launch instance**.
2. Under **Application and OS Images**, choose **Community AMIs** and search for the regional AMI ID from the table above (or `Roslaan-ECS-EC2-Nitro-Sandbox-AL2023`).
3. Select an enclave-capable EC2 instance type with enough memory for the ECS agent, tasks, and sandbox memory pool.
4. In **Advanced details**, enable **Nitro Enclave**. The AMI selection does not enable this instance setting.
5. Configure your VPC, security groups, IAM instance profile, and other instance settings, then launch.

For ECS cluster registration, set the cluster name in `/etc/ecs/ecs.config`, for example `ECS_CLUSTER=my-cluster`. For a production or autoscaling capacity provider, create a launch template with this AMI and `EnclaveOptions.Enabled = true`, use that launch template for an Auto Scaling group, then attach the group as an ECS EC2 capacity provider. Keep IMDSv2 enabled and use an IMDS response hop limit suitable for containers.

The AMI provides the ECS host and Nitro Sandbox components. You still operate the Firecracker sandbox launcher, guest images, networking, resource accounting, and sandbox lifecycle. Ordinary ECS tasks can run on the host; this does not make ECS place every task in a Nitro Sandbox automatically.

For native ECS Nitro Sandbox tasks, use the existing [ECS Nitro Sandboxes module](https://github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes) with ECS Managed Instances.

For the parent requirements, supported instance types, networking, guest-image preparation, and sandbox lifecycle responsibilities, see [Run Nitro Sandboxes with Firecracker](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/nitro-sandboxes-run-firecracker.html).

### With Terraform

Pin your Region's AMI ID from the table above (or look it up with `data "aws_ami"` filtering `name = "Roslaan-ECS-EC2-Nitro-Sandbox-AL2023-x86_64-*"`):

```hcl
resource "aws_launch_template" "ecs_nitro" {
  name_prefix   = "ecs-nitro-sandbox-"
  image_id      = "ami-0df7bde2715d9183a" # eu-west-2 (replace for your Region)
  instance_type = "m8i.xlarge"            # enclave-capable x86_64 instance

  enclave_options {
    enabled = true
  }

  iam_instance_profile {
    arn = aws_iam_instance_profile.ecs_node.arn
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    echo "ECS_CLUSTER=${aws_ecs_cluster.this.name}" >> /etc/ecs/ecs.config
  EOF
  )
}

resource "aws_autoscaling_group" "ecs_nitro" {
  vpc_zone_identifier = var.subnet_ids
  min_size            = 1
  max_size            = 3
  desired_capacity    = 1

  launch_template {
    id      = aws_launch_template.ecs_nitro.id
    version = "$Latest"
  }
}

resource "aws_ecs_capacity_provider" "ecs_nitro" {
  name = "ecs-nitro-sandbox"

  auto_scaling_group_provider {
    auto_scaling_group_arn = aws_autoscaling_group.ecs_nitro.arn
  }
}
```

### Other IaC tools and AWS SDKs

All IaC tools and AWS SDKs configure the same EC2 launch template and Auto Scaling group settings:

| Tool | Nitro Enclaves setting | Key notes |
| --- | --- | --- |
| **AWS CDK** | `LaunchTemplate` / `CfnLaunchTemplate` with `enclaveOptions: { enabled: true }` | Pass `machineImage: MachineImage.genericLinux({ '<region>': '<ami-id>' })` and write `ECS_CLUSTER=<name>` to `/etc/ecs/ecs.config` in user data. |
| **Pulumi** | `aws.ec2.LaunchTemplate` with `enclaveOptions: { enabled: true }` | Attach to `aws.autoscaling.Group` and `aws.ecs.CapacityProvider` with IMDSv2 hop limit `2`. |
| **CloudFormation** | `AWS::EC2::LaunchTemplate` with `EnclaveOptions: { Enabled: true }` | Reference from `AWS::AutoScaling::AutoScalingGroup` and `AWS::ECS::CapacityProvider`; set `ECS_CLUSTER` in `UserData`. |
| **AWS SDKs** (`boto3`, JS, Go) | `create_launch_template` / `run_instances` with `EnclaveOptions={'Enabled': True}` | Include an ECS instance profile, `MetadataOptions` with IMDSv2, and `ECS_CLUSTER` in base64 `UserData`. |

## Image contents

- AWS ECS-optimized AL2023 source AMI for x86_64 or arm64
- AL2023 `kernel6.18` at or above `6.18.51-120.162.amzn2023`, selected as the default boot kernel
- AWS Nitro Enclaves CLI
- Firecracker and jailer v1.18.0, checked against pinned SHA-256 values
- Configurable Nitro Sandbox memory pool, default 4 GiB
- IMDSv2 required, unencrypted EBS snapshot, and ECS agent state cleared before image capture

The memory pool reduces RAM available to ECS and other host processes. Choose an EC2 instance size with enough memory for the host, ECS tasks, and sandbox guests. The workflow allows a pool of `1`, `2`, `4`, `8`, or `16` GiB.

## Build your own AMI

If you want to build a custom variant (for example `arm64`, a different memory-pool size, or a private/encrypted AMI), fork this repository and run the GitHub Actions workflow in your fork, or run `./scripts/build-ami.sh` locally with your own AWS credentials and build subnet.

The workflow uses GitHub OIDC to assume an AWS role. It launches a temporary build instance in your subnet, creates the AMI, then copies and optionally shares it in the target Regions. The temporary build instance and copied AMIs incur AWS charges.

Run **Build and publish ECS EC2 AMI** from the Actions tab. Provide the role ARN, build Region, build subnet, target Regions (or `all-enabled`), architecture, memory-pool size, and public-sharing choice. The role must be trusted for this repository's GitHub OIDC subject and allow public SSM parameter reads, EC2 image building and copies, tagging, and image launch-permission changes. Public sharing also requires inspecting and temporarily changing EC2 image block-public-access settings in target Regions.

The workflow writes one JSON manifest per successfully published Region under `releases/` and attaches them to a GitHub Release. If an AWS Region's EC2 endpoint is unavailable, the workflow skips it and lists it in the release notes.

## Local validation

```shell
packer fmt -check -recursive packer
packer init packer/ecs-nitro-sandbox.pkr.hcl
```

Building locally requires AWS credentials and an existing build subnet. GitHub Actions performs the image build for published releases.

## License

MIT
