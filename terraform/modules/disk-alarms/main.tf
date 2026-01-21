# =============================================================================
# Disk Alarms Module
# Creates disk usage alarms for EC2 instances (Linux & Windows)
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
  description = "Disk threshold configuration"
  type = object({
    disk_linux   = number
    disk_windows = number
  })
}

variable "tags" {
  description = "Tags to apply to alarms"
  type        = map(string)
  default     = {}
}

locals {
  alarm_name_base = "${var.alarm_prefix}-Disk-${var.instance_name}"
  is_linux        = var.os_type == "linux"
}

# -----------------------------------------------------------------------------
# Linux Disk Usage Alarm (percent used > threshold)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "disk_linux" {
  count = local.is_linux ? 1 : 0

  alarm_name          = "${local.alarm_name_base}-RootUsage-Above${var.thresholds.disk_linux}Percent"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 3
  metric_name         = "disk_used_percent"
  namespace           = "CWAgent"
  period              = 300
  statistic           = "Average"
  threshold           = var.thresholds.disk_linux
  alarm_description   = "Disk usage exceeded ${var.thresholds.disk_linux}% for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.instance_id
    path       = "/"
    device     = "xvda1"
    fstype     = "xfs"
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-Root"
    Instance = var.instance_name
    Severity = "critical"
  })
}

# -----------------------------------------------------------------------------
# Windows Disk Free Space Alarm (percent free < threshold)
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "disk_windows_c" {
  count = local.is_linux ? 0 : 1

  alarm_name          = "${local.alarm_name_base}-CDrive-Below${var.thresholds.disk_windows}PercentFree"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 3
  metric_name         = "LogicalDisk % Free Space"
  namespace           = "CWAgent"
  period              = 300
  statistic           = "Average"
  threshold           = var.thresholds.disk_windows
  alarm_description   = "Disk C: free space below ${var.thresholds.disk_windows}% for ${var.instance_name}"
  treat_missing_data  = "notBreaching"

  dimensions = {
    InstanceId = var.instance_id
    instance   = "C:"
    objectname = "LogicalDisk"
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-CDrive"
    Instance = var.instance_name
    Severity = "critical"
  })
}

# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------

output "alarm_arns" {
  description = "ARNs of disk alarms"
  value = compact([
    try(aws_cloudwatch_metric_alarm.disk_linux[0].arn, ""),
    try(aws_cloudwatch_metric_alarm.disk_windows_c[0].arn, ""),
  ])
}
