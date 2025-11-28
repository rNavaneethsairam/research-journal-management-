# Research Journal Management - Deployment Guide

## Overview
This guide covers deploying the Research Journal Management application using Docker, Kubernetes, and Ansible.

## Prerequisites

- **Docker Desktop** (with Docker & Docker Compose)
- **Kubernetes** (Minikube or cloud provider cluster)
- **Ansible** (v2.9+)
- **kubectl** CLI
- **Maven** (for building backend)
- **Node.js** (for frontend dependencies)

## Step 1: Build Docker Images

### Option A: Using Docker Compose (Local Development)

```bash
cd research-journal-management-main
docker-compose build
```

### Option B: Manual Docker Build

#### Backend Image
```bash
cd backend
mvn clean package -DskipTests
docker build -t researchjournalmanagement-backend:latest .
```

#### Frontend Image
```bash
cd frontend
npm install
docker build -t researchjournalmanagement-frontend:latest .
```

## Step 2: Deploy Using Docker Compose (Development)

```bash
docker-compose up -d
```

**Services will be available at:**
- Frontend: http://localhost:3000
- Backend API: http://localhost:9999
- MySQL: localhost:3307

**Stop containers:**
```bash
docker-compose down
```

## Step 3: Deploy to Kubernetes

### 3.1 Start Minikube (Local Kubernetes)
```bash
minikube start --driver=docker
minikube status
```

### 3.2 Load Images into Minikube
```bash
minikube image load researchjournalmanagement-backend:latest
minikube image load researchjournalmanagement-frontend:latest
```

### 3.3 Create Kubernetes Namespace
```bash
kubectl create namespace research-journal
kubectl config set-context --current --namespace=research-journal
```

### 3.4 Apply Kubernetes Manifests
```bash
# Create MySQL secret (change the password in production!)
kubectl create secret generic mysql-secret \
  --from-literal=MYSQL_ROOT_PASSWORD=root123 \
  -n research-journal

# Apply all manifests
kubectl apply -f k8s/mysql-deployment.yml -n research-journal
kubectl apply -f k8s/backend-deployment.yml -n research-journal
kubectl apply -f k8s/frontend-deployment.yml -n research-journal
```

### 3.5 Wait for Deployment
```bash
# Check pod status
kubectl get pods -n research-journal

# Wait for all pods to be ready
kubectl wait --for=condition=ready pod -l app=mysql --timeout=300s -n research-journal
kubectl wait --for=condition=ready pod -l app=backend --timeout=300s -n research-journal
kubectl wait --for=condition=ready pod -l app=frontend --timeout=300s -n research-journal
```

### 3.6 Access Services
```bash
# Get service endpoints
kubectl get services -n research-journal

# Port-forward to access frontend locally
kubectl port-forward svc/frontend 3000:80 -n research-journal

# Port-forward to access backend locally
kubectl port-forward svc/backend 8080:8080 -n research-journal
```

## Step 4: Deploy Using Ansible

### 4.1 Install Ansible
```bash
# On Windows using WSL or Git Bash
pip install ansible

# On Linux/Mac
sudo apt-get install ansible  # Ubuntu/Debian
brew install ansible          # macOS
```

### 4.2 Run Deployment Playbook
```bash
cd ansible
ansible-playbook deploy-k8s.yml
```

### 4.3 Run Cleanup (if needed)
```bash
ansible-playbook cleanup-k8s.yml
```

## Step 5: Verify Deployment

### Check All Resources
```bash
# Pods
kubectl get pods -n research-journal
kubectl describe pod <pod-name> -n research-journal

# Services
kubectl get services -n research-journal

# Deployments
kubectl get deployments -n research-journal

# Persistent Volumes
kubectl get pvc -n research-journal
```

### Check Logs
```bash
# Backend logs
kubectl logs -l app=backend -n research-journal

# Frontend logs
kubectl logs -l app=frontend -n research-journal

# MySQL logs
kubectl logs -l app=mysql -n research-journal

# Stream logs
kubectl logs -f deployment/backend -n research-journal
```

### Test Connectivity
```bash
# Access backend from within cluster
kubectl run -it --rm debug --image=curlimages/curl --restart=Never -n research-journal -- sh
curl http://backend:8080/api/health

# Check database connectivity
kubectl run -it --rm mysql-client --image=mysql:8.0 --restart=Never -n research-journal -- \
  mysql -h mysql -u root -proot123 -e "SHOW DATABASES;"
```

## Production Deployment Checklist

- [ ] Use production-grade database (RDS, Cloud SQL, etc.)
- [ ] Change default passwords in `k8s/mysql-deployment.yml`
- [ ] Update SPRING_DATASOURCE_URL for external database
- [ ] Configure resource requests and limits in deployments
- [ ] Set up persistent storage with proper backup strategy
- [ ] Configure ingress for external access
- [ ] Enable HTTPS/TLS certificates
- [ ] Set up monitoring and logging (Prometheus, ELK, etc.)
- [ ] Configure autoscaling (HPA)
- [ ] Set up CI/CD pipeline
- [ ] Create network policies for security
- [ ] Configure health checks and liveness probes

## Troubleshooting

### Pods not starting
```bash
kubectl describe pod <pod-name> -n research-journal
kubectl logs <pod-name> -n research-journal
```

### Database connection issues
```bash
# Check if MySQL is running
kubectl get pod -l app=mysql -n research-journal

# Check database credentials
kubectl get secret mysql-secret -n research-journal -o yaml
```

### Image pull issues
```bash
# Minikube specific
minikube image load <image-name>

# Check image availability
kubectl get nodes -o json | grep -A5 "Images"
```

### Service not accessible
```bash
# Check service endpoints
kubectl get endpoints -n research-journal

# Check service configuration
kubectl describe svc <service-name> -n research-journal
```

## Cleanup

### Delete Kubernetes Resources
```bash
kubectl delete namespace research-journal
```

### Stop Minikube
```bash
minikube stop
minikube delete
```

### Stop Docker Compose
```bash
docker-compose down -v
```

## Additional Resources

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Docker Documentation](https://docs.docker.com/)
- [Ansible Documentation](https://docs.ansible.com/)
- [Spring Boot on Kubernetes](https://spring.io/guides/gs/spring-boot-docker/)
- [MySQL on Kubernetes](https://kubernetes.io/docs/tasks/run-application/run-single-instance-stateful-application/)
