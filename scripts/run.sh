#!/bin/bash
set -e

echo "🚀 Starting Zemen Flutter App..."

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo "❌ Docker is not running. Please start Docker first."
    exit 1
fi

# Create .env file if it doesn't exist
if [ ! -f .env ]; then
    echo "📝 Creating .env file from template..."
    cp .env.example .env
    echo "⚠️  Please update .env file with your actual configuration"
fi

# Start the application
echo "🐳 Starting services with Docker Compose..."
docker-compose up -d

echo "✅ Application started successfully!"
echo "🌐 Web app: http://localhost:3000"
echo "📊 Traefik dashboard (if enabled): http://localhost:8080"
echo ""
echo "📜 Available commands:"
echo "  ./scripts/stop.sh     - Stop the application"
echo "  ./scripts/logs.sh     - View application logs"
echo "  ./scripts/restart.sh  - Restart the application"