#!/bin/bash
set -euo pipefail

# Monitoring and health check script
# Usage: ./scripts/monitor.sh [start|stop|status|logs]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ACTION=${1:-status}

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
}

success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] SUCCESS: $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARN: $1${NC}"
}

# Check application health
check_health() {
    local endpoint=${1:-"http://localhost:3000/health"}
    local max_attempts=${2:-5}
    local attempt=1
    
    log "Checking health at $endpoint"
    
    while [ $attempt -le $max_attempts ]; do
        if curl -s -f "$endpoint" > /dev/null 2>&1; then
            success "Health check passed (attempt $attempt)"
            return 0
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
}

# Check container status
check_containers() {
    log "Checking container status..."
    
    cd "$PROJECT_ROOT"
    local compose_file="docker-compose.yml"
    
    if [ -f "docker-compose.prod.yml" ] && docker-compose -f docker-compose.prod.yml ps > /dev/null 2>&1; then
        compose_file="docker-compose.prod.yml"
    fi
    
    # Get container status
    local containers=$(docker-compose -f "$compose_file" ps --services)
    local all_healthy=true
    
    for service in $containers; do
        local status=$(docker-compose -f "$compose_file" ps -q "$service" | xargs docker inspect --format='{{.State.Status}}' 2>/dev/null || echo "not found")
        
        case $status in
            "running")
                success "Container $service: running"
                ;;
            "not found")
                error "Container $service: not found"
                all_healthy=false
                ;;
            *)
                error "Container $service: $status"
                all_healthy=false
                ;;
        esac
    done
    
    if $all_healthy; then
        return 0
    else
        return 1
    fi
}

# Check system resources
check_resources() {
    log "Checking system resources..."
    
    # Check disk space
    local disk_usage=$(df / | awk 'NR==2 {print $5}' | sed 's/%//')
    if [ "$disk_usage" -gt 80 ]; then
        warn "High disk usage: ${disk_usage}%"
    else
        log "Disk usage: ${disk_usage}%"
    fi
    
    # Check memory usage
    local mem_usage=$(free | awk 'NR==2{printf "%.0f", $3*100/$2}')
    if [ "$mem_usage" -gt 90 ]; then
        warn "High memory usage: ${mem_usage}%"
    else
        log "Memory usage: ${mem_usage}%"
    fi
    
    # Check load average
    local load_avg=$(uptime | awk -F'load average:' '{print $2}' | cut -d',' -f1 | xargs)
    log "Load average: $load_avg"
    
    # Check Docker daemon
    if docker info > /dev/null 2>&1; then
        log "Docker daemon: running"
    else
        error "Docker daemon: not running"
        return 1
    fi
}

# Monitor logs
monitor_logs() {
    local service=${2:-"zemen-app"}
    local lines=${3:-100}
    
    log "Monitoring logs for service: $service (last $lines lines)"
    
    cd "$PROJECT_ROOT"
    local compose_file="docker-compose.yml"
    
    if [ -f "docker-compose.prod.yml" ] && docker-compose -f docker-compose.prod.yml ps > /dev/null 2>&1; then
        compose_file="docker-compose.prod.yml"
    fi
    
    docker-compose -f "$compose_file" logs --tail="$lines" -f "$service"
}

# Performance monitoring
check_performance() {
    log "Running performance checks..."
    
    # Test response time
    local start_time=$(date +%s%3N)
    if curl -s "http://localhost:3000/" > /dev/null 2>&1; then
        local end_time=$(date +%s%3N)
        local response_time=$((end_time - start_time))
        
        if [ "$response_time" -lt 1000 ]; then
            success "Response time: ${response_time}ms"
        elif [ "$response_time" -lt 3000 ]; then
            warn "Response time: ${response_time}ms (slow)"
        else
            error "Response time: ${response_time}ms (very slow)"
        fi
    else
        error "Failed to connect to application"
        return 1
    fi
    
    # Check SSL certificate (if HTTPS)
    if curl -s "https://localhost/" > /dev/null 2>&1; then
        local ssl_expiry=$(echo | openssl s_client -connect localhost:443 2>/dev/null | openssl x509 -noout -dates | grep notAfter | cut -d= -f2)
        log "SSL certificate expires: $ssl_expiry"
    fi
}

# Generate monitoring report
generate_report() {
    log "Generating monitoring report..."
    
    local report_file="$PROJECT_ROOT/monitoring-report-$(date +%Y%m%d_%H%M%S).txt"
    
    {
        echo "=== Zemen Flutter Monitoring Report ==="
        echo "Generated: $(date)"
        echo ""
        
        echo "=== Container Status ==="
        if check_containers; then
            echo "All containers: HEALTHY"
        else
            echo "Some containers: UNHEALTHY"
        fi
        echo ""
        
        echo "=== Health Check ==="
        if check_health; then
            echo "Application: HEALTHY"
        else
            echo "Application: UNHEALTHY"
        fi
        echo ""
        
        echo "=== System Resources ==="
        echo "Disk usage: $(df / | awk 'NR==2 {print $5}')"
        echo "Memory usage: $(free | awk 'NR==2{printf "%.0f%%", $3*100/$2}')"
        echo "Load average: $(uptime | awk -F'load average:' '{print $2}' | cut -d',' -f1 | xargs)"
        echo ""
        
        echo "=== Recent Errors ==="
        cd "$PROJECT_ROOT"
        docker-compose logs --tail=50 2>&1 | grep -i error || echo "No recent errors found"
        
    } > "$report_file"
    
    success "Monitoring report generated: $report_file"
}

# Start monitoring daemon
start_monitoring() {
    log "Starting monitoring daemon..."
    
    local pid_file="$PROJECT_ROOT/.monitor.pid"
    
    if [ -f "$pid_file" ] && kill -0 "$(cat "$pid_file")" 2>/dev/null; then
        warn "Monitoring daemon is already running (PID: $(cat "$pid_file"))"
        return 0
    fi
    
    # Start monitoring in background
    {
        while true; do
            if ! check_health "http://localhost:3000/health" 1; then
                error "Health check failed, sending alert..."
                # Send alert notification
                if [ -n "${SLACK_WEBHOOK_URL:-}" ]; then
                    curl -X POST -H 'Content-type: application/json' \
                        --data '{"text":"🚨 Zemen Flutter application health check failed!"}' \
                        "$SLACK_WEBHOOK_URL" > /dev/null 2>&1 || true
                fi
            fi
            
            # Check every 30 seconds
            sleep 30
        done
    } &
    
    echo $! > "$pid_file"
    success "Monitoring daemon started (PID: $!)"
}

# Stop monitoring daemon
stop_monitoring() {
    local pid_file="$PROJECT_ROOT/.monitor.pid"
    
    if [ -f "$pid_file" ]; then
        local pid=$(cat "$pid_file")
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid"
            rm "$pid_file"
            success "Monitoring daemon stopped"
        else
            warn "Monitoring daemon was not running"
            rm -f "$pid_file"
        fi
    else
        warn "No monitoring daemon PID file found"
    fi
}

# Main function
main() {
    case $ACTION in
        "start")
            start_monitoring
            ;;
        "stop")
            stop_monitoring
            ;;
        "status")
            log "=== Zemen Flutter Application Status ==="
            check_containers
            echo ""
            check_health
            echo ""
            check_resources
            echo ""
            check_performance
            ;;
        "logs")
            monitor_logs "$@"
            ;;
        "report")
            generate_report
            ;;
        *)
            echo "Usage: $0 [start|stop|status|logs|report]"
            echo ""
            echo "Commands:"
            echo "  start   - Start monitoring daemon"
            echo "  stop    - Stop monitoring daemon"
            echo "  status  - Check application status"
            echo "  logs    - Monitor application logs"
            echo "  report  - Generate monitoring report"
            exit 1
            ;;
    esac
}

main "$@"
