# Use official Ubuntu 22.04 image
FROM ubuntu:22.04

# Install dependencies for Flutter + Docker
RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    xz-utils \
    zip \
    libglu1-mesa \
    wget \
    lib32stdc++6 \
    lib32z1 \
    openjdk-11-jdk \
    ca-certificates \
    sudo \
    procps \
    apt-transport-https \
    software-properties-common \
    gnupg-agent \
    iptables \
    iproute2 \
    iputils-ping \
    && rm -rf /var/lib/apt/lists/*

# Install Docker CE (client + daemon)
RUN mkdir -p /etc/apt/keyrings && \
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg && \
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | \
      tee /etc/apt/sources.list.d/docker.list > /dev/null && \
    apt-get update && \
    apt-get install -y docker-ce docker-ce-cli containerd.io && \
    rm -rf /var/lib/apt/lists/*

# Add flutter user to avoid running as root (optional but recommended)
RUN useradd -m flutter && echo "flutter ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Create docker group and add flutter user to it
RUN groupadd docker || true && usermod -aG docker flutter

USER flutter
WORKDIR /home/flutter

# Set Flutter version and channel
ENV FLUTTER_VERSION=3.10.5
ENV FLUTTER_CHANNEL=stable
ENV FLUTTER_HOME=/home/flutter/flutter
ENV PATH="${FLUTTER_HOME}/bin:${FLUTTER_HOME}/bin/cache/dart-sdk/bin:${PATH}"

# Clone Flutter SDK
RUN git clone https://github.com/flutter/flutter.git -b $FLUTTER_CHANNEL --depth 1 $FLUTTER_HOME

# Run flutter doctor to pre-download Dart SDK and dependencies
RUN flutter doctor

# Set workspace folder in Codespaces to flutter user's home (optional)
WORKDIR /workspaces/${GITHUB_REPOSITORY}

# Start Docker daemon in background, wait a bit, then launch bash
CMD sudo dockerd --host=unix:///var/run/docker.sock --storage-driver=vfs & sleep 5 && bash
