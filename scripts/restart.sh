#!/bin/bash
set -e

echo "🔄 Restarting Zemen Flutter App..."

# Stop services
docker-compose down

# Start services
docker-compose up -d

echo "✅ Application restarted successfully!"
echo "🌐 Web app: http://localhost:3000"