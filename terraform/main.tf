# Logic is split into dedicated files:
#   vpc.tf             — VPC, IGW, subnets, route tables
#   security_groups.tf — Security group rules
#   iam.tf             — EC2 IAM role and instance profile
#   ec2.tf             — AMI data source, EC2 instance, Elastic IP
#   outputs.tf         — Exported values
