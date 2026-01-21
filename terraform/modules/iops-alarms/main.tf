# =============================================================================
# IOPS Alarms Module
# Creates EBS IOPS and latency alarms
# =============================================================================

variable "instance_id" {
  description = "EC2 instance ID"
  type        = string
}

variable "instance_name" {
  description = "EC2 instance name for alarm naming"
  type        = string
}

variable "sns_topic_arn" {
  description = "SNS topic ARN for alarm notifications"
  type        = string
}

variable "alarm_prefix" {
  description = "Prefix for alarm names"
  type        = string
  default     = "AutoAlarm"
}

variable "iops_threshold" {
  description = "IOPS threshold (default 3000)"
  type        = number
  default     = 3000
}

variable "latency_threshold_ms" {
  description = "Latency threshold in milliseconds (default 10ms)"
  type        = number
  default     = 10
}

variable "tags" {
  description = "Tags to apply to alarms"
  type        = map(string)
  default     = {}
}

locals {
  alarm_name_base = "${var.alarm_prefix}-IOPS-${var.instance_name}"
}

# -----------------------------------------------------------------------------
# Get EBS volumes attached to instance
# -----------------------------------------------------------------------------

data "aws_instance" "this" {
  instance_id = var.instance_id
}

# -----------------------------------------------------------------------------
# IOPS Alarm (Read + Write)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "iops_high" {
  alarm_name          = "${local.alarm_name_base}-High"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  threshold           = var.iops_threshold
  alarm_description   = "High IOPS for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  metric_query {
    id          = "iops"
    expression  = "read_ops + write_ops"
    label       = "Total IOPS"
    return_data = true
  }

  metric_query {
    id = "read_ops"
    metric {
      metric_name = "VolumeReadOps"
      namespace   = "AWS/EBS"
      period      = 300
      stat        = "Sum"
      dimensions = {
        VolumeId = data.aws_instance.this.root_block_device[0].volume_id
      }
    }
  }

  metric_query {
    id = "write_ops"
    metric {
      metric_name = "VolumeWriteOps"
      namespace   = "AWS/EBS"
      period      = 300
      stat        = "Sum"
      dimensions = {
        VolumeId = data.aws_instance.this.root_block_device[0].volume_id
      }
    }
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-High"
    Instance = var.instance_name
    Severity = "warning"
  })
}

# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------

output "alarm_arns" {
  description = "ARNs of IOPS alarms"
  value = [
    aws_cloudwatch_metric_alarm.iops_high.arn,
  ]
}
