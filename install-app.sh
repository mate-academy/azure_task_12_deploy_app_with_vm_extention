#!/bin/bash
set -e

apt-get update -yq
apt-get install -yq git python3-pip python3-venv

git clone https://github.com/aezakmi683/azure_task_12_deploy_app_with_vm_extention.git /opt/azure_task_12

mkdir -p /app
cp -r /opt/azure_task_12/app/. /app/

python3 -m venv /opt/todoapp-venv
/opt/todoapp-venv/bin/pip install -r /app/requirements.txt

mv /app/todoapp.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now todoapp

