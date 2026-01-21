# =============================================================================
# Memory Alarms Module
# Creates memory utilization alarms for EC2 instances (Linux & Windows)
# =============================================================================

variable "instance_id" {
  description = "EC2 instance ID"
  type        = string
}

variable "instance_name" {
  description = "EC2 instance name for alarm naming"
  type        = string
}

variable "os_type" {
  description = "Operating system type (linux or windows)"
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
  description = "Memory threshold configuration"
  type = object({
    mem_medium   = optional(number)
    mem_high     = optional(number)
    mem_critical = number
  })
}

variable "tags" {
  description = "Tags to apply to alarms"
  type        = map(string)
  default     = {}
}

locals {
  alarm_name_base = "${var.alarm_prefix}-Memory-${var.instance_name}"
  is_linux        = var.os_type == "linux"
  metric_name     = local.is_linux ? "mem_used_percent" : "Memory % Committed Bytes In Use"
}

# -----------------------------------------------------------------------------
# Memory Critical Alarm
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "memory_critical" {
  alarm_name          = "${local.alarm_name_base}-Critical-Above${var.thresholds.mem_critical}Percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = local.metric_name
  namespace           = "CWAgent"
  period              = 60
  statistic           = "Average"
  threshold           = var.thresholds.mem_critical
  alarm_description   = "Memory utilization exceeded ${var.thresholds.mem_critical}% for ${var.instance_name}"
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
# Memory High Alarm (Optional)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "memory_high" {
  count = var.thresholds.mem_high != null ? 1 : 0

  alarm_name          = "${local.alarm_name_base}-High-Above${var.thresholds.mem_high}Percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 5
  metric_name         = local.metric_name
  namespace           = "CWAgent"
  period              = 180
  statistic           = "Average"
  threshold           = var.thresholds.mem_high
  alarm_description   = "Memory utilization exceeded ${var.thresholds.mem_high}% for ${var.instance_name}"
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
# Outputs
# -----------------------------------------------------------------------------

output "alarm_arns" {
  description = "ARNs of memory alarms"
  value = compact([
    aws_cloudwatch_metric_alarm.memory_critical.arn,
    try(aws_cloudwatch_metric_alarm.memory_high[0].arn, ""),
  ])
}
