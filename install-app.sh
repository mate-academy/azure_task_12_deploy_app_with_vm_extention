#!/bin/bash
set -e

export DEBIAN_FRONTEND=noninteractive

apt-get update -yq
apt-get install -yq software-properties-common
add-apt-repository -y universe
apt-get update -yq
apt-get install -yq python3-pip git

mkdir -p /app
cd /tmp
rm -rf azure_task_12_deploy_app_with_vm_extention
git clone https://github.com/DmytroPoshyvak/azure_task_12_deploy_app_with_vm_extention.git
cp -r azure_task_12_deploy_app_with_vm_extention/app/* /app

mv /app/todoapp.service /etc/systemd/system/
systemctl daemon-reload
systemctl start todoapp
systemctl enable todoapp