# Production Deployment Guide

## Table of Contents
1. [Overview](#overview)
2. [Prerequisites](#prerequisites)
3. [Docker Compose Deployment](#docker-compose-deployment)
4. [Kubernetes Deployment](#kubernetes-deployment)
5. [Ansible Automation](#ansible-automation)
6. [Security Best Practices](#security-best-practices)
7. [Monitoring and Logging](#monitoring-and-logging)
8. [Troubleshooting](#troubleshooting)
9. [Cleanup and Teardown](#cleanup-and-teardown)

## Overview

This guide covers three deployment methods for the Research Journal Management application:

1. **Docker Compose** - Best for development and testing
2. **Kubernetes** - Best for production and scaling
3. **Ansible** - Automated orchestration for both

### Architecture

```
┌─────────────────────────────────────────┐
│          Internet / Load Balancer        │
└──────────────────┬──────────────────────┘
                   │
       ┌───────────┼───────────┐
       │           │           │
   ┌─────────┐ ┌──────────┐ ┌──────────┐
   │ Frontend│ │ Backend  │ │ Database │
   │ Replica1│ │ Replica1 │ │ Primary  │
   └─────────┘ └──────────┘ └──────────┘
       │           │           │
       └───────────┼───────────┘
       ┌───────────┼───────────┐
       │           │           │
   ┌─────────┐ ┌──────────┐ ┌──────────┐
   │ Frontend│ │ Backend  │ │ Database │
   │ Replica2│ │ Replica2 │ │ Replica  │
   └─────────┘ └──────────┘ └──────────┘
```

## Prerequisites

### System Requirements
- **CPU**: 4+ cores (2 minimum for development)
- **RAM**: 8GB+ (4GB minimum for development)
- **Disk**: 20GB+ free space
- **OS**: Linux, macOS, or Windows (WSL2)

### Required Software

#### 1. Docker & Docker Compose
```bash
# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Install Docker Compose (included in Docker Desktop)
# Or install standalone:
sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.0/docker-compose-$(uname -s)-$(uname -m)" \
  -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verify
docker --version
docker-compose --version
```

#### 2. Kubernetes & Minikube (for local K8s)
```bash
# Install kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install Minikube
curl -LO https://github.com/kubernetes/minikube/releases/latest/download/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Verify
kubectl version --client
minikube version
```

#### 3. Ansible
```bash
# Install Ansible
sudo apt-get install ansible  # Ubuntu/Debian
brew install ansible          # macOS
pip install ansible           # Python package

# Verify
ansible --version
```

#### 4. Maven (for building backend)
```bash
# Install Maven
sudo apt-get install maven    # Ubuntu/Debian
brew install maven            # macOS

# Verify
mvn --version
```

#### 5. Node.js (for building frontend)
```bash
# Install Node.js
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt-get install nodejs   # Ubuntu/Debian
brew install node             # macOS

# Verify
node --version
npm --version
```

## Docker Compose Deployment

### Quick Start

```bash
# 1. Build images
docker-compose build

# 2. Start services
docker-compose up -d

# 3. Check status
docker-compose ps

# 4. View logs
docker-compose logs -f
```

### Using the Deployment Script

```bash
# Make script executable
chmod +x deploy-docker-compose.sh

# Start services
./deploy-docker-compose.sh start

# Check status
./deploy-docker-compose.sh status

# View logs
./deploy-docker-compose.sh logs backend

# Stop services
./deploy-docker-compose.sh stop

# Full cleanup
./deploy-docker-compose.sh cleanup
```

### Accessing Services

- **Frontend**: http://localhost:3000
- **Backend API**: http://localhost:9999
- **MySQL**: localhost:3307
  - Username: root
  - Password: root123
  - Database: journaldb

### Database Management

```bash
# Access MySQL shell
docker-compose exec mysql mysql -u root -proot123

# View databases
mysql> SHOW DATABASES;

# Select database
mysql> USE journaldb;

# View tables
mysql> SHOW TABLES;

# Exit
mysql> EXIT;
```

### Backup & Restore

```bash
# Backup database
docker-compose exec mysql mysqldump -u root -proot123 journaldb > backup.sql

# Restore database
docker-compose exec -T mysql mysql -u root -proot123 journaldb < backup.sql

# Backup entire MySQL
docker-compose exec mysql mysqldump -u root -proot123 --all-databases > full-backup.sql
```

## Kubernetes Deployment

### Step 1: Build Docker Images

```bash
# Backend
cd backend
mvn clean package -DskipTests
docker build -t researchjournalmanagement-backend:latest .

# Frontend
cd ../frontend
npm install
npm run build
docker build -t researchjournalmanagement-frontend:latest .

cd ..
```

### Step 2: Start Minikube

```bash
# Start with custom settings
minikube start \
  --driver=docker \
  --memory=4096 \
  --cpus=2 \
  --disk-size=20g

# Verify
minikube status
minikube ip
```

### Step 3: Using the Deployment Script

```bash
# Make script executable
chmod +x deploy-kubernetes.sh

# Start Kubernetes deployment
./deploy-kubernetes.sh start

# Check status
./deploy-kubernetes.sh status

# View logs
./deploy-kubernetes.sh logs backend

# Show access information
./deploy-kubernetes.sh access

# Cleanup
./deploy-kubernetes.sh cleanup
```

### Step 4: Manual Kubernetes Commands

```bash
# Create namespace
kubectl create namespace research-journal

# Apply manifests
kubectl apply -f k8s/mysql-deployment-enhanced.yml
kubectl apply -f k8s/backend-deployment-enhanced.yml
kubectl apply -f k8s/frontend-deployment-enhanced.yml

# Check pods
kubectl get pods -n research-journal -w

# Check services
kubectl get services -n research-journal

# Port forward frontend
kubectl port-forward -n research-journal svc/frontend 3000:80

# Port forward backend
kubectl port-forward -n research-journal svc/backend 8080:8080
```

### Accessing Services in Kubernetes

```bash
# Frontend (via port-forward)
kubectl port-forward -n research-journal svc/frontend 3000:80
# Visit: http://localhost:3000

# Backend (via port-forward)
kubectl port-forward -n research-journal svc/backend 8080:8080
# Visit: http://localhost:8080/api

# Database (from within cluster)
kubectl run -it --rm mysql-client \
  --image=mysql:8.0 \
  --restart=Never \
  -n research-journal \
  -- mysql -h mysql -u root -proot123
```

### Kubernetes Health Checks

```bash
# Check pod logs
kubectl logs -n research-journal deployment/backend
kubectl logs -n research-journal deployment/frontend
kubectl logs -n research-journal deployment/mysql

# Describe resources
kubectl describe pod -l app=backend -n research-journal
kubectl describe service -n research-journal

# Execute commands in pods
kubectl exec -it <pod-name> -n research-journal -- /bin/bash

# Get resource usage
kubectl top nodes
kubectl top pods -n research-journal
```

## Ansible Automation

### Setup Ansible

```bash
# Create inventory file
mkdir -p ansible/inventory
cat > ansible/inventory/hosts <<EOF
[local]
localhost ansible_connection=local

[kubernetes]
localhost ansible_connection=local

[production]
prod-server ansible_host=prod.example.com ansible_user=ubuntu
EOF

# Create ansible config
cat > ansible.cfg <<EOF
[defaults]
inventory = ./ansible/inventory/hosts
host_key_checking = False
become = yes
become_method = sudo
EOF
```

### Run Deployment Playbooks

```bash
# Deploy to Kubernetes using enhanced playbook
cd ansible
ansible-playbook deploy-k8s-enhanced.yml -v

# Deploy with specific tags
ansible-playbook deploy-k8s-enhanced.yml -t "docker_images" -v
ansible-playbook deploy-k8s-enhanced.yml -t "k8s_setup" -v
ansible-playbook deploy-k8s-enhanced.yml -t "deployment" -v

# Dry run (check mode)
ansible-playbook deploy-k8s-enhanced.yml --check -v

# Cleanup
ansible-playbook cleanup-k8s-enhanced.yml -v
```

### Advanced Ansible Usage

```bash
# Deploy specific roles
ansible-playbook deploy-k8s-enhanced.yml -k "Kubernetes Namespace and Secrets"

# Limit to specific hosts
ansible-playbook deploy-k8s-enhanced.yml -l local -v

# Show variables
ansible-playbook deploy-k8s-enhanced.yml -e "{'namespace': 'prod-journal'}" -v

# Debug mode
ansible-playbook deploy-k8s-enhanced.yml -vvv
```

## Security Best Practices

### 1. Secrets Management

```bash
# Never commit secrets to git
echo ".env" >> .gitignore
echo "secrets/" >> .gitignore

# Use Kubernetes secrets for sensitive data
kubectl create secret generic app-secrets \
  --from-literal=db-password=<secure-password> \
  --from-literal=jwt-secret=<jwt-secret> \
  -n research-journal

# Reference in deployments
env:
- name: DB_PASSWORD
  valueFrom:
    secretKeyRef:
      name: app-secrets
      key: db-password
```

### 2. Network Policies

```bash
# Apply network policies
kubectl apply -f k8s/network-ingress-config.yml

# Verify network policies
kubectl get networkpolicies -n research-journal
```

### 3. RBAC (Role-Based Access Control)

```bash
# Create service account
kubectl create serviceaccount app-user -n research-journal

# Create role
kubectl create role app-role \
  --verb=get,list,watch \
  --resource=pods,services \
  -n research-journal

# Bind role to service account
kubectl create rolebinding app-binding \
  --role=app-role \
  --serviceaccount=research-journal:app-user \
  -n research-journal
```

### 4. Resource Limits & Quotas

```bash
# Set namespace quotas
kubectl apply -f - <<EOF
apiVersion: v1
kind: ResourceQuota
metadata:
  name: research-journal-quota
  namespace: research-journal
spec:
  hard:
    requests.cpu: "4"
    requests.memory: "4Gi"
    limits.cpu: "8"
    limits.memory: "8Gi"
    pods: "20"
EOF
```

### 5. Security Context

```yaml
# In deployment spec
securityContext:
  runAsNonRoot: true
  runAsUser: 1000
  fsGroup: 2000
  capabilities:
    drop:
    - ALL
```

## Monitoring and Logging

### Prometheus Metrics

```bash
# Install Prometheus Operator
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/kube-prometheus-stack \
  -n monitoring \
  --create-namespace

# Port forward Prometheus
kubectl port-forward -n monitoring svc/prometheus-kube-prometheus-prometheus 9090:9090
# Visit: http://localhost:9090
```

### Logging with ELK Stack

```bash
# Install Elasticsearch
helm install elasticsearch elastic/elasticsearch -n logging --create-namespace

# Install Logstash
helm install logstash elastic/logstash -n logging

# Install Kibana
helm install kibana elastic/kibana -n logging

# Port forward Kibana
kubectl port-forward -n logging svc/kibana 5601:5601
# Visit: http://localhost:5601
```

### Viewing Logs

```bash
# Stream logs from deployment
kubectl logs -f deployment/backend -n research-journal

# View logs from specific pod
kubectl logs <pod-name> -n research-journal

# View logs with timestamps
kubectl logs <pod-name> -n research-journal --timestamps=true

# View previous logs (if pod crashed)
kubectl logs <pod-name> -n research-journal --previous

# View logs from all pods with label
kubectl logs -f -l app=backend -n research-journal --all-containers=true
```

## Troubleshooting

### Common Issues and Solutions

#### Issue 1: Pods not starting

```bash
# Check pod status
kubectl describe pod <pod-name> -n research-journal

# Check pod logs
kubectl logs <pod-name> -n research-journal

# Check events
kubectl get events -n research-journal --sort-by='.lastTimestamp'
```

#### Issue 2: Image pull errors

```bash
# Load images for Minikube
minikube image load researchjournalmanagement-backend:latest
minikube image load researchjournalmanagement-frontend:latest

# Check available images
docker images | grep researchjournal
minikube image ls
```

#### Issue 3: Database connection errors

```bash
# Test database connectivity
kubectl run -it --rm mysql-client \
  --image=mysql:8.0 \
  --restart=Never \
  -n research-journal \
  -- mysql -h mysql -u root -proot123 -e "SELECT 1;"

# Check MySQL pod
kubectl logs deployment/mysql -n research-journal
kubectl exec deployment/mysql -n research-journal -- mysql -u root -proot123 -e "SHOW DATABASES;"
```

#### Issue 4: Service not accessible

```bash
# Check service endpoints
kubectl get endpoints -n research-journal

# Check service configuration
kubectl get service <service-name> -n research-journal -o yaml

# Test service connectivity
kubectl run -it --rm test-pod \
  --image=curlimages/curl \
  --restart=Never \
  -n research-journal \
  -- curl http://backend:8080/api/health
```

## Cleanup and Teardown

### Docker Compose Cleanup

```bash
# Stop and remove containers
docker-compose down

# Remove volumes
docker-compose down -v

# Remove images
docker-compose down --rmi all

# Full cleanup
./deploy-docker-compose.sh cleanup
```

### Kubernetes Cleanup

```bash
# Delete specific deployment
kubectl delete deployment backend -n research-journal

# Delete entire namespace
kubectl delete namespace research-journal

# Using script
./deploy-kubernetes.sh cleanup

# Stop Minikube
minikube stop

# Delete Minikube
minikube delete
```

### Docker Cleanup

```bash
# Remove unused containers
docker container prune

# Remove unused images
docker image prune -a

# Remove unused volumes
docker volume prune

# Remove unused networks
docker network prune
```

## Additional Resources

- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/)
- [Ansible Documentation](https://docs.ansible.com/)
- [Spring Boot Docker Guide](https://spring.io/guides/gs/spring-boot-docker/)

## Support

For issues and troubleshooting:
1. Check the logs: `kubectl logs`, `docker logs`
2. Describe resources: `kubectl describe`
3. Check events: `kubectl get events`
4. Verify configuration: `kubectl get -o yaml`

Last Updated: 2024
