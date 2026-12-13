#!/bin/bash

set -e

cloud-init status --wait

# Install required packages
apt-get update -yq
apt-get install python3-pip git -yq

# Create application directory
mkdir -p /app

# Clone the repository
git clone https://github.com/annababoi/azure_task_12_deploy_app_with_vm_extention.git

# Copy application files
cp -r azure_task_12_deploy_app_with_vm_extention/app/* /app/

# Configure application service
mv /app/todoapp.service /etc/systemd/system/

chmod +x /app/start.sh

systemctl daemon-reload
systemctl enable todoapp
systemctl restart todoapp