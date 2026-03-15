variable "region" {
  description = "AWS region for AMI build"
  type        = string
  default     = "ap-southeast-2"
}

variable "instance_type" {
  description = "Instance type for the Packer build"
  type        = string
  default     = "t3.micro"
}

variable "ami_name_prefix" {
  description = "AMI name prefix"
  type        = string
  default     = "nginx-scada"
}

variable "ssh_username" {
  description = "SSH username for the build instance"
  type        = string
  default     = "ec2-user"
}
