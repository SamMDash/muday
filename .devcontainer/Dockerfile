# Use official Ubuntu 22.04 image
FROM ubuntu:22.04

# Install dependencies for Flutter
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
    && rm -rf /var/lib/apt/lists/*

# Add flutter user to avoid running as root (optional but recommended)
RUN useradd -m flutter && echo "flutter ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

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

CMD [ "bash" ]
