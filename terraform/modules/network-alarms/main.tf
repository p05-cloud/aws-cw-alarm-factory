# =============================================================================
# Network I/O Alarms Module
# Creates network throughput alarms for EC2 instances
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

variable "network_in_threshold" {
  description = "Network In threshold in bytes (default 1GB)"
  type        = number
  default     = 1073741824
}

variable "network_out_threshold" {
  description = "Network Out threshold in bytes (default 1GB)"
  type        = number
  default     = 1073741824
}

variable "tags" {
  description = "Tags to apply to alarms"
  type        = map(string)
  default     = {}
}

locals {
  alarm_name_base = "${var.alarm_prefix}-Network-${var.instance_name}"
}

# -----------------------------------------------------------------------------
# Network In Alarm
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "network_in" {
  alarm_name          = "${local.alarm_name_base}-NetworkIn-High"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "NetworkIn"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = var.network_in_threshold
  alarm_description   = "High network ingress for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.instance_id
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-In"
    Instance = var.instance_name
    Severity = "warning"
  })
}

# -----------------------------------------------------------------------------
# Network Out Alarm
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "network_out" {
  alarm_name          = "${local.alarm_name_base}-NetworkOut-High"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "NetworkOut"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = var.network_out_threshold
  alarm_description   = "High network egress for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.instance_id
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-Out"
    Instance = var.instance_name
    Severity = "warning"
  })
}

# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------

output "alarm_arns" {
  description = "ARNs of network alarms"
  value = [
    aws_cloudwatch_metric_alarm.network_in.arn,
    aws_cloudwatch_metric_alarm.network_out.arn,
  ]
}
