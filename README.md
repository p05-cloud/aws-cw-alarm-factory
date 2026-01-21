# AWS CloudWatch Alarm Factory

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Terraform](https://img.shields.io/badge/Terraform-1.0%2B-purple)](https://www.terraform.io/)
[![AWS](https://img.shields.io/badge/AWS-CloudWatch-orange)](https://aws.amazon.com/cloudwatch/)

> **Enterprise-grade CloudWatch alarm automation for EC2 instances with tag-based auto-discovery, multi-OS support, and configurable thresholds.**

Transform 8,000+ lines of manual CloudFormation into ~100 lines of configuration.

## Features

| Feature | Description |
|---------|-------------|
| **Tag-Based Discovery** | Automatically discovers EC2 instances by tags |
| **Multi-OS Support** | Linux (`disk_used_percent`) and Windows (`LogicalDisk % Free Space`) |
| **Tiered Thresholds** | Critical/Standard/Basic tiers with different alert levels |
| **Team-Based Routing** | Route alarms to team-specific SNS topics via tags |
| **Comprehensive Metrics** | CPU, Memory, Disk, Network I/O, Status Checks |
| **Dual IaC Support** | Both Terraform modules and CloudFormation templates |

## Alarm Types

| Alarm Type | Metric | Namespace | Levels |
|------------|--------|-----------|--------|
| **CPU** | `CPUUtilization` | AWS/EC2 | 70%, 80%, 90% |
| **Memory** | `mem_used_percent` / `Memory % Committed Bytes In Use` | CWAgent | 70%, 80%, 90% |
| **Disk (Linux)** | `disk_used_percent` | CWAgent | 85% used |
| **Disk (Windows)** | `LogicalDisk % Free Space` | CWAgent | 15% free |
| **Status Check** | `StatusCheckFailed` | AWS/EC2 | Failed |

## Tagging Strategy

Add these tags to your EC2 instances:

| Tag Key | Required | Values | Description |
|---------|----------|--------|-------------|
| `Monitor` | Yes | `true`, `false` | Enable/disable monitoring |
| `MonitorTeam` | No | `infra`, `sap`, `app`, etc. | Routes to team SNS topic |
| `MonitorTier` | No | `critical`, `standard`, `basic` | Threshold sensitivity |
| `OS` | Recommended | `linux`, `windows` | OS type for metric selection |

## Quick Start

### Terraform

```bash
cd terraform/examples/basic

# Configure
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your settings

# Deploy
terraform init
terraform plan
terraform apply
```

### CloudFormation

```bash
cd cloudformation

# Generate template from your config
python scripts/generate_template.py --discover --region ap-south-1 --output template.yaml

# Deploy
aws cloudformation deploy \
  --template-file template.yaml \
  --stack-name ec2-alarms \
  --capabilities CAPABILITY_IAM
```

## Repository Structure

```
aws-cloudwatch-alarm-factory/
├── terraform/
│   ├── modules/
│   │   ├── cpu-alarms/
│   │   ├── memory-alarms/
│   │   ├── disk-alarms/
│   │   ├── status-alarms/
│   │   ├── network-alarms/
│   │   └── iops-alarms/
│   ├── examples/
│   │   ├── basic/
│   │   └── multi-team/
│   ├── main.tf
│   ├── variables.tf
│   └── outputs.tf
├── cloudformation/
│   ├── scripts/
│   │   └── generate_template.py
│   └── templates/
├── config/
│   └── alarms.example.yaml
└── .github/workflows/
    └── ci.yml
```

## Configuration

### Terraform Variables

```hcl
# terraform.tfvars

aws_region = "ap-south-1"

# SNS Topics per team
sns_topics = {
  default = "arn:aws:sns:ap-south-1:ACCOUNT_ID:default-alerts"
  infra   = "arn:aws:sns:ap-south-1:ACCOUNT_ID:infra-alerts"
  sap     = "arn:aws:sns:ap-south-1:ACCOUNT_ID:sap-alerts"
}

# Threshold configuration
thresholds = {
  critical = {
    cpu_medium    = 70
    cpu_high      = 80
    cpu_critical  = 90
    mem_critical  = 90
    disk_linux    = 85
    disk_windows  = 15
  }
}

# Enable/disable alarm types
enable_cpu_alarms     = true
enable_memory_alarms  = true
enable_disk_alarms    = true
enable_status_alarms  = true
```

## Prerequisites

### CloudWatch Agent Configuration

**Linux** (`/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json`):

```json
{
  "metrics": {
    "namespace": "CWAgent",
    "metrics_collected": {
      "mem": { "measurement": ["mem_used_percent"] },
      "disk": { "measurement": ["disk_used_percent"], "resources": ["*"] }
    },
    "append_dimensions": { "InstanceId": "${aws:InstanceId}" }
  }
}
```

**Windows**:

```json
{
  "metrics": {
    "namespace": "CWAgent",
    "metrics_collected": {
      "Memory": { "measurement": ["% Committed Bytes In Use"] },
      "LogicalDisk": { "measurement": ["% Free Space"], "resources": ["*"] }
    },
    "append_dimensions": { "InstanceId": "${aws:InstanceId}" }
  }
}
```

## License

MIT License - see [LICENSE](LICENSE)

## Author

**p05-cloud**
- GitHub: [@p05-cloud](https://github.com/p05-cloud)
- Email: pushpakpatil.cloud@gmail.com
