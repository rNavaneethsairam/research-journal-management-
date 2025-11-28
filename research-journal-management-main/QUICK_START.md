# Deployment Quick Reference

## 🚀 Quick Start

### Option 1: Windows Users
```bash
# Simple interactive menu
deploy.bat

# Or specific commands
deploy.bat 1   # Start Docker Compose
deploy.bat 5   # Start Kubernetes
```

### Option 2: Linux/Mac Users
```bash
# Docker Compose
chmod +x deploy-docker-compose.sh
./deploy-docker-compose.sh start

# Kubernetes
chmod +x deploy-kubernetes.sh
./deploy-kubernetes.sh start

# Ansible
cd ansible
ansible-playbook deploy-k8s-enhanced.yml -v
```

## 📋 What's Included

### New Deployment Files
```
✅ deploy.bat                          # Windows deployment menu
✅ deploy-docker-compose.sh            # Docker Compose automation (Linux/Mac)
✅ deploy-kubernetes.sh                # Kubernetes automation (Linux/Mac)
✅ ansible/deploy-k8s-enhanced.yml     # Enhanced Ansible playbook
✅ ansible/cleanup-k8s-enhanced.yml    # Enhanced cleanup playbook
✅ k8s/mysql-deployment-enhanced.yml   # Production MySQL
✅ k8s/backend-deployment-enhanced.yml # Production Backend
✅ k8s/frontend-deployment-enhanced.yml # Production Frontend
✅ k8s/network-ingress-config.yml      # Network & security config
✅ DEPLOYMENT_GUIDE.md                 # Quick start guide
✅ PRODUCTION_DEPLOYMENT.md            # Comprehensive guide
✅ DEPLOYMENT_FILES_SUMMARY.md         # Files overview
```

## 🐳 Docker Compose (Development)

**Best for**: Local development and testing

### Start
```bash
# Windows
deploy.bat 1

# Linux/Mac
./deploy-docker-compose.sh start
```

### Access
- Frontend: http://localhost:3000
- Backend API: http://localhost:9999
- MySQL: localhost:3307 (root:root123)

### Stop
```bash
# Windows
deploy.bat 2

# Linux/Mac
./deploy-docker-compose.sh stop
```

## ☸️ Kubernetes (Production)

**Best for**: Production deployments and scaling

### Prerequisites
1. **Docker** - `docker --version`
2. **kubectl** - `kubectl version --client`
3. **Minikube** - `minikube version` (for local K8s)

### Start
```bash
# Windows
deploy.bat 5

# Linux/Mac
./deploy-kubernetes.sh start
```

### Access Services
```bash
# Terminal 1: Forward frontend port
kubectl port-forward -n research-journal svc/frontend 3000:80

# Terminal 2: Forward backend port
kubectl port-forward -n research-journal svc/backend 8080:8080
```

Then visit: http://localhost:3000

### Check Status
```bash
# Windows
deploy.bat 7

# Linux/Mac
./deploy-kubernetes.sh status
```

### View Logs
```bash
# Windows
deploy.bat 4 backend

# Linux/Mac
./deploy-kubernetes.sh logs backend
```

## 🎮 Ansible (Automated)

**Best for**: Infrastructure-as-code and CI/CD

### Run Deployment
```bash
cd ansible
ansible-playbook deploy-k8s-enhanced.yml -v
```

### Run Cleanup
```bash
ansible-playbook cleanup-k8s-enhanced.yml -v
```

### Check Mode (Dry Run)
```bash
ansible-playbook deploy-k8s-enhanced.yml --check -v
```

## 🛠️ Common Tasks

### View Logs
```bash
# Docker Compose
docker-compose logs -f backend

# Kubernetes
kubectl logs -f deployment/backend -n research-journal
```

### Access Database
```bash
# Docker Compose
docker-compose exec mysql mysql -u root -proot123 journaldb

# Kubernetes
kubectl run -it --rm mysql-client \
  --image=mysql:8.0 \
  --restart=Never \
  -n research-journal \
  -- mysql -h mysql -u root -proot123
```

### Backup Database
```bash
# Docker Compose
docker-compose exec mysql mysqldump -u root -proot123 journaldb > backup.sql

# Kubernetes
kubectl exec deployment/mysql -n research-journal -- \
  mysqldump -u root -proot123 research_journal_db > backup.sql
```

### Scale Services
```bash
# Scale backend to 3 replicas
kubectl scale deployment/backend --replicas=3 -n research-journal

# Scale frontend to 4 replicas
kubectl scale deployment/frontend --replicas=4 -n research-journal
```

### Restart Services
```bash
# Kubernetes
kubectl rollout restart deployment/backend -n research-journal

# Docker Compose
docker-compose restart backend
```

## 📊 Performance Tuning

### Resource Limits
- **Backend**: 512Mi-1Gi RAM, 250m-500m CPU
- **Frontend**: 128Mi-512Mi RAM, 100m-250m CPU
- **MySQL**: 512Mi-1Gi RAM, 250m-500m CPU

### Scaling
- **Min Replicas**: 2
- **Max Replicas**: 5
- **CPU Target**: 70%
- **Memory Target**: 80%

## 🔒 Security

### Change Default Passwords
```bash
# Update in k8s/mysql-deployment-enhanced.yml
kubectl delete secret mysql-secret -n research-journal
kubectl create secret generic mysql-secret \
  --from-literal=MYSQL_ROOT_PASSWORD=<new-password> \
  -n research-journal
```

### Enable HTTPS
1. Install cert-manager
2. Configure Ingress with TLS
3. Update domain name in network-ingress-config.yml

## 🐛 Troubleshooting

### Docker Compose Not Starting
```bash
# Check if Docker is running
docker ps

# View full logs
docker-compose logs

# Rebuild images
docker-compose build --no-cache
```

### Kubernetes Pods Not Ready
```bash
# Check pod status
kubectl describe pod <pod-name> -n research-journal

# Check logs
kubectl logs <pod-name> -n research-journal

# Check events
kubectl get events -n research-journal
```

### Database Connection Failed
```bash
# Test connectivity
kubectl run -it --rm test \
  --image=mysql:8.0 \
  --restart=Never \
  -n research-journal \
  -- mysql -h mysql -u root -proot123 -e "SELECT 1;"

# Check MySQL logs
kubectl logs deployment/mysql -n research-journal
```

### Port Already in Use
```bash
# Find what's using the port
# Windows
netstat -ano | findstr :3000

# Linux/Mac
lsof -i :3000

# Kill the process
# Windows
taskkill /PID <PID> /F

# Linux/Mac
kill -9 <PID>
```

## 📚 Full Documentation

For detailed information, see:
- **DEPLOYMENT_GUIDE.md** - Quick deployment instructions
- **PRODUCTION_DEPLOYMENT.md** - Comprehensive production guide
- **DEPLOYMENT_FILES_SUMMARY.md** - Complete files overview

## 🔗 Useful Links

- [Docker Documentation](https://docs.docker.com/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Minikube Documentation](https://minikube.sigs.k8s.io/)
- [Ansible Documentation](https://docs.ansible.com/)

## 📞 Support

If you encounter issues:

1. **Check logs**: `docker-compose logs` or `kubectl logs`
2. **Verify prerequisites**: Ensure Docker, kubectl are installed
3. **Review documentation**: See PRODUCTION_DEPLOYMENT.md
4. **Check configuration**: Verify secrets, environment variables

## ✅ Deployment Checklist

- [ ] Install Docker Desktop
- [ ] Install kubectl and Minikube (optional)
- [ ] Build Docker images
- [ ] Start services with deploy script
- [ ] Access frontend at http://localhost:3000
- [ ] Verify backend connectivity
- [ ] Check database health
- [ ] Review logs for errors
- [ ] Test basic application functionality

## 🎯 Next Steps

1. **Immediate**: Get it running locally with Docker Compose
2. **Short-term**: Test Kubernetes deployment locally
3. **Medium-term**: Set up monitoring and logging
4. **Long-term**: Configure CI/CD pipeline and cloud deployment

---

**Need Help?** Refer to the comprehensive guides included in the project!
