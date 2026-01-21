# =============================================================================
# AWS CloudWatch Alarm Factory - Outputs
# =============================================================================

output "monitored_instances" {
  description = "Map of monitored instances with their configuration"
  value = {
    for id, inst in local.instances : id => {
      name = inst.name
      os   = inst.os
      team = inst.team
      tier = inst.tier
    }
  }
}

output "linux_instance_count" {
  description = "Number of Linux instances being monitored"
  value       = length(local.linux_instances)
}

output "windows_instance_count" {
  description = "Number of Windows instances being monitored"
  value       = length(local.windows_instances)
}

output "total_instance_count" {
  description = "Total number of instances being monitored"
  value       = length(local.instances)
}

output "cpu_alarm_arns" {
  description = "ARNs of CPU alarms created"
  value       = var.enable_cpu_alarms ? { for k, v in module.cpu_alarms : k => v.alarm_arns } : {}
}

output "status_alarm_arns" {
  description = "ARNs of status check alarms created"
  value       = var.enable_status_alarms ? { for k, v in module.status_alarms : k => v.alarm_arns } : {}
}
