# Zemen Flutter App

A centered logo for GitHub markdown: use an image and a short caption.

![Zemen Nova logo](assets/images/zemen_nova_logo.svg)

A modern Flutter web application with complete Docker development and production environment.

## 🚀 Quick Start

### Development Environment (VS Code Dev Container)

The easiest way to get started is using the VS Code Dev Container:

1. Open the project in VS Code
2. When prompted, click "Reopen in Container"
3. Wait for the container to build and start
4. Run `flutter pub get` to install dependencies
5. Start development with `flutter run -d web-server`

### Production Docker Deployment

#### Using Scripts (Recommended)

```bash
# Build the application
./scripts/build.sh

# Start all services
./scripts/run.sh

# View logs
./scripts/logs.sh

# Stop services
./scripts/stop.sh

# Restart services
./scripts/restart.sh
```

#### Manual Docker Commands

```bash
# Build and run with basic setup
docker-compose up -d

# Build and run with database and Redis
docker-compose --profile with-database --profile with-redis up -d

# Build and run with reverse proxy
docker-compose --profile with-proxy up -d

# Production deployment
docker-compose -f docker-compose.prod.yml up -d
```

## 🏗️ Architecture

### Development Environment
- **VS Code Dev Container**: Complete Flutter development environment
- **Ubuntu 22.04**: Base operating system
- **Flutter 3.35.2**: Latest stable Flutter SDK
- **Docker-in-Docker**: Ability to build and run containers from within the dev container

### Production Environment
- **Multi-stage Docker build**: Optimized production images
- **Nginx**: High-performance web server for serving Flutter web app
- **Traefik**: Reverse proxy and load balancer (optional)
- **PostgreSQL**: Database for persistent data (optional)
- **Redis**: Caching layer (optional)

## 📁 Project Structure

```
├── .devcontainer/          # VS Code dev container configuration
├── docker/                 # Docker configuration files
├── scripts/                # Build and deployment scripts
├── lib/                    # Flutter source code
├── web/                    # Web-specific Flutter files
├── Dockerfile              # Production Docker image
├── docker-compose.yml      # Multi-service orchestration
├── docker-compose.prod.yml # Production deployment
└── .dockerignore          # Docker ignore patterns
```

## 🌐 Access Points

After starting the services:

- **Web Application**: http://localhost:3000
- **Traefik Dashboard**: http://localhost:8080 (if using proxy profile)
- **Database**: localhost:5432 (if using database profile)
- **Redis**: localhost:6379 (if using redis profile)

## ⚙️ Configuration

### Environment Variables

Copy `.env.example` to `.env` and update with your configuration:

```env
NODE_ENV=production
API_URL=http://localhost:3000
DATABASE_URL=postgresql://zemen_user:zemen_password@database:5432/zemen
REDIS_URL=redis://redis:6379
FLUTTER_WEB_AUTO_DETECT=true
```

### Docker Profiles

Use different profiles for different setups:

- **Default**: Just the Flutter web app
- **with-database**: Include PostgreSQL database
- **with-redis**: Include Redis caching
- **with-proxy**: Include Traefik reverse proxy

## 🛠️ Development

### Local Development

```bash
# Install dependencies
flutter pub get

# Run in development mode
flutter run -d web-server

# Build for production
flutter build web --release
```

### Docker Development

```bash
# Build development image
docker build -f .devcontainer/Dockerfile -t zemen-dev .

# Run development container
docker run -it -v $(pwd):/workspace zemen-dev
```

## 📋 Available Services

| Service | Description | Port | Profile |
|---------|-------------|------|---------|
| zemen-app | Flutter web application | 3000 | default |
| reverse-proxy | Traefik reverse proxy | 80, 8080 | with-proxy |
| database | PostgreSQL database | 5432 | with-database |
| redis | Redis cache | 6379 | with-redis |

## 🔧 Troubleshooting

### Container Issues

```bash
# View logs
docker-compose logs -f

# Rebuild containers
docker-compose down && docker-compose up --build

# Clean up everything
docker system prune -a
```

### Flutter Issues

```bash
# Clean Flutter cache
flutter clean && flutter pub get

# Update Flutter
flutter upgrade
```

## 📖 Resources

- [Flutter Documentation](https://docs.flutter.dev/)
- [Docker Documentation](https://docs.docker.com/)
- [VS Code Dev Containers](https://code.visualstudio.com/docs/remote/containers)
