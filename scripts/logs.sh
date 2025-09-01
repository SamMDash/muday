#!/bin/bash

echo "📋 Viewing Zemen Flutter App logs..."

# Show logs for all services
docker-compose logs -f --tail=100