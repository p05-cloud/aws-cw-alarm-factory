# =============================================================================
# Basic Example - Single Team Setup
# =============================================================================

terraform {
  required_version = ">= 1.0.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "sns_topic_arn" {
  description = "SNS topic ARN for all alarms"
  type        = string
}

module "alarm_factory" {
  source = "../../"

  aws_region   = var.aws_region
  alarm_prefix = "AutoAlarm"

  sns_topics = {
    default = var.sns_topic_arn
  }

  thresholds = {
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

  enable_cpu_alarms     = true
  enable_memory_alarms  = true
  enable_disk_alarms    = true
  enable_status_alarms  = true
  enable_network_alarms = false
  enable_iops_alarms    = false

  tags = {
    Environment = "production"
    ManagedBy   = "terraform"
  }
}

output "monitored_instances" {
  value = module.alarm_factory.monitored_instances
}

output "total_instances" {
  value = module.alarm_factory.total_instance_count
}
