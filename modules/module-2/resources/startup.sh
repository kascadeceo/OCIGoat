#!/bin/bash
set -e

echo "=== OCIGOAT Module 2 Bastion Startup ==="

sudo yum install -y python3 python3-pip jq
sudo pip3 install oci-cli

mkdir -p /home/opc/.kube

oci ce cluster create-kubeconfig \
  --cluster-id PLACEHOLDER \
  --file /home/opc/.kube/config \
  --region ${region} \
  --token-version 2.0.0 \
  --kube-endpoint PUBLIC_ENDPOINT

echo 'alias k=kubectl' >> /home/opc/.bashrc

chown -R opc:opc /home/opc/.kube /home/opc/.bashrc

echo "=== OCIGOAT Bastion Ready ==="
echo "Use kubectl to interact with the OKE cluster."
