#!/usr/bin/env python3
"""
CloudWatch Alarm Factory - CloudFormation Template Generator

Generates CloudFormation templates for EC2 CloudWatch alarms
based on configuration files or auto-discovery.

Usage:
    python generate_template.py --config alarms.yaml --output template.yaml
    python generate_template.py --discover --region ap-south-1 --output template.yaml
"""

import argparse
import json
import logging
import sys
from datetime import datetime
from typing import Any, Dict, List, Optional

import boto3
import yaml

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(levelname)s - %(message)s"
)
logger = logging.getLogger(__name__)


# Default threshold configurations
DEFAULT_THRESHOLDS = {
    "critical": {
        "cpu": [70, 80, 90],
        "memory": [70, 80, 90],
        "disk_linux_used": 85,
        "disk_windows_free": 15,
    },
    "standard": {
        "cpu": [80, 90],
        "memory": [80, 90],
        "disk_linux_used": 90,
        "disk_windows_free": 10,
    },
    "basic": {
        "cpu": [90],
        "memory": [90],
        "disk_linux_used": 90,
        "disk_windows_free": 10,
    },
}


def load_config(config_path: str) -> Dict[str, Any]:
    """Load configuration from YAML file."""
    try:
        with open(config_path, "r") as f:
            config = yaml.safe_load(f)
        logger.info(f"Loaded configuration from {config_path}")
        return config
    except Exception as e:
        logger.error(f"Failed to load config: {e}")
        sys.exit(1)


def discover_instances(region: str) -> List[Dict[str, Any]]:
    """Discover EC2 instances with Monitor=true tag."""
    ec2 = boto3.client("ec2", region_name=region)
    instances = []

    try:
        response = ec2.describe_instances(
            Filters=[
                {"Name": "tag:Monitor", "Values": ["true"]},
                {"Name": "instance-state-name", "Values": ["running"]},
            ]
        )

        for reservation in response["Reservations"]:
            for instance in reservation["Instances"]:
                tags = {t["Key"]: t["Value"] for t in instance.get("Tags", [])}

                instances.append({
                    "instance_id": instance["InstanceId"],
                    "name": tags.get("Name", instance["InstanceId"]),
                    "os": tags.get("OS", "linux").lower(),
                    "team": tags.get("MonitorTeam", "default").lower(),
                    "tier": tags.get("MonitorTier", "standard").lower(),
                    "platform": instance.get("Platform", "linux"),
                })

        logger.info(f"Discovered {len(instances)} instances")
        return instances

    except Exception as e:
        logger.error(f"Failed to discover instances: {e}")
        return []


def generate_alarm_name(
    prefix: str,
    instance_name: str,
    alarm_type: str,
    threshold: Optional[int] = None
) -> str:
    """Generate a standardized alarm name."""
    name = f"{prefix}-{alarm_type}-{instance_name}"
    if threshold is not None:
        name = f"{name}-{threshold}Percent"
    return name[:255]


def create_cpu_alarm(
    instance_id: str,
    instance_name: str,
    threshold: int,
    sns_topic: str,
    prefix: str,
    period: int = 60
) -> Dict[str, Any]:
    """Create CPU alarm resource definition."""
    alarm_name = generate_alarm_name(prefix, instance_name, "CPU", threshold)

    return {
        "Type": "AWS::CloudWatch::Alarm",
        "Properties": {
            "AlarmName": alarm_name,
            "AlarmDescription": f"CPU above {threshold}% for {instance_name}",
            "MetricName": "CPUUtilization",
            "Namespace": "AWS/EC2",
            "Statistic": "Average",
            "Period": period,
            "EvaluationPeriods": 5,
            "Threshold": threshold,
            "ComparisonOperator": "GreaterThanThreshold",
            "TreatMissingData": "notBreaching",
            "Dimensions": [
                {"Name": "InstanceId", "Value": instance_id}
            ],
            "AlarmActions": [sns_topic] if sns_topic else [],
            "OKActions": [sns_topic] if sns_topic else [],
        },
    }


def create_memory_alarm(
    instance_id: str,
    instance_name: str,
    threshold: int,
    sns_topic: str,
    prefix: str,
    os_type: str = "linux"
) -> Dict[str, Any]:
    """Create memory alarm resource definition."""
    alarm_name = generate_alarm_name(prefix, instance_name, "Memory", threshold)

    if os_type == "linux":
        metric_name = "mem_used_percent"
    else:
        metric_name = "Memory % Committed Bytes In Use"

    return {
        "Type": "AWS::CloudWatch::Alarm",
        "Properties": {
            "AlarmName": alarm_name,
            "AlarmDescription": f"Memory above {threshold}% for {instance_name}",
            "MetricName": metric_name,
            "Namespace": "CWAgent",
            "Statistic": "Average",
            "Period": 60,
            "EvaluationPeriods": 5,
            "Threshold": threshold,
            "ComparisonOperator": "GreaterThanThreshold",
            "TreatMissingData": "notBreaching",
            "Dimensions": [
                {"Name": "InstanceId", "Value": instance_id}
            ],
            "AlarmActions": [sns_topic] if sns_topic else [],
            "OKActions": [sns_topic] if sns_topic else [],
        },
    }


def create_disk_alarm(
    instance_id: str,
    instance_name: str,
    threshold: int,
    sns_topic: str,
    prefix: str,
    os_type: str = "linux",
    mount_point: str = "/"
) -> Dict[str, Any]:
    """Create disk alarm resource definition."""
    alarm_name = generate_alarm_name(prefix, instance_name, "Disk", threshold)

    if os_type == "linux":
        return {
            "Type": "AWS::CloudWatch::Alarm",
            "Properties": {
                "AlarmName": alarm_name,
                "AlarmDescription": f"Disk usage above {threshold}% for {instance_name}",
                "MetricName": "disk_used_percent",
                "Namespace": "CWAgent",
                "Statistic": "Average",
                "Period": 300,
                "EvaluationPeriods": 3,
                "Threshold": threshold,
                "ComparisonOperator": "GreaterThanThreshold",
                "TreatMissingData": "notBreaching",
                "Dimensions": [
                    {"Name": "InstanceId", "Value": instance_id},
                    {"Name": "path", "Value": mount_point},
                ],
                "AlarmActions": [sns_topic] if sns_topic else [],
                "OKActions": [sns_topic] if sns_topic else [],
            },
        }
    else:
        return {
            "Type": "AWS::CloudWatch::Alarm",
            "Properties": {
                "AlarmName": alarm_name,
                "AlarmDescription": f"Disk free below {threshold}% for {instance_name}",
                "MetricName": "LogicalDisk % Free Space",
                "Namespace": "CWAgent",
                "Statistic": "Average",
                "Period": 300,
                "EvaluationPeriods": 3,
                "Threshold": threshold,
                "ComparisonOperator": "LessThanThreshold",
                "TreatMissingData": "notBreaching",
                "Dimensions": [
                    {"Name": "InstanceId", "Value": instance_id},
                    {"Name": "instance", "Value": "C:"},
                    {"Name": "objectname", "Value": "LogicalDisk"},
                ],
                "AlarmActions": [sns_topic] if sns_topic else [],
                "OKActions": [sns_topic] if sns_topic else [],
            },
        }


def create_status_check_alarm(
    instance_id: str,
    instance_name: str,
    sns_topic: str,
    prefix: str
) -> Dict[str, Any]:
    """Create status check alarm resource definition."""
    alarm_name = generate_alarm_name(prefix, instance_name, "StatusCheck")

    return {
        "Type": "AWS::CloudWatch::Alarm",
        "Properties": {
            "AlarmName": alarm_name,
            "AlarmDescription": f"Status check failed for {instance_name}",
            "MetricName": "StatusCheckFailed",
            "Namespace": "AWS/EC2",
            "Statistic": "Maximum",
            "Period": 60,
            "EvaluationPeriods": 2,
            "Threshold": 1,
            "ComparisonOperator": "GreaterThanOrEqualToThreshold",
            "TreatMissingData": "breaching",
            "Dimensions": [
                {"Name": "InstanceId", "Value": instance_id}
            ],
            "AlarmActions": [sns_topic] if sns_topic else [],
            "OKActions": [sns_topic] if sns_topic else [],
        },
    }


def generate_template(
    instances: List[Dict[str, Any]],
    config: Dict[str, Any]
) -> Dict[str, Any]:
    """Generate CloudFormation template."""
    resources = {}
    prefix = config.get("defaults", {}).get("alarm_prefix", "AutoAlarm")
    sns_routing = config.get("sns_routing", {})
    default_sns = sns_routing.get("default", "")
    team_sns = sns_routing.get("teams", {})
    thresholds = config.get("thresholds", DEFAULT_THRESHOLDS)

    for instance in instances:
        instance_id = instance["instance_id"]
        instance_name = instance["name"]
        os_type = instance["os"]
        team = instance["team"]
        tier = instance["tier"]

        safe_name = "".join(c if c.isalnum() else "" for c in instance_name)
        sns_topic = team_sns.get(team, default_sns)
        tier_thresholds = thresholds.get(tier, thresholds.get("standard", {}))

        cpu_thresholds = tier_thresholds.get("cpu", [90])
        for i, threshold in enumerate(cpu_thresholds):
            resource_name = f"CPU{safe_name}Alarm{threshold}"
            resources[resource_name] = create_cpu_alarm(
                instance_id, instance_name, threshold, sns_topic, prefix
            )

        mem_thresholds = tier_thresholds.get("memory", [90])
        for threshold in mem_thresholds:
            resource_name = f"Memory{safe_name}Alarm{threshold}"
            resources[resource_name] = create_memory_alarm(
                instance_id, instance_name, threshold, sns_topic, prefix, os_type
            )

        if os_type == "linux":
            disk_threshold = tier_thresholds.get("disk_linux_used", 85)
        else:
            disk_threshold = tier_thresholds.get("disk_windows_free", 15)
        resource_name = f"Disk{safe_name}Alarm"
        resources[resource_name] = create_disk_alarm(
            instance_id, instance_name, disk_threshold, sns_topic, prefix, os_type
        )

        resource_name = f"StatusCheck{safe_name}Alarm"
        resources[resource_name] = create_status_check_alarm(
            instance_id, instance_name, sns_topic, prefix
        )

    template = {
        "AWSTemplateFormatVersion": "2010-09-09",
        "Description": f"CloudWatch Alarms - Generated {datetime.now().isoformat()}",
        "Parameters": {
            "DefaultSNSTopic": {
                "Type": "String",
                "Description": "Default SNS topic ARN for alarm notifications",
                "Default": default_sns,
            }
        },
        "Resources": resources,
        "Outputs": {
            "AlarmCount": {
                "Description": "Number of alarms created",
                "Value": str(len(resources)),
            }
        },
    }

    return template


def main():
    """Main entry point."""
    parser = argparse.ArgumentParser(
        description="Generate CloudFormation template for CloudWatch alarms"
    )
    parser.add_argument(
        "--config",
        help="Path to configuration YAML file"
    )
    parser.add_argument(
        "--discover",
        action="store_true",
        help="Auto-discover instances from AWS"
    )
    parser.add_argument(
        "--region",
        default="ap-south-1",
        help="AWS region for discovery"
    )
    parser.add_argument(
        "--output",
        required=True,
        help="Output file path for CloudFormation template"
    )
    parser.add_argument(
        "--format",
        choices=["yaml", "json"],
        default="yaml",
        help="Output format"
    )
    args = parser.parse_args()

    if args.config:
        config = load_config(args.config)
        instances = config.get("instances", [])
        if not instances and args.discover:
            instances = discover_instances(args.region)
    elif args.discover:
        config = {
            "defaults": {"alarm_prefix": "AutoAlarm", "region": args.region},
            "thresholds": DEFAULT_THRESHOLDS,
            "sns_routing": {"default": ""},
        }
        instances = discover_instances(args.region)
    else:
        logger.error("Provide --config or --discover")
        sys.exit(1)

    if not instances:
        logger.warning("No instances found")
        sys.exit(0)

    template = generate_template(instances, config)

    try:
        with open(args.output, "w") as f:
            if args.format == "json":
                json.dump(template, f, indent=2)
            else:
                yaml.dump(template, f, default_flow_style=False, sort_keys=False)
        logger.info(f"Template written to {args.output}")
        logger.info(f"Total alarms: {len(template['Resources'])}")
    except Exception as e:
        logger.error(f"Failed to write template: {e}")
        sys.exit(1)


if __name__ == "__main__":
    main()
