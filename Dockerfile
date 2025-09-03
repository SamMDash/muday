# Multi-stage build for Flutter web production
FROM ubuntu:22.04 AS build-env

# Build arguments
ARG BUILD_VERSION=latest
ARG BUILD_DATE
ARG FLUTTER_VERSION=3.24.3

# Labels for container metadata
LABEL maintainer="Zemen Flutter Team"
LABEL version="${BUILD_VERSION}"
LABEL build-date="${BUILD_DATE}"
LABEL description="Zemen Flutter E-commerce Web Application"

# Install dependencies
RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
    wget \
    openjdk-21-jdk \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Set Flutter version and environment
ENV FLUTTER_VERSION=${FLUTTER_VERSION}
ENV FLUTTER_HOME=/flutter
ENV PATH="${FLUTTER_HOME}/bin:${FLUTTER_HOME}/bin/cache/dart-sdk/bin:${PATH}"

# Download and install Flutter SDK
RUN git clone https://github.com/flutter/flutter.git -b stable --depth 1 $FLUTTER_HOME \
    && flutter config --enable-web \
    && flutter precache --web \
    && flutter doctor

# Create app directory
WORKDIR /app

# Copy pubspec files first for better caching
COPY pubspec.* ./

# Get dependencies
RUN flutter pub get

# Copy source code
COPY . .

# Build the web application with optimizations
RUN flutter build web \
    --release \
    --dart-define=FLUTTER_WEB_AUTO_DETECT=true \
    --tree-shake-icons

# Production stage - Nginx to serve the Flutter web app
FROM nginx:alpine AS production

# Install security tools and utilities
RUN apk add --no-cache \
    curl \
    dumb-init \
    && rm -rf /var/cache/apk/*

# Create nginx user for security
RUN addgroup -g 1001 -S nginx-app && \
    adduser -S -D -H -u 1001 -h /var/cache/nginx -s /sbin/nologin -G nginx-app -g nginx-app nginx-app

# Copy custom nginx configuration with security headers
COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/security-headers.conf /etc/nginx/conf.d/security-headers.conf

# Copy built web app from build stage
COPY --from=build-env /app/build/web /usr/share/nginx/html

# Set proper permissions
RUN chown -R nginx-app:nginx-app /usr/share/nginx/html \
    && chown -R nginx-app:nginx-app /var/cache/nginx \
    && chown -R nginx-app:nginx-app /var/log/nginx \
    && chown -R nginx-app:nginx-app /etc/nginx/conf.d \
    && chmod -R 755 /usr/share/nginx/html

# Switch to non-root user
USER nginx-app

# Expose port
EXPOSE 8080

# Health check with proper endpoint
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8080/health || exit 1

# Use dumb-init to handle signals properly
ENTRYPOINT ["/usr/bin/dumb-init", "--"]

# Start nginx
CMD ["nginx", "-g", "daemon off;"]