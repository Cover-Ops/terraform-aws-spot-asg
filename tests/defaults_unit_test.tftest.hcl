# Offline check of the launch template's safe defaults, the mixed instances policy and the size
# guard: terraform test. Plan only, with a mocked provider, so it needs no AWS account.
# Needs Terraform 1.7+ for mock_provider; the module itself still works on 1.6.

mock_provider "aws" {}

variables {
  project     = "acme"
  environment = "production"
  owner       = "platform@acme.example"
  subnet_ids  = ["subnet-0aaa", "subnet-0bbb"]
  ami_id      = "ami-0123456789abcdef0"
}

run "launch_template_defaults_are_safe" {
  command = plan

  assert {
    condition     = aws_launch_template.this.metadata_options[0].http_tokens == "required"
    error_message = "The launch template must require IMDSv2."
  }

  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].ebs[0].encrypted == "true"
    error_message = "The root volume must be encrypted."
  }

  assert {
    condition     = aws_launch_template.this.block_device_mappings[0].ebs[0].volume_type == "gp3"
    error_message = "The root volume must be gp3."
  }
}

run "everything_above_the_base_is_spot" {
  command = plan

  assert {
    condition     = aws_autoscaling_group.this.mixed_instances_policy[0].instances_distribution[0].on_demand_percentage_above_base_capacity == 0
    error_message = "By default every instance above the on-demand base must be Spot."
  }

  assert {
    condition     = aws_autoscaling_group.this.mixed_instances_policy[0].instances_distribution[0].on_demand_base_capacity == 1
    error_message = "One on-demand instance must always be there by default."
  }

  assert {
    condition     = aws_autoscaling_group.this.capacity_rebalance
    error_message = "Capacity rebalancing must be on, or an interruption is not replaced early."
  }

  assert {
    condition     = length(aws_autoscaling_group.this.mixed_instances_policy[0].launch_template[0].override) >= 2
    error_message = "Spot needs more than one instance type pool."
  }

  assert {
    condition     = aws_autoscaling_group.this.health_check_type == "EC2"
    error_message = "Without target groups the group health checks itself."
  }
}

run "health_checks_follow_the_load_balancer" {
  command = plan

  variables {
    target_group_arns = ["arn:aws:elasticloadbalancing:ap-south-1:111122223333:targetgroup/tg/0123456789abcdef"]
  }

  assert {
    condition     = aws_autoscaling_group.this.health_check_type == "ELB"
    error_message = "With target groups the load balancer's health checks must be used."
  }
}

run "sizes_out_of_order_are_refused" {
  command = plan

  variables {
    min_size         = 2
    max_size         = 1
    desired_capacity = 2
  }

  expect_failures = [aws_autoscaling_group.this]
}
