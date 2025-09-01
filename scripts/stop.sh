#!/bin/bash
set -e

echo "🛑 Stopping Zemen Flutter App..."

# Stop all services
docker-compose down

echo "✅ Application stopped successfully!"