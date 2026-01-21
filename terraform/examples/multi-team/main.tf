# =============================================================================
# Multi-Team Example - Team-Based SNS Routing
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

variable "account_id" {
  description = "AWS Account ID"
  type        = string
}

# -----------------------------------------------------------------------------
# SNS Topics per Team
# -----------------------------------------------------------------------------

resource "aws_sns_topic" "default" {
  name = "cloudwatch-alarms-default"
}

resource "aws_sns_topic" "infra" {
  name = "cloudwatch-alarms-infra"
}

resource "aws_sns_topic" "sap" {
  name = "cloudwatch-alarms-sap"
}

resource "aws_sns_topic" "app" {
  name = "cloudwatch-alarms-app"
}

# -----------------------------------------------------------------------------
# Alarm Factory Module
# -----------------------------------------------------------------------------

module "alarm_factory" {
  source = "../../"

  aws_region   = var.aws_region
  alarm_prefix = "AutoAlarm"

  sns_topics = {
    default = aws_sns_topic.default.arn
    infra   = aws_sns_topic.infra.arn
    sap     = aws_sns_topic.sap.arn
    app     = aws_sns_topic.app.arn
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
  enable_network_alarms = true
  enable_iops_alarms    = false

  tags = {
    Environment = "production"
    ManagedBy   = "terraform"
    Project     = "cloudwatch-alarm-factory"
  }
}

# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------

output "monitored_instances" {
  description = "All monitored instances"
  value       = module.alarm_factory.monitored_instances
}

output "linux_count" {
  description = "Number of Linux instances"
  value       = module.alarm_factory.linux_instance_count
}

output "windows_count" {
  description = "Number of Windows instances"
  value       = module.alarm_factory.windows_instance_count
}

output "sns_topics" {
  description = "SNS topic ARNs"
  value = {
    default = aws_sns_topic.default.arn
    infra   = aws_sns_topic.infra.arn
    sap     = aws_sns_topic.sap.arn
    app     = aws_sns_topic.app.arn
  }
}
