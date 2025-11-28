#!/bin/bash
# Research Journal Management - Docker Compose Deployment Script

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
PROJECT_NAME="research-journal-management"
DOCKER_COMPOSE_FILE="docker-compose.yml"
LOG_FILE="deployment.log"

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

check_docker() {
    log "Checking Docker installation..."
    if ! command -v docker &> /dev/null; then
        error "Docker is not installed. Please install Docker first."
    fi
    log "Docker found: $(docker --version)"
}

check_docker_compose() {
    log "Checking Docker Compose installation..."
    if ! command -v docker-compose &> /dev/null; then
        error "Docker Compose is not installed. Please install Docker Compose first."
    fi
    log "Docker Compose found: $(docker-compose --version)"
}

start_services() {
    log "Building Docker images..."
    docker-compose -f "$DOCKER_COMPOSE_FILE" build
    
    log "Starting services..."
    docker-compose -f "$DOCKER_COMPOSE_FILE" up -d
    
    log "Waiting for services to be healthy..."
    sleep 10
    
    log "Checking service status..."
    docker-compose -f "$DOCKER_COMPOSE_FILE" ps
}

stop_services() {
    log "Stopping services..."
    docker-compose -f "$DOCKER_COMPOSE_FILE" down
    log "Services stopped successfully"
}

cleanup() {
    log "Cleaning up volumes..."
    docker-compose -f "$DOCKER_COMPOSE_FILE" down -v
    log "Cleanup complete"
}

show_status() {
    log "Service Status:"
    docker-compose -f "$DOCKER_COMPOSE_FILE" ps
    
    log ""
    log "Service URLs:"
    log "Frontend: http://localhost:3000"
    log "Backend API: http://localhost:9999"
    log "MySQL: localhost:3307"
}

show_logs() {
    service=$1
    if [ -z "$service" ]; then
        log "Showing all logs..."
        docker-compose -f "$DOCKER_COMPOSE_FILE" logs -f
    else
        log "Showing logs for $service..."
        docker-compose -f "$DOCKER_COMPOSE_FILE" logs -f "$service"
    fi
}

# Main script
main() {
    case "${1:-help}" in
        start)
            check_docker
            check_docker_compose
            start_services
            show_status
            ;;
        stop)
            stop_services
            ;;
        restart)
            stop_services
            start_services
            show_status
            ;;
        status)
            show_status
            ;;
        logs)
            show_logs "$2"
            ;;
        cleanup)
            cleanup
            ;;
        *)
            cat <<EOF
Usage: $0 {start|stop|restart|status|logs|cleanup}

Commands:
  start       - Build and start all services
  stop        - Stop all services
  restart     - Restart all services
  status      - Show service status
  logs        - Show service logs (optionally specify service: logs backend)
  cleanup     - Stop services and remove volumes

Examples:
  $0 start
  $0 logs backend
  $0 cleanup
EOF
            ;;
    esac
}

# Create log file
touch "$LOG_FILE"

main "$@"
