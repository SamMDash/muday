#!/bin/bash
set -e

echo "🚀 Building Zemen Flutter App..."

# Build the Docker image
echo "📦 Building Docker image..."
docker build -t zemen-flutter:latest .

echo "✅ Build completed successfully!"
echo "📱 You can now run the app with: ./scripts/run.sh"