# Terraform + Ansible + Packer — SCADA/ADMS Demo on AWS

Production-grade AWS infrastructure that provisions a VPC, EC2 instance, and deploys
a live ISA-101 compliant SCADA/ADMS energy management dashboard served over HTTPS.

---

## Architecture

![Infrastructure Diagram](read-me/infrastructure.png)

---

## Prerequisites

| Tool      | Minimum version |
|-----------|----------------|
| Terraform | 1.5.0          |
| Ansible   | 2.14           |
| Packer    | 1.9.0          |
| jq        | any            |

**AWS requirements:**
- IAM user with EC2/VPC/IAM permissions
- EC2 Key Pair created in `ap-southeast-2`
- `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` set

---

## Quick Start

```bash
# 1. Set environment variables
export AWS_ACCESS_KEY_ID="AKIA..."
export AWS_SECRET_ACCESS_KEY="..."
export AWS_DEFAULT_REGION="ap-southeast-2"
export KEY_NAME="your-keypair-name"       # without .pem
export ALLOWED_CIDR="0.0.0.0/0"           # or restrict to your IP

# 2. Copy and review Terraform variables (optional)
cp terraform/terraform.tfvars.example terraform/terraform.tfvars

# 3. Deploy everything
./deploy.sh

# 4. Open browser
#    https://<EIP>  — accept self-signed certificate warning
```

---

## Manual Steps

### Terraform only

```bash
cd terraform
terraform init -upgrade
terraform plan -var "key_name=$KEY_NAME"
terraform apply -var "key_name=$KEY_NAME"
terraform output scada_url_https
```

### Ansible only (after Terraform)

```bash
PUBLIC_IP=$(cd terraform && terraform output -raw public_ip)

cat > ansible/inventory/hosts.ini <<EOF
[web]
${PUBLIC_IP} ansible_user=ec2-user ansible_ssh_private_key_file=~/.ssh/${KEY_NAME}.pem

[web:vars]
ansible_python_interpreter=/usr/bin/python3
EOF

cd ansible
ansible-playbook playbook.yml --extra-vars "ssl_cn=${PUBLIC_IP}"
```

### Packer AMI 

```bash
./build-ami.sh
# Then redeploy with the resulting AMI:
AMI_ID=ami-xxxxxxxxxxxx ./deploy.sh
```

---

## SCADA Dashboard Features

The self-contained HTML dashboard (`web/index.html`) implements ISA-101 style:

| Widget | Description |
|--------|-------------|
| **Frequency Gauge** | SVG arc gauge — green/amber/red per deviation from 50 Hz |
| **Grid KPI Cards** | Load, Generation, Reserve Margin, DER Output (MW) |
| **Load vs. Generation Chart** | Chart.js rolling 30-point line chart, 2s updates |
| **Alarm Panel** | Islanding, thermal limit, AGC deviation, BESS SOC alarms |
| **Grid Topology SVG** | 5 substations, 4 load buses, colour-coded fault states |
| **DER Fleet Table** | Wind, Solar, BESS assets with MW output and status badges |
| **Interchange Schedule** | NEM interconnector scheduled vs. actual flows |

Real-time simulation updates every 2 seconds via `setInterval`.

---

## Cleanup

```bash
./cleanup.sh
```

Type `yes` to confirm. All EC2, EIP, VPC, and IAM resources are destroyed.
Verify in the AWS Console that no resources remain.
