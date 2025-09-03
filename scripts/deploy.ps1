# PowerShell deployment script for Windows
# Usage: .\scripts\deploy.ps1 [staging|production] [version]

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("staging", "production")]
    [string]$Environment = "staging",
    
    [Parameter(Mandatory=$false)]
    [string]$Version = "latest"
)

# Script configuration
$ErrorActionPreference = "Stop"
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
$ProjectRoot = Split-Path -Parent $ScriptDir

# Logging functions
function Write-Log {
    param([string]$Message, [string]$Level = "INFO")
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $color = switch ($Level) {
        "INFO" { "Blue" }
        "WARN" { "Yellow" }
        "ERROR" { "Red" }
        "SUCCESS" { "Green" }
        default { "White" }
    }
    Write-Host "[$timestamp] $Level`: $Message" -ForegroundColor $color
}

# Configuration based on environment
if ($Environment -eq "production") {
    $ComposeFile = "docker-compose.prod.yml"
    $Namespace = "production"
    $Domain = "zemen-flutter.com"
} else {
    $ComposeFile = "docker-compose.yml"
    $Namespace = "staging"
    $Domain = "staging.zemen-flutter.com"
}

$ImageName = "zemen-flutter:$Version"

# Pre-deployment checks
function Test-PreDeployment {
    Write-Log "Running pre-deployment checks..." "INFO"
    
    # Check if Docker is running
    try {
        docker info | Out-Null
    } catch {
        Write-Log "Docker is not running!" "ERROR"
        exit 1
    }
    
    # Check if required files exist
    $composePath = Join-Path $ProjectRoot $ComposeFile
    if (-not (Test-Path $composePath)) {
        Write-Log "Compose file $ComposeFile not found!" "ERROR"
        exit 1
    }
    
    # Check if image exists locally or can be pulled
    try {
        docker image inspect $ImageName | Out-Null
    } catch {
        Write-Log "Image $ImageName not found locally, attempting to pull..." "WARN"
        try {
            docker pull $ImageName
        } catch {
            Write-Log "Failed to pull image $ImageName" "ERROR"
            exit 1
        }
    }
    
    Write-Log "Pre-deployment checks passed" "SUCCESS"
}

# Backup current deployment
function Backup-Deployment {
    Write-Log "Creating deployment backup..." "INFO"
    
    $backupTimestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $backupDir = Join-Path $ProjectRoot "backups\$backupTimestamp"
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    
    # Backup compose file
    $composePath = Join-Path $ProjectRoot $ComposeFile
    if (Test-Path $composePath) {
        Copy-Item $composePath $backupDir
    }
    
    # Export current container state
    try {
        $composePath = Join-Path $ProjectRoot $ComposeFile
        docker-compose -f $composePath config | Out-File -FilePath (Join-Path $backupDir "current-config.yml") -Encoding UTF8
        docker-compose -f $composePath ps | Out-File -FilePath (Join-Path $backupDir "current-containers.txt") -Encoding UTF8
    } catch {
        Write-Log "Could not backup current state: $($_.Exception.Message)" "WARN"
    }
    
    $backupDir | Out-File -FilePath (Join-Path $ProjectRoot ".last-backup") -Encoding UTF8
    Write-Log "Backup created at $backupDir" "SUCCESS"
}

# Deploy application
function Deploy-Application {
    Write-Log "Deploying $ImageName to $Environment environment..." "INFO"
    
    Set-Location $ProjectRoot
    
    # Set environment variables
    $env:IMAGE_TAG = $Version
    $env:ENVIRONMENT = $Environment
    
    # Pull latest images
    Write-Log "Pulling latest images..." "INFO"
    docker-compose -f $ComposeFile pull
    
    if ($Environment -eq "production") {
        # Blue-green deployment for production
        Write-Log "Performing blue-green deployment..." "INFO"
        
        # Start new deployment
        docker-compose -f $ComposeFile up -d --scale zemen-app=2
        
        # Wait for health check
        Write-Log "Waiting for health check..." "INFO"
        Start-Sleep -Seconds 30
        
        # Test new deployment
        try {
            $response = Invoke-WebRequest -Uri "http://localhost:3000/health" -Method Get -TimeoutSec 10
            if ($response.StatusCode -eq 200) {
                Write-Log "Health check passed, switching traffic..." "SUCCESS"
                docker-compose -f $ComposeFile up -d --scale zemen-app=1
            } else {
                throw "Health check failed with status: $($response.StatusCode)"
            }
        } catch {
            Write-Log "Health check failed, rolling back..." "ERROR"
            Restore-Deployment
            exit 1
        }
    } else {
        # Standard deployment for staging
        docker-compose -f $ComposeFile up -d
    }
    
    Write-Log "Deployment completed successfully" "SUCCESS"
}

# Post-deployment verification
function Test-PostDeployment {
    Write-Log "Running post-deployment verification..." "INFO"
    
    # Wait for services to be ready
    Start-Sleep -Seconds 10
    
    # Run health check
    if (-not (Test-HealthCheck)) {
        return $false
    }
    
    # Check container status
    if (-not (Test-ContainerStatus)) {
        return $false
    }
    
    Write-Log "Post-deployment verification completed" "SUCCESS"
    return $true
}

# Health check with retry logic
function Test-HealthCheck {
    Write-Log "Running health check with retry..." "INFO"
    
    $maxAttempts = 30
    $attempt = 1
    
    while ($attempt -le $maxAttempts) {
        if (Invoke-SingleHealthCheck $attempt $maxAttempts) {
            Write-Log "Health check passed (attempt $attempt)" "SUCCESS"
            return $true
        }
        
        if ($attempt -eq $maxAttempts) {
            Write-Log "Health check failed after $maxAttempts attempts" "ERROR"
            return $false
        }
        
        Start-Sleep -Seconds 5
        $attempt++
    }
    
    return $false
}

# Single health check attempt
function Invoke-SingleHealthCheck {
    param([int]$Attempt, [int]$MaxAttempts)
    
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:3000/health" -Method Get -TimeoutSec 5
        return ($response.StatusCode -eq 200)
    } catch {
        Write-Log "Health check failed (attempt $Attempt/$MaxAttempts)" "WARN"
        return $false
    }
}

# Check container status
function Test-ContainerStatus {
    Write-Log "Checking container status..." "INFO"
    
    $composePath = Join-Path $ProjectRoot $ComposeFile
    $containers = docker-compose -f $composePath ps --services
    
    foreach ($container in $containers) {
        if (-not (Test-SingleContainer $composePath $container)) {
            return $false
        }
    }
    
    return $true
}

# Check single container status
function Test-SingleContainer {
    param([string]$ComposePath, [string]$Container)
    
    $status = docker-compose -f $ComposePath ps $Container
    if ($status -match "Up") {
        Write-Log "Container ${Container}: running" "SUCCESS"
        return $true
    } else {
        Write-Log "Container ${Container}: not running properly" "ERROR"
        return $false
    }
}

# Rollback deployment
function Restore-Deployment {
    Write-Log "Rolling back deployment..." "ERROR"
    
    $lastBackupPath = Join-Path $ProjectRoot ".last-backup"
    if (Test-Path $lastBackupPath) {
        $backupDir = Get-Content $lastBackupPath -Raw | Out-String | ForEach-Object { $_.Trim() }
        if (Test-Path $backupDir) {
            Write-Log "Restoring from backup: $backupDir" "INFO"
            
            # Stop current deployment
            docker-compose -f (Join-Path $ProjectRoot $ComposeFile) down
            
            # Restore backup
            Copy-Item (Join-Path $backupDir $ComposeFile) $ProjectRoot -Force
            
            # Start previous deployment
            docker-compose -f (Join-Path $ProjectRoot $ComposeFile) up -d
            
            Write-Log "Rollback completed" "SUCCESS"
        } else {
            Write-Log "Backup directory not found: $backupDir" "ERROR"
            exit 1
        }
    } else {
        Write-Log "No backup found for rollback" "ERROR"
        exit 1
    }
}

# Cleanup old resources
function Invoke-Cleanup {
    Write-Log "Cleaning up old resources..." "INFO"
    
    # Remove old Docker images (keep last 3 versions)
    try {
        $images = docker images "zemen-flutter" --format "{{.Tag}}" | Select-Object -Skip 3
        if ($images) {
            $images | ForEach-Object { docker rmi "zemen-flutter:$_" }
        }
    } catch {
        Write-Log "Could not clean up old images: $($_.Exception.Message)" "WARN"
    }
    
    # Remove old backups (keep last 10)
    $backupsPath = Join-Path $ProjectRoot "backups"
    if (Test-Path $backupsPath) {
        Get-ChildItem $backupsPath | Sort-Object CreationTime -Descending | Select-Object -Skip 10 | Remove-Item -Recurse -Force
    }
    
    # Clean up Docker system
    docker system prune -f --volumes
    
    Write-Log "Cleanup completed" "SUCCESS"
}

# Send notification
function Send-Notification {
    param([string]$Status)
    
    $message = "Deployment to $Environment`: $Status - Version: $Version"
    
    # Send Slack notification if webhook is configured
    $slackWebhook = $env:SLACK_WEBHOOK_URL
    if ($slackWebhook) {
        try {
            $payload = @{ text = $message } | ConvertTo-Json
            Invoke-RestMethod -Uri $slackWebhook -Method Post -Body $payload -ContentType "application/json"
        } catch {
            Write-Log "Failed to send Slack notification: $($_.Exception.Message)" "WARN"
        }
    }
    
    Write-Log "Notification sent: $message" "INFO"
}

# Main deployment flow
function Start-Deployment {
    Write-Log "Starting deployment to $Environment environment with version $Version" "INFO"
    
    try {
        Test-PreDeployment
        Backup-Deployment
        Deploy-Application
        
        if (Test-PostDeployment) {
            Invoke-Cleanup
            Write-Log "Deployment completed successfully!" "SUCCESS"
            Send-Notification "SUCCESS"
        } else {
            Write-Log "Post-deployment verification failed" "ERROR"
            Restore-Deployment
            Send-Notification "ROLLBACK"
            exit 1
        }
    } catch {
        Write-Log "Deployment failed: $($_.Exception.Message)" "ERROR"
        Send-Notification "FAILED"
        exit 1
    }
}

# Run main function
Start-Deployment
