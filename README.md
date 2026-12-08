# ECS on EC2 Nitro Sandbox parent AMI

Packer pipeline for a public Amazon ECS-optimized Amazon Linux 2023 AMI with Nitro Sandbox host prerequisites installed. It starts from AWS's recommended regional ECS-optimized AMI, adds the supported AL2023 kernel, Nitro Enclaves CLI, and Firecracker, then publishes unencrypted AMI copies to selected AWS Regions.

## Support boundary

This image is for **self-managed ECS container instances on EC2**. It includes the ECS agent and host software needed for an operator-managed Firecracker Nitro Sandbox runtime. It does **not** enable ECS's native `ISOLATED_SANDBOX` or `CONFIDENTIAL_SANDBOX` task modes. AWS supports those task modes only on ECS Managed Instances, which use an AWS-managed Bottlerocket image. A custom AMI cannot change that service boundary. [AWS ECS sandbox requirements](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ict-getting-started.html)

For ordinary ECS on EC2, AWS already publishes and updates ECS-optimized AMIs. Use this image only when you need the additional Nitro Sandbox host components on a self-managed node. [AWS ECS AMI guidance](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ecs-optimized_AMI.html)

## Image contents

- AWS ECS-optimized AL2023 source AMI for x86_64 or arm64
- AL2023 `kernel6.18` at or above `6.18.51-120.162.amzn2023`, selected as the default boot kernel
- AWS Nitro Enclaves CLI
- Firecracker and jailer v1.18.0, checked against pinned SHA-256 values
- Configurable Nitro Sandbox memory pool, default 4 GiB
- IMDSv2 required, unencrypted EBS snapshot, and ECS agent state cleared before image capture

The memory pool reduces RAM available to ECS and other host processes. Choose an EC2 instance size with enough memory for the host, ECS tasks, and sandbox guests. The workflow allows a pool from 1 to 16 GiB.

## Build and publish

The workflow uses GitHub OIDC to assume an AWS role. It launches a temporary build instance in your subnet, creates the AMI, then copies and optionally shares it in the target Regions. The temporary build instance and copied AMIs incur AWS charges.

Run **Build and publish ECS EC2 AMI** from the Actions tab. Provide the role ARN, build Region, build subnet, target Regions (or `all-enabled`), architecture, memory-pool size, and public-sharing choice. The role must be trusted for this repository's GitHub OIDC subject and allow public SSM parameter reads, EC2 image building and copies, tagging, and image launch-permission changes. Public sharing also requires inspecting and temporarily changing EC2 image block-public-access settings in target Regions.

The resulting GitHub Release includes one JSON manifest for each successfully published Region and the regional AMI IDs. If an AWS Region's EC2 endpoint is unavailable, the workflow skips it and lists it in the release notes. Select the ID matching your Region and architecture.

## Use the image

### In the EC2 console

1. Switch to a Region with a published AMI and open **EC2 → Launch instance**.
2. Under **Application and OS Images**, choose **Community AMIs** and search for the regional AMI ID in the release manifest (or `roslaan001-ecs-ec2-nitro-sandbox`).
3. Select an enclave-capable EC2 instance type with enough memory for the ECS agent, tasks, and sandbox memory pool.
4. In **Advanced details**, enable **Nitro Enclave**. The AMI selection does not enable this instance setting.
5. Configure your VPC, security groups, IAM instance profile, and other instance settings, then launch.

For ECS cluster registration, set the cluster name in `/etc/ecs/ecs.config`, for example `ECS_CLUSTER=my-cluster`. For a production or autoscaling capacity provider, create a launch template with this AMI and `EnclaveOptions.Enabled = true`, use that launch template for an Auto Scaling group, then attach the group as an ECS EC2 capacity provider. Keep IMDSv2 enabled and use an IMDS response hop limit suitable for containers.

The AMI provides the ECS host and Nitro Sandbox components. You still operate the Firecracker sandbox launcher, guest images, networking, resource accounting, and sandbox lifecycle. Ordinary ECS tasks can run on the host; this does not make ECS place every task in a Nitro Sandbox automatically.

For native ECS Nitro Sandbox tasks, use the existing [ECS Nitro Sandboxes module](https://github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes) with ECS Managed Instances.

For the parent requirements, supported instance types, networking, guest-image preparation, and sandbox lifecycle responsibilities, see [Run Nitro Sandboxes with Firecracker](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/nitro-sandboxes-run-firecracker.html).

## Local validation

```shell
packer fmt -check -recursive packer
packer init packer/ecs-nitro-sandbox.pkr.hcl
```

Building locally requires AWS credentials and an existing build subnet. GitHub Actions performs the image build for published releases.

## License

MIT
