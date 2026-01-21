# =============================================================================
# Status Check Alarms Module
# Creates EC2 status check alarms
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

variable "tags" {
  description = "Tags to apply to alarms"
  type        = map(string)
  default     = {}
}

locals {
  alarm_name_base = "${var.alarm_prefix}-StatusCheck-${var.instance_name}"
}

# -----------------------------------------------------------------------------
# Instance Status Check Alarm
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "status_check_instance" {
  alarm_name          = "${local.alarm_name_base}-Instance"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "StatusCheckFailed_Instance"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Maximum"
  threshold           = 0
  alarm_description   = "Instance status check failed for ${var.instance_name}"
  treat_missing_data  = "breaching"

  dimensions = {
    InstanceId = var.instance_id
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-Instance"
    Instance = var.instance_name
    Severity = "critical"
  })
}

# -----------------------------------------------------------------------------
# System Status Check Alarm
# -----------------------------------------------------------------------------

resource "aws_cloudwatch_metric_alarm" "status_check_system" {
  alarm_name          = "${local.alarm_name_base}-System"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "StatusCheckFailed_System"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Maximum"
  threshold           = 0
  alarm_description   = "System status check failed for ${var.instance_name}"
  treat_missing_data  = "breaching"

  dimensions = {
    InstanceId = var.instance_id
  }

  alarm_actions = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []
  ok_actions    = var.sns_topic_arn != "" ? [var.sns_topic_arn] : []

  tags = merge(var.tags, {
    Name     = "${local.alarm_name_base}-System"
    Instance = var.instance_name
    Severity = "critical"
  })
}

# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------

output "alarm_arns" {
  description = "ARNs of status check alarms"
  value = [
    aws_cloudwatch_metric_alarm.status_check_instance.arn,
    aws_cloudwatch_metric_alarm.status_check_system.arn,
  ]
}
