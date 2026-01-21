# =============================================================================
# AWS CloudWatch Alarm Factory - Root Module
# Enterprise-grade CloudWatch alarm automation with tag-based discovery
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

# -----------------------------------------------------------------------------
# Data Sources - Tag-Based Instance Discovery
# -----------------------------------------------------------------------------

data "aws_instances" "monitored" {
  filter {
    name   = "tag:Monitor"
    values = ["true"]
  }

  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

data "aws_instance" "details" {
  for_each    = toset(data.aws_instances.monitored.ids)
  instance_id = each.value
}

# -----------------------------------------------------------------------------
# Local Variables - Instance Processing
# -----------------------------------------------------------------------------

locals {
  instances = {
    for id, inst in data.aws_instance.details : id => {
      instance_id   = inst.id
      name          = try(inst.tags["Name"], inst.id)
      os            = lower(try(inst.tags["OS"], inst.platform != null ? "windows" : "linux"))
      team          = lower(try(inst.tags["MonitorTeam"], "default"))
      tier          = lower(try(inst.tags["MonitorTier"], "standard"))
      instance_type = inst.instance_type
    }
  }

  linux_instances = {
    for k, v in local.instances : k => v if v.os == "linux"
  }

  windows_instances = {
    for k, v in local.instances : k => v if v.os == "windows"
  }

  tier_thresholds = {
    for id, inst in local.instances : id => lookup(var.thresholds, inst.tier, var.thresholds["standard"])
  }

  instance_sns = {
    for id, inst in local.instances : id => lookup(var.sns_topics, inst.team, var.sns_topics["default"])
  }
}

# -----------------------------------------------------------------------------
# CPU Alarms Module
# -----------------------------------------------------------------------------

module "cpu_alarms" {
  source   = "./modules/cpu-alarms"
  for_each = var.enable_cpu_alarms ? local.instances : {}

  instance_id   = each.value.instance_id
  instance_name = each.value.name
  sns_topic_arn = local.instance_sns[each.key]
  alarm_prefix  = var.alarm_prefix
  thresholds    = local.tier_thresholds[each.key]
  tags          = var.tags
}

# -----------------------------------------------------------------------------
# Memory Alarms Module
# -----------------------------------------------------------------------------

module "memory_alarms" {
  source   = "./modules/memory-alarms"
  for_each = var.enable_memory_alarms ? local.instances : {}

  instance_id   = each.value.instance_id
  instance_name = each.value.name
  os_type       = each.value.os
  sns_topic_arn = local.instance_sns[each.key]
  alarm_prefix  = var.alarm_prefix
  thresholds    = local.tier_thresholds[each.key]
  tags          = var.tags
}

# -----------------------------------------------------------------------------
# Disk Alarms Module
# -----------------------------------------------------------------------------

module "disk_alarms" {
  source   = "./modules/disk-alarms"
  for_each = var.enable_disk_alarms ? local.instances : {}

  instance_id   = each.value.instance_id
  instance_name = each.value.name
  os_type       = each.value.os
  sns_topic_arn = local.instance_sns[each.key]
  alarm_prefix  = var.alarm_prefix
  thresholds    = local.tier_thresholds[each.key]
  tags          = var.tags
}

# -----------------------------------------------------------------------------
# Status Check Alarms Module
# -----------------------------------------------------------------------------

module "status_alarms" {
  source   = "./modules/status-alarms"
  for_each = var.enable_status_alarms ? local.instances : {}

  instance_id   = each.value.instance_id
  instance_name = each.value.name
  sns_topic_arn = local.instance_sns[each.key]
  alarm_prefix  = var.alarm_prefix
  tags          = var.tags
}

# -----------------------------------------------------------------------------
# Network Alarms Module
# -----------------------------------------------------------------------------

module "network_alarms" {
  source   = "./modules/network-alarms"
  for_each = var.enable_network_alarms ? local.instances : {}

  instance_id   = each.value.instance_id
  instance_name = each.value.name
  sns_topic_arn = local.instance_sns[each.key]
  alarm_prefix  = var.alarm_prefix
  tags          = var.tags
}

# -----------------------------------------------------------------------------
# IOPS Alarms Module
# -----------------------------------------------------------------------------

module "iops_alarms" {
  source   = "./modules/iops-alarms"
  for_each = var.enable_iops_alarms ? local.instances : {}

  instance_id   = each.value.instance_id
  instance_name = each.value.name
  sns_topic_arn = local.instance_sns[each.key]
  alarm_prefix  = var.alarm_prefix
  tags          = var.tags
}
