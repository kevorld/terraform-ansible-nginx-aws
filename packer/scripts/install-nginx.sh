#!/usr/bin/env bash
set -euo pipefail

echo "==> Updating system packages"
sudo dnf update -y

echo "==> Installing nginx, openssl, python3"
sudo dnf install -y nginx openssl python3 python3-pip

echo "==> Creating web root"
sudo mkdir -p /var/www/html
sudo chown nginx:nginx /var/www/html

echo "==> Enabling nginx service"
sudo systemctl enable nginx

echo "==> Done"
