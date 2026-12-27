# Auto Scaling group on Spot

A CoverOps Marketplace kit. Spot instances cost up to 70–90% less than on-demand, but one instance type in one zone can be taken back at any time. This kit builds an **Auto Scaling group with a mixed instances policy**: a small on-demand base that is always there, everything above it on **Spot across several instance types** (capacity-optimized), with capacity rebalancing so a replacement starts before an interruption. The launch template uses IMDSv2, an encrypted gp3 root volume and Graviton (arm64) by default. Terraform ≥ 1.6 or OpenTofu ≥ 1.6, AWS provider 6.x. Apache 2.0.

> Status: **v0.1.0, tested on 2026-12-11**: applied, re-planned with no changes and destroyed on a sandbox AWS account (ap-south-1), nothing left behind. Run `terraform plan` before you apply it to your account.

## What it creates

| Resource | Why | Cost |
|---|---|---|
| Launch template: latest Amazon Linux 2023 arm64 (or your AMI), IMDSv2 only, encrypted gp3 root | Safe defaults for every instance | Free |
| Auto Scaling group, mixed instances: `on_demand_base_capacity` on-demand, the rest Spot over 4 instance types | Cheap capacity that survives interruptions | The instances (see below) |
| Capacity rebalancing and rolling instance refresh | Replacements start early; template changes roll out gradually | Free |

**Estimated monthly cost: about ₹1,500–₹3,000** (estimate, at AWS list prices in Mumbai, defaults: one on-demand `t4g.medium` about ₹1,400 plus 20 GB gp3, up to two Spot instances at roughly a third of on-demand). Spot prices move; `max_size` caps the count.

## Mandatory tags
The group, launch template, instances and volumes carry `Project`, `Environment`, `Owner`, `CostCentre`, `ManagedBy` and `Kit`.

## Before you apply
- **Spot instances can be stopped with a two-minute warning.** Run only work that tolerates that above the on-demand base: stateless web servers behind a load balancer, queue workers, CI runners. Keep state in a database or S3, not on the instance.
- All `instance_types` must match the AMI's architecture (arm64 by default). For x86 set `ami_ssm_parameter` to `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64` and use types like `t3.medium`, `m6i.large`.
- Use subnets in two or more availability zones: more zones mean more Spot pools.
- Accounts that never used Spot may need the `AWSServiceRoleForEC2Spot` service-linked role; AWS usually creates it on first use.

## Use

```hcl
module "workers" {
  source = "github.com/Cover-Ops/terraform-aws-spot-asg?ref=v0.1.0"

  project     = "acme"
  environment = "production"
  owner       = "platform@acme.example"
  name        = "workers"
  subnet_ids  = ["subnet-0aaa", "subnet-0bbb"]
}
```

Full example: [`examples/basic`](examples/basic).

## Inputs

| Name | Description | Default |
|---|---|---|
| `project` | Short name of the product or company, used in names and the Project tag (lowercase, digits, hyphens). | required |
| `environment` | Which environment this is: production, staging or development. | required |
| `owner` | Who answers for spend on what this kit manages: a team or a person's email. Goes in the Owner tag. | required |
| `cost_centre` | Cost centre or budget line for the CostCentre tag, e.g. engineering. | `engineering` |
| `name` | Short name of the workload, e.g. web or workers. Used in resource names. | `app` |
| `subnet_ids` | Subnets for the instances, ideally private ones in two or more availability zones (more zones = more Spot capacity). | required |
| `security_group_ids` | Security groups for the instances. | `[]` |
| `instance_types` | Instance types the group may use, in order of preference for on-demand. Several similar sizes give Spot more pools. All must match the AMI's architecture. | `["t4g.medium", "m7g.medium", "m6g.medium", "c7g.large"]` |
| `ami_id` | AMI for the instances. null uses the latest Amazon Linux 2023 from ami_ssm_parameter. | `null` |
| `ami_ssm_parameter` | Public SSM parameter holding the AMI ID when ami_id is null. The default is Amazon Linux 2023 for Graviton (arm64). | `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64` |
| `root_device_name` | Root device name of the AMI (Amazon Linux 2023: /dev/xvda). | `/dev/xvda` |
| `root_volume_gb` | Size of each instance's encrypted gp3 root volume, in GB. Must be at least as big as the AMI's snapshot (Amazon Linux 2023: 8 GB). | `20` |
| `user_data` | Startup script for the instances (plain text; the kit base64-encodes it). null for none. | `null` |
| `instance_profile_name` | IAM instance profile for the instances, e.g. one with AmazonSSMManagedInstanceCore. null for none. | `null` |
| `target_group_arns` | Load balancer target groups to register the instances in. Health checks then come from the load balancer. | `[]` |
| `min_size` | Fewest instances. | `1` |
| `max_size` | Most instances. Caps the cost. | `3` |
| `desired_capacity` | Instances at first apply. Must be between min_size and max_size. Later changes by scaling policies are kept. | `1` |
| `on_demand_base_capacity` | Instances that are always on-demand (never interrupted), at most max_size. The rest follow on_demand_percentage_above_base. | `1` |
| `on_demand_percentage_above_base` | Percent of instances above the base that are on-demand. 0 means all of them are Spot. | `0` |
| `spot_allocation_strategy` | How Spot instances are picked: capacity-optimized (pools least likely to be interrupted) or price-capacity-optimized (also weighs price). | `capacity-optimized` |
| `extra_tags` | More tags to add to everything this kit creates. | `{}` |

## Outputs
`tags`, `autoscaling_group_name`, `launch_template_id`.

## Before you destroy
Destroy **terminates every instance in the group** and deletes their root volumes. Copy anything you need off them first, and drain them from the load balancer.

## Good to know
- Add scaling policies to `autoscaling_group_name` (e.g. target tracking on CPU); `desired_capacity` changes they make are kept on the next apply.
- Changing the launch template starts a rolling instance refresh (50% stay healthy).
- On-demand instances follow the order of `instance_types`; put your preferred type first.
- Sizes are checked before anything is created: `min_size <= desired_capacity <= max_size` and `on_demand_base_capacity <= max_size`, so a typo fails the plan instead of the apply.
- `terraform test` checks the launch template's defaults, the mixed instances policy and the size guard offline, with a mocked provider and no AWS account.

## Support
Open an issue on GitHub. Want Coverops engineers to apply it for you? See the setup service on marketplace.coverops.dev.

## Trademarks
Not affiliated with, endorsed by or sponsored by the owners of AWS, Terraform, OpenTofu and GitHub. These names are used only to describe what the kit works with; any trademarks belong to their owners.
