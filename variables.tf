variable "project" {
  description = "Short name of the product or company, used in names and the Project tag (lowercase, digits, hyphens)."
  type        = string
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,30}$", var.project))
    error_message = "Use 2-31 characters: lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "environment" {
  description = "Which environment this is: production, staging or development."
  type        = string
  validation {
    condition     = contains(["production", "staging", "development"], var.environment)
    error_message = "Use production, staging or development."
  }
}

variable "owner" {
  description = "Who answers for spend on what this kit manages: a team or a person's email. Goes in the Owner tag."
  type        = string
}

variable "cost_centre" {
  description = "Cost centre or budget line for the CostCentre tag, e.g. engineering."
  type        = string
  default     = "engineering"
}

variable "name" {
  description = "Short name of the workload, e.g. web or workers. Used in resource names."
  type        = string
  default     = "app"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{0,20}$", var.name))
    error_message = "Use up to 21 lowercase letters, digits and hyphens, starting with a letter."
  }
}

variable "subnet_ids" {
  description = "Subnets for the instances, ideally private ones in two or more availability zones (more zones = more Spot capacity)."
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) > 0
    error_message = "Give at least one subnet."
  }
}

variable "security_group_ids" {
  description = "Security groups for the instances."
  type        = list(string)
  default     = []
}

variable "instance_types" {
  description = "Instance types the group may use, in order of preference for on-demand. Several similar sizes give Spot more pools. All must match the AMI's architecture."
  type        = list(string)
  default     = ["t4g.medium", "m7g.medium", "m6g.medium", "c7g.large"]
  validation {
    condition     = length(var.instance_types) >= 2
    error_message = "Give at least two instance types so Spot has more than one pool."
  }
}

variable "ami_id" {
  description = "AMI for the instances. null uses the latest Amazon Linux 2023 from ami_ssm_parameter."
  type        = string
  default     = null
}

variable "ami_ssm_parameter" {
  description = "Public SSM parameter holding the AMI ID when ami_id is null. The default is Amazon Linux 2023 for Graviton (arm64)."
  type        = string
  default     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-arm64"
}

variable "root_device_name" {
  description = "Root device name of the AMI (Amazon Linux 2023: /dev/xvda)."
  type        = string
  default     = "/dev/xvda"
}

variable "root_volume_gb" {
  description = "Size of each instance's encrypted gp3 root volume, in GB. Must be at least as big as the AMI's snapshot (Amazon Linux 2023: 8 GB)."
  type        = number
  default     = 20
  validation {
    condition     = var.root_volume_gb >= 8 && var.root_volume_gb <= 16384
    error_message = "Use 8 to 16384 GB. Smaller than the AMI's snapshot and no instance starts."
  }
}

variable "user_data" {
  description = "Startup script for the instances (plain text; the kit base64-encodes it). null for none."
  type        = string
  default     = null
}

variable "instance_profile_name" {
  description = "IAM instance profile for the instances, e.g. one with AmazonSSMManagedInstanceCore. null for none."
  type        = string
  default     = null
}

variable "target_group_arns" {
  description = "Load balancer target groups to register the instances in. Health checks then come from the load balancer."
  type        = list(string)
  default     = []
}

variable "min_size" {
  description = "Fewest instances."
  type        = number
  default     = 1
  validation {
    condition     = var.min_size >= 0
    error_message = "Use 0 or more."
  }
}

variable "max_size" {
  description = "Most instances. Caps the cost."
  type        = number
  default     = 3
  validation {
    condition     = var.max_size >= 1
    error_message = "Use 1 or more, or the group can never start an instance."
  }
}

variable "desired_capacity" {
  description = "Instances at first apply. Must be between min_size and max_size. Later changes by scaling policies are kept."
  type        = number
  default     = 1
  validation {
    condition     = var.desired_capacity >= 0
    error_message = "Use 0 or more."
  }
}

variable "on_demand_base_capacity" {
  description = "Instances that are always on-demand (never interrupted), at most max_size. The rest follow on_demand_percentage_above_base."
  type        = number
  default     = 1
  validation {
    condition     = var.on_demand_base_capacity >= 0
    error_message = "Use 0 or more."
  }
}

variable "on_demand_percentage_above_base" {
  description = "Percent of instances above the base that are on-demand. 0 means all of them are Spot."
  type        = number
  default     = 0
  validation {
    condition     = var.on_demand_percentage_above_base >= 0 && var.on_demand_percentage_above_base <= 100
    error_message = "Use 0 to 100."
  }
}

variable "spot_allocation_strategy" {
  description = "How Spot instances are picked: capacity-optimized (pools least likely to be interrupted) or price-capacity-optimized (also weighs price)."
  type        = string
  default     = "capacity-optimized"
  validation {
    condition     = contains(["capacity-optimized", "price-capacity-optimized"], var.spot_allocation_strategy)
    error_message = "Use capacity-optimized or price-capacity-optimized."
  }
}

variable "extra_tags" {
  description = "More tags to add to everything this kit creates."
  type        = map(string)
  default     = {}
}
