#!/bin/bash
set -euo pipefail

# Enhanced deployment script with rollback capability
# Usage: ./scripts/deploy.sh [staging|production] [version]

ENVIRONMENT=${1:-staging}
VERSION=${2:-latest}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARN: $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
}

success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] SUCCESS: $1${NC}"
}

# Configuration
if [ "$ENVIRONMENT" = "production" ]; then
    COMPOSE_FILE="docker-compose.prod.yml"
    NAMESPACE="production"
    DOMAIN="zemen-flutter.com"
else
    COMPOSE_FILE="docker-compose.yml"
    NAMESPACE="staging"
    DOMAIN="staging.zemen-flutter.com"
fi

IMAGE_NAME="zemen-flutter:${VERSION}"

# Pre-deployment checks
pre_deployment_checks() {
    log "Running pre-deployment checks..."
    
    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        error "Docker is not running!"
        exit 1
    fi
    
    # Check if required files exist
    if [ ! -f "$PROJECT_ROOT/$COMPOSE_FILE" ]; then
        error "Compose file $COMPOSE_FILE not found!"
        exit 1
    fi
    
    # Check if image exists locally or can be pulled
    if ! docker image inspect "$IMAGE_NAME" > /dev/null 2>&1; then
        warn "Image $IMAGE_NAME not found locally, attempting to pull..."
        if ! docker pull "$IMAGE_NAME"; then
            error "Failed to pull image $IMAGE_NAME"
            exit 1
        fi
    fi
    
    success "Pre-deployment checks passed"
}

# Backup current deployment
backup_deployment() {
    log "Creating deployment backup..."
    
    BACKUP_DIR="$PROJECT_ROOT/backups/$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$BACKUP_DIR"
    
    # Backup compose file
    if [ -f "$PROJECT_ROOT/$COMPOSE_FILE" ]; then
        cp "$PROJECT_ROOT/$COMPOSE_FILE" "$BACKUP_DIR/"
    fi
    
    # Export current container state
    if docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" ps -q > /dev/null 2>&1; then
        docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" config > "$BACKUP_DIR/current-config.yml"
        docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" ps > "$BACKUP_DIR/current-containers.txt"
    fi
    
    echo "$BACKUP_DIR" > "$PROJECT_ROOT/.last-backup"
    success "Backup created at $BACKUP_DIR"
}

# Database migration
run_migrations() {
    if [ "$ENVIRONMENT" = "production" ]; then
        log "Running database migrations..."
        
        # Check if migration container exists
        if docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" ps | grep -q migration; then
            docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" run --rm migration
            success "Database migrations completed"
        else
            warn "No migration service found, skipping migrations"
        fi
    fi
}

# Deploy application
deploy_application() {
    log "Deploying $IMAGE_NAME to $ENVIRONMENT environment..."
    
    cd "$PROJECT_ROOT"
    
    # Set environment variables
    export IMAGE_TAG="$VERSION"
    export ENVIRONMENT="$ENVIRONMENT"
    
    # Pull latest images
    log "Pulling latest images..."
    docker-compose -f "$COMPOSE_FILE" pull
    
    # Deploy with zero-downtime strategy
    if [ "$ENVIRONMENT" = "production" ]; then
        # Blue-green deployment for production
        log "Performing blue-green deployment..."
        
        # Start green deployment
        docker-compose -f "$COMPOSE_FILE" up -d --scale zemen-app=2
        
        # Wait for health check
        log "Waiting for health check..."
        sleep 30
        
        # Test new deployment
        if curl -f "http://localhost:3000/health" > /dev/null 2>&1; then
            success "Health check passed, switching traffic..."
            # Scale down old deployment
            docker-compose -f "$COMPOSE_FILE" up -d --scale zemen-app=1
        else
            error "Health check failed, rolling back..."
            rollback_deployment
            exit 1
        fi
    else
        # Standard deployment for staging
        docker-compose -f "$COMPOSE_FILE" up -d
    fi
    
    success "Deployment completed successfully"
}

# Post-deployment verification
post_deployment_verification() {
    log "Running post-deployment verification..."
    
    # Wait for services to be ready
    sleep 10
    
    # Health check
    local max_attempts=30
    local attempt=1
    
    while [ $attempt -le $max_attempts ]; do
        if curl -f "http://localhost:3000/health" > /dev/null 2>&1; then
            success "Health check passed (attempt $attempt)"
            break
        else
            warn "Health check failed (attempt $attempt/$max_attempts)"
            if [ $attempt -eq $max_attempts ]; then
                error "Health check failed after $max_attempts attempts"
                return 1
            fi
            sleep 5
            ((attempt++))
        fi
    done
    
    # Additional verification checks
    log "Running additional verification checks..."
    
    # Check if all expected containers are running
    local expected_containers=("zemen-app")
    for container in "${expected_containers[@]}"; do
        if ! docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" ps | grep -q "$container.*Up"; then
            error "Container $container is not running properly"
            return 1
        fi
    done
    
    success "Post-deployment verification completed"
}

# Rollback deployment
rollback_deployment() {
    error "Rolling back deployment..."
    
    if [ -f "$PROJECT_ROOT/.last-backup" ]; then
        local backup_dir=$(cat "$PROJECT_ROOT/.last-backup")
        if [ -d "$backup_dir" ]; then
            log "Restoring from backup: $backup_dir"
            
            # Stop current deployment
            docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" down
            
            # Restore backup
            cp "$backup_dir/$COMPOSE_FILE" "$PROJECT_ROOT/"
            
            # Start previous deployment
            docker-compose -f "$PROJECT_ROOT/$COMPOSE_FILE" up -d
            
            success "Rollback completed"
        else
            error "Backup directory not found: $backup_dir"
            exit 1
        fi
    else
        error "No backup found for rollback"
        exit 1
    fi
}

# Cleanup old resources
cleanup() {
    log "Cleaning up old resources..."
    
    # Remove old Docker images (keep last 3 versions)
    docker images "zemen-flutter" --format "table {{.Tag}}" | tail -n +4 | xargs -r docker rmi
    
    # Remove old backups (keep last 10)
    if [ -d "$PROJECT_ROOT/backups" ]; then
        cd "$PROJECT_ROOT/backups"
        ls -t | tail -n +11 | xargs -r rm -rf
    fi
    
    # Clean up Docker system
    docker system prune -f --volumes
    
    success "Cleanup completed"
}

# Send notification
send_notification() {
    local status=$1
    local message="Deployment to $ENVIRONMENT: $status - Version: $VERSION"
    
    # Send Slack notification if webhook is configured
    if [ -n "${SLACK_WEBHOOK_URL:-}" ]; then
        curl -X POST -H 'Content-type: application/json' \
            --data "{\"text\":\"$message\"}" \
            "$SLACK_WEBHOOK_URL" > /dev/null 2>&1 || true
    fi
    
    # Send email notification if configured
    if [ -n "${EMAIL_NOTIFICATION:-}" ]; then
        echo "$message" | mail -s "Zemen Flutter Deployment" "$EMAIL_NOTIFICATION" || true
    fi
    
    log "Notification sent: $message"
}

# Main deployment flow
main() {
    log "Starting deployment to $ENVIRONMENT environment with version $VERSION"
    
    trap 'error "Deployment failed!"; send_notification "FAILED"; exit 1' ERR
    
    pre_deployment_checks
    backup_deployment
    run_migrations
    deploy_application
    
    if post_deployment_verification; then
        cleanup
        success "Deployment completed successfully!"
        send_notification "SUCCESS"
    else
        error "Post-deployment verification failed"
        rollback_deployment
        send_notification "ROLLBACK"
        exit 1
    fi
}

# Run main function
main "$@"
