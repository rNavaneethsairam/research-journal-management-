#!/bin/bash
# Research Journal Management - Kubernetes Deployment Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NAMESPACE="research-journal"
MANIFESTS_DIR="k8s"
LOG_FILE="k8s-deployment.log"

# Functions
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')]${NC} $1" | tee -a "$LOG_FILE"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1" | tee -a "$LOG_FILE"
    exit 1
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1" | tee -a "$LOG_FILE"
}

info() {
    echo -e "${BLUE}[INFO]${NC} $1" | tee -a "$LOG_FILE"
}

check_prerequisites() {
    log "Checking prerequisites..."
    
    if ! command -v docker &> /dev/null; then
        error "Docker is not installed"
    fi
    log "Docker found: $(docker --version)"
    
    if ! command -v kubectl &> /dev/null; then
        error "kubectl is not installed"
    fi
    log "kubectl found: $(kubectl version --client --short)"
    
    if ! command -v minikube &> /dev/null; then
        warning "Minikube not found - ensure your Kubernetes cluster is running"
    else
        log "Minikube found: $(minikube version)"
    fi
}

start_minikube() {
    log "Checking Minikube status..."
    
    if ! minikube status &> /dev/null; then
        log "Starting Minikube..."
        minikube start --driver=docker --memory=4096 --cpus=2
        log "Minikube started successfully"
    else
        log "Minikube is already running"
    fi
}

load_images() {
    log "Loading Docker images into Minikube..."
    
    if docker image inspect researchjournalmanagement-backend:latest &> /dev/null; then
        minikube image load researchjournalmanagement-backend:latest
        log "Backend image loaded"
    else
        warning "Backend image not found - ensure you've built it with: docker build -t researchjournalmanagement-backend:latest ./backend"
    fi
    
    if docker image inspect researchjournalmanagement-frontend:latest &> /dev/null; then
        minikube image load researchjournalmanagement-frontend:latest
        log "Frontend image loaded"
    else
        warning "Frontend image not found - ensure you've built it with: docker build -t researchjournalmanagement-frontend:latest ./frontend"
    fi
}

create_namespace() {
    log "Creating namespace: $NAMESPACE"
    kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f -
    log "Namespace created successfully"
}

create_secrets() {
    log "Creating Kubernetes secrets..."
    
    kubectl create secret generic mysql-secret \
        --from-literal=MYSQL_ROOT_PASSWORD=root123 \
        --from-literal=MYSQL_USER=journal_user \
        --from-literal=MYSQL_PASSWORD=journal_password \
        -n "$NAMESPACE" \
        --dry-run=client -o yaml | kubectl apply -f -
    
    log "Secrets created successfully"
}

deploy_manifests() {
    log "Deploying Kubernetes manifests..."
    
    # Use enhanced manifests if available
    if [ -f "$MANIFESTS_DIR/mysql-deployment-enhanced.yml" ]; then
        log "Deploying enhanced MySQL manifest..."
        kubectl apply -f "$MANIFESTS_DIR/mysql-deployment-enhanced.yml"
    else
        log "Deploying MySQL manifest..."
        kubectl apply -f "$MANIFESTS_DIR/mysql-deployment.yml"
    fi
    
    if [ -f "$MANIFESTS_DIR/backend-deployment-enhanced.yml" ]; then
        log "Deploying enhanced Backend manifest..."
        kubectl apply -f "$MANIFESTS_DIR/backend-deployment-enhanced.yml"
    else
        log "Deploying Backend manifest..."
        kubectl apply -f "$MANIFESTS_DIR/backend-deployment.yml"
    fi
    
    if [ -f "$MANIFESTS_DIR/frontend-deployment-enhanced.yml" ]; then
        log "Deploying enhanced Frontend manifest..."
        kubectl apply -f "$MANIFESTS_DIR/frontend-deployment-enhanced.yml"
    else
        log "Deploying Frontend manifest..."
        kubectl apply -f "$MANIFESTS_DIR/frontend-deployment.yml"
    fi
    
    # Optional: Apply network policies and ingress
    if [ -f "$MANIFESTS_DIR/network-ingress-config.yml" ]; then
        log "Applying network policies and ingress configuration..."
        kubectl apply -f "$MANIFESTS_DIR/network-ingress-config.yml" || warning "Ingress configuration may require additional setup"
    fi
}

wait_for_deployment() {
    log "Waiting for deployments to be ready (timeout: 5 minutes)..."
    
    log "Waiting for MySQL..."
    kubectl wait --for=condition=ready pod -l app=mysql --timeout=300s -n "$NAMESPACE" || warning "MySQL deployment may be taking longer"
    
    log "Waiting for Backend..."
    kubectl wait --for=condition=ready pod -l app=backend --timeout=300s -n "$NAMESPACE" || warning "Backend deployment may be taking longer"
    
    log "Waiting for Frontend..."
    kubectl wait --for=condition=ready pod -l app=frontend --timeout=300s -n "$NAMESPACE" || warning "Frontend deployment may be taking longer"
}

show_status() {
    log "Deployment Status"
    
    echo ""
    log "Pods:"
    kubectl get pods -n "$NAMESPACE" -o wide
    
    echo ""
    log "Services:"
    kubectl get services -n "$NAMESPACE" -o wide
    
    echo ""
    log "Deployments:"
    kubectl get deployments -n "$NAMESPACE"
    
    echo ""
    log "Persistent Volume Claims:"
    kubectl get pvc -n "$NAMESPACE"
}

show_access_info() {
    log "Access Information"
    
    echo ""
    echo "To access services locally, use port-forwarding:"
    echo ""
    echo "  Frontend (http://localhost:3000):"
    echo "    kubectl port-forward -n $NAMESPACE svc/frontend 3000:80"
    echo ""
    echo "  Backend (http://localhost:8080):"
    echo "    kubectl port-forward -n $NAMESPACE svc/backend 8080:8080"
    echo ""
    
    if minikube status &> /dev/null; then
        echo "Minikube IP: $(minikube ip)"
        echo ""
        if command -v minikube &> /dev/null; then
            echo "Frontend URL: $(minikube service frontend -n $NAMESPACE --url 2>/dev/null || echo 'Use port-forward')"
        fi
    fi
}

show_logs() {
    service=$1
    if [ -z "$service" ]; then
        log "Showing logs for all pods..."
        kubectl logs -f -n "$NAMESPACE" -l app=backend &
        kubectl logs -f -n "$NAMESPACE" -l app=frontend &
        kubectl logs -f -n "$NAMESPACE" -l app=mysql
    else
        log "Showing logs for $service..."
        kubectl logs -f -n "$NAMESPACE" -l "app=$service"
    fi
}

cleanup() {
    log "Cleaning up Kubernetes resources..."
    
    read -p "Are you sure you want to delete namespace $NAMESPACE? (yes/no): " -r
    if [[ $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        kubectl delete namespace "$NAMESPACE" --ignore-not-found=true
        log "Namespace deleted"
    else
        log "Cleanup cancelled"
    fi
}

describe_resources() {
    log "Describing all resources in namespace: $NAMESPACE"
    
    log ""
    log "Pods Details:"
    kubectl describe pods -n "$NAMESPACE" | head -100
    
    log ""
    log "Deployments Details:"
    kubectl describe deployments -n "$NAMESPACE" | head -100
    
    log ""
    log "Services Details:"
    kubectl describe services -n "$NAMESPACE"
}

# Main script
main() {
    case "${1:-help}" in
        start)
            check_prerequisites
            start_minikube
            load_images
            create_namespace
            create_secrets
            deploy_manifests
            wait_for_deployment
            show_status
            show_access_info
            ;;
        status)
            show_status
            ;;
        logs)
            show_logs "$2"
            ;;
        describe)
            describe_resources
            ;;
        cleanup)
            cleanup
            ;;
        access)
            show_access_info
            ;;
        *)
            cat <<EOF
${BLUE}Research Journal Management - Kubernetes Deployment${NC}

Usage: $0 {start|status|logs|describe|cleanup|access}

Commands:
  start       - Start Minikube, load images, and deploy all services
  status      - Show deployment status
  logs        - Show service logs (optionally specify service: logs backend)
  describe    - Describe all resources
  cleanup     - Delete all resources
  access      - Show access information and URLs

Examples:
  $0 start
  $0 status
  $0 logs backend
  $0 describe
  $0 cleanup

Prerequisites:
  - Docker
  - kubectl
  - Minikube (optional, for local Kubernetes)

Environment:
  Namespace: $NAMESPACE
  Manifests Directory: $MANIFESTS_DIR
EOF
            ;;
    esac
}

# Create log file
touch "$LOG_FILE"

main "$@"
