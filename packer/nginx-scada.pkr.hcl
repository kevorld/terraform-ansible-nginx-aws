packer {
  required_plugins {
    amazon = {
      source  = "github.com/hashicorp/amazon"
      version = ">= 1.2.0"
    }
    ansible = {
      source  = "github.com/hashicorp/ansible"
      version = ">= 1.1.0"
    }
  }
}

# Source AMI: latest Amazon Linux 2023 x86_64
data "amazon-ami" "al2023" {
  filters = {
    name                = "al2023-ami-*-x86_64"
    virtualization-type = "hvm"
    state               = "available"
  }
  most_recent = true
  owners      = ["amazon"]
}

source "amazon-ebs" "nginx_scada" {
  region        = var.region
  instance_type = var.instance_type
  source_ami    = data.amazon-ami.al2023.id
  ssh_username  = var.ssh_username

  ami_name        = "${var.ami_name_prefix}-${formatdate("YYYY-MM-DD", timestamp())}"
  ami_description = "nginx + SCADA dashboard on Amazon Linux 2023"

  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = 30
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  tags = {
    Name        = "${var.ami_name_prefix}-${formatdate("YYYY-MM-DD", timestamp())}"
    Project     = "scada-demo"
    BuildDate   = formatdate("YYYY-MM-DD", timestamp())
    BaseAMI     = data.amazon-ami.al2023.id
  }
}

build {
  sources = ["source.amazon-ebs.nginx_scada"]

  # 1. Install nginx, openssl, python3
  provisioner "shell" {
    script = "scripts/install-nginx.sh"
  }

  # 2. Run Ansible playbook
  provisioner "ansible" {
    playbook_file   = "../ansible/playbook.yml"
    user            = var.ssh_username
    extra_arguments = [
      "--extra-vars", "ssl_cn=localhost target_hosts=all"
    ]
    ansible_env_vars = [
      "ANSIBLE_HOST_KEY_CHECKING=False"
    ]
  }

  # 3. Copy SCADA index.html to /tmp
  provisioner "file" {
    source      = "../web/index.html"
    destination = "/tmp/index.html"
  }

  # 4. Move to web root with correct ownership
  provisioner "shell" {
    inline = [
      "sudo mv /tmp/index.html /var/www/html/index.html",
      "sudo chown nginx:nginx /var/www/html/index.html",
      "sudo chmod 0644 /var/www/html/index.html"
    ]
  }

  # 5. Cleanup: package cache, logs, SSH keys
  provisioner "shell" {
    inline = [
      "sudo dnf clean all",
      "sudo rm -rf /var/cache/dnf",
      "sudo truncate -s 0 /var/log/nginx/access.log",
      "sudo truncate -s 0 /var/log/nginx/error.log",
      "sudo truncate -s 0 /var/log/messages",
      "sudo truncate -s 0 /var/log/secure",
      "sudo rm -f /home/ec2-user/.ssh/authorized_keys",
      "sudo rm -f /root/.ssh/authorized_keys",
      "history -c"
    ]
  }

  post-processor "manifest" {
    output     = "packer-manifest.json"
    strip_path = true
  }
}
