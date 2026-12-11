output "tags" {
  description = "The mandatory tags. Pass them to your provider's default_tags so everything you build carries them."
  value       = local.tags
}

output "autoscaling_group_name" {
  description = "The Auto Scaling group. Attach scaling policies to it."
  value       = aws_autoscaling_group.this.name
}

output "launch_template_id" {
  description = "The launch template the group uses."
  value       = aws_launch_template.this.id
}
