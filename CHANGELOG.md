# Changelog

Semantic versions. Every release lists its sandbox test result.

## Unreleased
- The group's sizes are checked before anything is created: `min_size <= desired_capacity <= max_size`, and `on_demand_base_capacity <= max_size`. A typo used to get as far as the apply and be rejected by AWS halfway through. (A resource precondition, not a variable validation, because cross-variable conditions need Terraform 1.9 and this kit supports 1.6.)
- `min_size`, `max_size`, `desired_capacity`, `on_demand_base_capacity` reject negative numbers; `root_volume_gb` is limited to 8–16384 GB, since a root volume smaller than the AMI's snapshot stops every instance from starting.
- New `terraform test` file: the launch template's IMDSv2 and encryption defaults, the mixed instances policy, the ELB health check switch and the size guard, in plan mode against a mocked provider.
- No change to what is created.
- Sandbox test: **not run yet** (the resources are unchanged; `terraform test` passes offline).

## 0.1.0 (2026-12-05)
- First release: a launch template (IMDSv2, encrypted gp3 root, Amazon Linux 2023 arm64) and an Auto Scaling group with a mixed instances policy: an on-demand base, Spot above it over several instance types with the capacity-optimized strategy, capacity rebalancing and rolling instance refresh.
- Sandbox test: **not run yet**.
