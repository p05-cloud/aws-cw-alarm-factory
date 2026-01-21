# =============================================================================
# CPU Alarms Module
# Creates CPU utilization alarms for EC2 instances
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

variable "thresholds" {
  description = "CPU threshold configuration"
  type = object({
    cpu_medium   = optional(number)
    cpu_high     = optional(number)
    cpu_critical = number
  })
}

variable "tags" {
  description = "Tags to apply to alarms"
  type        = map(string)
  default     = {}
}

locals {
  alarm_name_base = "${var.alarm_prefix}-CPU-${var.instance_name}"
}

# -----------------------------------------------------------------------------
# CPU Critical Alarm
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "cpu_critical" {
  alarm_name          = "${local.alarm_name_base}-Critical-Above${var.thresholds.cpu_critical}Percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = var.thresholds.cpu_critical
  alarm_description   = "CPU utilization exceeded ${var.thresholds.cpu_critical}% for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.instance_id
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-Critical"
    Instance = var.instance_name
    Severity = "critical"
  })
}

# -----------------------------------------------------------------------------
# CPU High Alarm (Optional)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  count = var.thresholds.cpu_high != null ? 1 : 0

  alarm_name          = "${local.alarm_name_base}-High-Above${var.thresholds.cpu_high}Percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 180
  statistic           = "Average"
  threshold           = var.thresholds.cpu_high
  alarm_description   = "CPU utilization exceeded ${var.thresholds.cpu_high}% for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.instance_id
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-High"
    Instance = var.instance_name
    Severity = "high"
  })
}

# -----------------------------------------------------------------------------
# CPU Medium Alarm (Optional)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "cpu_medium" {
  count = var.thresholds.cpu_medium != null ? 1 : 0

  alarm_name          = "${local.alarm_name_base}-Medium-Above${var.thresholds.cpu_medium}Percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = var.thresholds.cpu_medium
  alarm_description   = "CPU utilization exceeded ${var.thresholds.cpu_medium}% for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.instance_id
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-Medium"
    Instance = var.instance_name
    Severity = "medium"
  })
}

# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------

output "alarm_arns" {
  description = "ARNs of CPU alarms"
  value = compact([
    aws_cloudwatch_metric_alarm.cpu_critical.arn,
    try(aws_cloudwatch_metric_alarm.cpu_high[0].arn, ""),
    try(aws_cloudwatch_metric_alarm.cpu_medium[0].arn, ""),
  ])
}
