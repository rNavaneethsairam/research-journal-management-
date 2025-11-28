# 📋 DEPLOYMENT CHECKLIST

## Pre-Deployment Setup

### Prerequisites Installation
- [ ] **Docker Desktop** installed
  - Windows/Mac: https://www.docker.com/products/docker-desktop
  - Linux: `curl -fsSL https://get.docker.com -o get-docker.sh && sudo sh get-docker.sh`
  - Verify: `docker --version`

- [ ] **kubectl** installed (for Kubernetes)
  - Linux: https://kubernetes.io/docs/tasks/tools/#kubectl
  - macOS: `brew install kubectl`
  - Windows: `choco install kubernetes-cli`
  - Verify: `kubectl version --client`

- [ ] **Minikube** installed (for local Kubernetes)
  - Linux/Mac/Windows: https://minikube.sigs.k8s.io/docs/start/
  - Verify: `minikube version`

- [ ] **Ansible** installed (optional, for automation)
  - Linux: `sudo apt-get install ansible`
  - macOS: `brew install ansible`
  - Windows/Other: `pip install ansible`
  - Verify: `ansible --version`

### System Requirements
- [ ] 4+ CPU cores available
- [ ] 8GB+ RAM available
- [ ] 20GB+ free disk space
- [ ] Internet connection for downloading images

---

## Docker Compose Deployment (Development)

### Before Starting
- [ ] All prerequisites installed
- [ ] Docker daemon running
- [ ] Navigate to project root directory

### Deployment Steps
- [ ] Review `QUICK_START.md`
- [ ] Run `docker-compose build`
- [ ] Run `docker-compose up -d`
- [ ] Wait 30 seconds for services to start
- [ ] Verify with `docker-compose ps`

### Testing
- [ ] Frontend accessible at http://localhost:3000
- [ ] Backend accessible at http://localhost:9999
- [ ] Can log in to MySQL: `docker-compose exec mysql mysql -u root -proot123`
- [ ] Check application logs: `docker-compose logs backend`

### Verification Checklist
- [ ] All containers are running (Status: Up)
- [ ] No containers are restarting
- [ ] Logs show no errors
- [ ] Application loads in browser
- [ ] Can submit a paper (if backend is working)

### If Issues Occur
- [ ] Check `docker-compose logs` for errors
- [ ] Review "Troubleshooting" section in DEPLOYMENT_GUIDE.md
- [ ] Verify ports aren't already in use
- [ ] Try `docker-compose restart`

### Cleanup
- [ ] When done testing: `docker-compose down`
- [ ] To remove volumes: `docker-compose down -v`
- [ ] To remove images: `docker-compose down --rmi all`

---

## Kubernetes Deployment (Production)

### Prerequisites
- [ ] All Docker prerequisites installed
- [ ] kubectl installed
- [ ] Minikube installed
- [ ] Docker images built or available

### Build Docker Images (if needed)
- [ ] Navigate to `backend/` directory
- [ ] Build backend: `mvn clean package -DskipTests && docker build -t researchjournalmanagement-backend:latest .`
- [ ] Navigate to `frontend/` directory
- [ ] Build frontend: `npm install && npm run build && docker build -t researchjournalmanagement-frontend:latest .`

### Start Minikube
- [ ] Run `minikube start --driver=docker --memory=4096 --cpus=2`
- [ ] Wait for Minikube to be ready: `minikube status`
- [ ] Get Minikube IP: `minikube ip`

### Deploy to Kubernetes

#### Option A: Using Automation Script (Easiest)
- [ ] Run `./deploy-kubernetes.sh start` (Linux/Mac)
- [ ] Or run `deploy.bat 5` (Windows)
- [ ] Wait for all pods to be ready (3-5 minutes)
- [ ] Verify deployment with `./deploy-kubernetes.sh status`

#### Option B: Manual Steps
- [ ] Create namespace: `kubectl create namespace research-journal`
- [ ] Create secrets: `kubectl create secret generic mysql-secret --from-literal=MYSQL_ROOT_PASSWORD=root123 -n research-journal`
- [ ] Apply MySQL: `kubectl apply -f k8s/mysql-deployment-enhanced.yml`
- [ ] Apply Backend: `kubectl apply -f k8s/backend-deployment-enhanced.yml`
- [ ] Apply Frontend: `kubectl apply -f k8s/frontend-deployment-enhanced.yml`

### Verify Deployment
- [ ] Check pods: `kubectl get pods -n research-journal`
- [ ] All pods showing "Running" status
- [ ] Check services: `kubectl get services -n research-journal`
- [ ] Check deployments: `kubectl get deployments -n research-journal`
- [ ] Review logs: `kubectl logs deployment/mysql -n research-journal`

### Access Application

#### Terminal 1: Frontend
```bash
kubectl port-forward -n research-journal svc/frontend 3000:80
```
- [ ] Port forward running without errors

#### Terminal 2: Backend
```bash
kubectl port-forward -n research-journal svc/backend 8080:8080
```
- [ ] Port forward running without errors

#### Browser
- [ ] Visit http://localhost:3000
- [ ] Frontend loads successfully
- [ ] Can see the application UI
- [ ] Try logging in (API calls should work)

### Testing
- [ ] Create an account (tests database connection)
- [ ] Submit a paper (tests full stack)
- [ ] View submitted papers (tests data retrieval)
- [ ] Check logs for errors: `kubectl logs -f deployment/backend -n research-journal`

### If Issues Occur
- [ ] Describe pod: `kubectl describe pod <pod-name> -n research-journal`
- [ ] Check pod logs: `kubectl logs <pod-name> -n research-journal`
- [ ] Check events: `kubectl get events -n research-journal`
- [ ] Review "Troubleshooting" in PRODUCTION_DEPLOYMENT.md

### Cleanup Kubernetes
- [ ] Stop port-forwards (Ctrl+C)
- [ ] Delete namespace: `kubectl delete namespace research-journal`
- [ ] Stop Minikube: `minikube stop`
- [ ] (Optional) Delete Minikube: `minikube delete`

---

## Ansible Deployment (Automated)

### Prerequisites
- [ ] All Kubernetes prerequisites installed
- [ ] Ansible installed: `ansible --version`
- [ ] Inventory file configured (optional)

### Review Configuration
- [ ] Read `ansible/deploy-k8s-enhanced.yml`
- [ ] Verify namespace name (default: "research-journal")
- [ ] Review resource specifications
- [ ] Check passwords/secrets policy

### Dry Run (Recommended First)
- [ ] Navigate to `ansible/` directory
- [ ] Run: `ansible-playbook deploy-k8s-enhanced.yml --check -v`
- [ ] Review output for any issues
- [ ] No changes should be made with `--check`

### Deploy
- [ ] Run: `ansible-playbook deploy-k8s-enhanced.yml -v`
- [ ] Watch for "TASK" output
- [ ] Wait for all tasks to complete
- [ ] Review final summary

### Verification
- [ ] Check deployment status
- [ ] Verify all pods are running
- [ ] Port-forward and test application
- [ ] Review logs for any warnings

### If Issues Occur
- [ ] Check Ansible logs: `tail deployment.log`
- [ ] Run with more verbosity: `ansible-playbook ... -vvv`
- [ ] Verify kubectl access: `kubectl get nodes`
- [ ] Check Minikube: `minikube status`

### Cleanup with Ansible
- [ ] Run: `ansible-playbook cleanup-k8s-enhanced.yml -v`
- [ ] Confirm deletion when prompted
- [ ] Database backup will be created automatically
- [ ] Verify resources deleted: `kubectl get namespace research-journal`

---

## Post-Deployment Configuration

### Security Updates
- [ ] Change MySQL root password in production
- [ ] Update JWT secret in backend configuration
- [ ] Change default API keys if any
- [ ] Review and update network policies

### Monitoring Setup (Production)
- [ ] Install Prometheus for metrics
- [ ] Install ELK Stack for logging
- [ ] Configure alerting rules
- [ ] Set up health check dashboards

### Backup Configuration
- [ ] Automate daily database backups
- [ ] Test backup restoration
- [ ] Store backups securely
- [ ] Document backup/restore procedures

### Performance Tuning
- [ ] Review resource limits
- [ ] Configure HPA (Horizontal Pod Autoscaler)
- [ ] Enable caching where applicable
- [ ] Monitor and optimize queries

### High Availability
- [ ] Ensure multi-replica setup
- [ ] Configure pod disruption budgets
- [ ] Test pod eviction scenarios
- [ ] Plan disaster recovery

---

## Documentation Review

Essential reading in order:
- [ ] **QUICK_START.md** (5 min) - Fast reference
- [ ] **DEPLOYMENT_GUIDE.md** (15 min) - Instructions
- [ ] **PRODUCTION_DEPLOYMENT.md** (30 min) - Comprehensive guide
- [ ] **DEPLOYMENT_FILES_SUMMARY.md** (10 min) - File reference

---

## Troubleshooting Quick Reference

### Common Issues

**Docker won't start**
- [ ] Ensure Docker Desktop is installed
- [ ] Check Docker daemon is running
- [ ] Try: `docker version`

**Kubernetes pods not starting**
- [ ] Check pod description: `kubectl describe pod <name> -n research-journal`
- [ ] Check logs: `kubectl logs <name> -n research-journal`
- [ ] Verify images loaded: `minikube image ls`

**Database connection failed**
- [ ] Check MySQL pod is running: `kubectl get pod -l app=mysql`
- [ ] Test connectivity: `kubectl run -it --rm test --image=mysql -- mysql -h mysql -u root -proot123 -e "SELECT 1;"`

**Port already in use**
- [ ] Windows: `netstat -ano | findstr :3000`
- [ ] Linux/Mac: `lsof -i :3000`
- [ ] Kill process if needed

**Out of memory errors**
- [ ] Increase Docker memory allocation
- [ ] Reduce replica counts
- [ ] Lower resource requests/limits

---

## Performance Validation

After successful deployment:
- [ ] Measure startup time
- [ ] Monitor CPU/memory usage: `kubectl top pods -n research-journal`
- [ ] Test under load
- [ ] Verify auto-scaling works
- [ ] Check response times

---

## Production Readiness Checklist

- [ ] All tests passing
- [ ] Security review completed
- [ ] Monitoring configured
- [ ] Backup strategy implemented
- [ ] Disaster recovery plan ready
- [ ] Documentation updated
- [ ] Team trained
- [ ] Rollback procedure documented

---

## Weekly Maintenance Tasks

- [ ] Review logs for errors/warnings
- [ ] Check resource usage trends
- [ ] Verify backups completed
- [ ] Monitor deployment health
- [ ] Review security alerts
- [ ] Update dependency versions (if needed)
- [ ] Test disaster recovery procedures

---

## Sign-Off

- [ ] Development environment working ✅
- [ ] Testing environment working ✅
- [ ] Production environment prepared ✅
- [ ] Documentation complete ✅
- [ ] Team trained ✅
- [ ] Ready for production deployment ✅

---

## Additional Notes

Use this space for project-specific notes:

```
Notes:
- _____________________________________________
- _____________________________________________
- _____________________________________________
```

---

## Support Contact

For issues or questions:
1. Check the troubleshooting guides in PRODUCTION_DEPLOYMENT.md
2. Review logs and events
3. Consult the tool documentation (Docker, Kubernetes, Ansible)
4. Create detailed issue report with logs

---

**Last Updated**: 2024  
**Version**: 1.0  
**Status**: Ready for Use ✅
