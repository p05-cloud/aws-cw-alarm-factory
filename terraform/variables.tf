# =============================================================================
# AWS CloudWatch Alarm Factory - Variables
# =============================================================================

variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "ap-south-1"
}

variable "alarm_prefix" {
  description = "Prefix for all alarm names"
  type        = string
  default     = "AutoAlarm"
}

variable "discovery_tags" {
  description = "Tags used to discover EC2 instances for monitoring"
  type        = map(string)
  default = {
    Monitor = "true"
  }
}

variable "sns_topics" {
  description = "Map of team names to SNS topic ARNs"
  type        = map(string)
  default = {
    default = ""
  }
}

variable "thresholds" {
  description = "Threshold configurations per tier"
  type = map(object({
    cpu_medium    = optional(number)
    cpu_high      = optional(number)
    cpu_critical  = number
    mem_medium    = optional(number)
    mem_high      = optional(number)
    mem_critical  = number
    disk_linux    = number
    disk_windows  = number
  }))
  default = {
    critical = {
      cpu_medium   = 70
      cpu_high     = 80
      cpu_critical = 90
      mem_medium   = 70
      mem_high     = 80
      mem_critical = 90
      disk_linux   = 85
      disk_windows = 15
    }
    standard = {
      cpu_high     = 80
      cpu_critical = 90
      mem_high     = 80
      mem_critical = 90
      disk_linux   = 90
      disk_windows = 10
    }
    basic = {
      cpu_critical = 90
      mem_critical = 90
      disk_linux   = 90
      disk_windows = 10
    }
  }
}

variable "enable_cpu_alarms" {
  description = "Enable CPU utilization alarms"
  type        = bool
  default     = true
}

variable "enable_memory_alarms" {
  description = "Enable memory utilization alarms"
  type        = bool
  default     = true
}

variable "enable_disk_alarms" {
  description = "Enable disk usage alarms"
  type        = bool
  default     = true
}

variable "enable_status_alarms" {
  description = "Enable EC2 status check alarms"
  type        = bool
  default     = true
}

variable "enable_network_alarms" {
  description = "Enable network I/O alarms"
  type        = bool
  default     = false
}

variable "enable_iops_alarms" {
  description = "Enable EBS IOPS alarms"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Additional tags to apply to all alarms"
  type        = map(string)
  default     = {}
}
