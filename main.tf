# CoverOps Marketplace kit: Auto Scaling group on Spot with an on-demand base.
# A launch template (IMDSv2, encrypted gp3 root, Graviton by default) and an Auto Scaling group with a
# mixed instances policy: a small on-demand base that is always there, everything above it on Spot,
# spread over several instance types with the capacity-optimized strategy and capacity rebalancing.
# Apache 2.0.

locals {
  tags = merge(var.extra_tags, {
    Project     = var.project
    Environment = var.environment
    Owner       = var.owner
    CostCentre  = var.cost_centre
    ManagedBy   = "terraform"
    Kit         = "coverops/aws-spot-asg"
  })
  name = "${var.project}-${var.environment}-${var.name}"
}

data "aws_ssm_parameter" "ami" {
  count = var.ami_id == null ? 1 : 0
  name  = var.ami_ssm_parameter
}

resource "aws_launch_template" "this" {
  name_prefix            = "${local.name}-"
  image_id               = var.ami_id == null ? nonsensitive(data.aws_ssm_parameter.ami[0].value) : var.ami_id
  instance_type          = var.instance_types[0]
  vpc_security_group_ids = var.security_group_ids
  user_data              = var.user_data == null ? null : base64encode(var.user_data)
  update_default_version = true

  dynamic "iam_instance_profile" {
    for_each = var.instance_profile_name == null ? [] : [1]
    content {
      name = var.instance_profile_name
    }
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 only
    http_put_response_hop_limit = 2
  }

  block_device_mappings {
    device_name = var.root_device_name
    ebs {
      volume_size           = var.root_volume_gb
      volume_type           = "gp3"
      encrypted             = true
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags          = local.tags
  }

  tag_specifications {
    resource_type = "volume"
    tags          = local.tags
  }

  tags = local.tags
}

resource "aws_autoscaling_group" "this" {
  name                = local.name
  vpc_zone_identifier = var.subnet_ids
  min_size            = var.min_size
  max_size            = var.max_size
  desired_capacity    = var.desired_capacity
  capacity_rebalance  = true # start a replacement when AWS signals a Spot interruption risk
  target_group_arns   = var.target_group_arns
  health_check_type   = length(var.target_group_arns) > 0 ? "ELB" : "EC2"

  mixed_instances_policy {
    instances_distribution {
      on_demand_base_capacity                  = var.on_demand_base_capacity
      on_demand_percentage_above_base_capacity = var.on_demand_percentage_above_base
      on_demand_allocation_strategy            = "prioritized"
      spot_allocation_strategy                 = var.spot_allocation_strategy
    }

    launch_template {
      launch_template_specification {
        launch_template_id = aws_launch_template.this.id
        version            = "$Latest"
      }

      dynamic "override" {
        for_each = var.instance_types
        content {
          instance_type = override.value
        }
      }
    }
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  dynamic "tag" {
    for_each = merge(local.tags, { Name = local.name })
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = false # the launch template tags instances and volumes
    }
  }

  lifecycle {
    ignore_changes = [desired_capacity] # scaling policies own it after the first apply

    # Caught here, not in a variable validation, because cross-variable conditions need Terraform
    # 1.9 and this kit supports 1.6. Without it AWS rejects the group halfway through the apply.
    precondition {
      condition     = var.min_size <= var.max_size && var.desired_capacity >= var.min_size && var.desired_capacity <= var.max_size
      error_message = "Sizes must satisfy min_size <= desired_capacity <= max_size (got ${var.min_size}, ${var.desired_capacity}, ${var.max_size})."
    }

    precondition {
      condition     = var.on_demand_base_capacity <= var.max_size
      error_message = "on_demand_base_capacity (${var.on_demand_base_capacity}) cannot exceed max_size (${var.max_size}); the group would be all on-demand and could not grow."
    }
  }
}
