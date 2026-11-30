#!/bin/bash -xe
apt update -y
apt install -y docker.io awscli
systemctl enable --now docker
export AWS_DEFAULT_REGION=us-east-1
for i in $(seq 1 30); do
  TOKEN=$(aws ssm get-parameter --name /student/swarm/token --with-decryption --query Parameter.Value --output text) && break
  sleep 10
done
MIP=$(aws ssm get-parameter --name /student/swarm/manager-ip --query Parameter.Value --output text)
docker swarm join --token "$TOKEN" "$MIP:2377"