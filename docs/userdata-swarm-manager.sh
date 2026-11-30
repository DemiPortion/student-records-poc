#!/bin/bash -xe
apt update -y
apt install -y docker.io awscli
systemctl enable --now docker
export AWS_DEFAULT_REGION=us-east-1
IP=$(hostname -I | awk '{print $1}')
docker swarm init --advertise-addr $IP
TOKEN=$(docker swarm join-token -q worker)
aws ssm put-parameter --name /student/swarm/token --value "$TOKEN" --type SecureString --overwrite
aws ssm put-parameter --name /student/swarm/manager-ip --value "$IP" --type String --overwrite