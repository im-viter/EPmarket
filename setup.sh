#!/bin/bash

# Create user
sudo adduser part
sudo usermod -aG sudo part

# Set maximum logins
echo "part hard maxlogins 5" | sudo tee -a /etc/security/limits.conf

# Update and upgrade packages
sudo apt update
sudo apt upgrade -y

# Set hostname
sudo hostnamectl set-hostname ep4-node

# Set timezone
sudo timedatectl set-timezone Asia/Tehran
sudo update-locale LC_TIME=en_GB.UTF-8
