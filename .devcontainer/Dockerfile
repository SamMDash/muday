# FROM mcr.microsoft.com/devcontainers/universal:2

# ENV DEBIAN_FRONTEND=noninteractive

# RUN apt-get update \
#   && apt-get install -y --no-install-recommends \
#     git \
#     curl \
#     unzip \
#     xz-utils \
#     zip \
#     build-essential \
#     libglu1-mesa \
#     libgtk-3-0 \
#     libnotify4 \
#     libnss3 \
#     libxss1 \
#     libasound2 \
#     libatk1.0-0 \
#     libcups2 \
#     ca-certificates \
#     openjdk-11-jdk \
#   && apt-get clean \
#   && rm -rf /var/lib/apt/lists/*

# # Create Android SDK directory (features may populate it)
# RUN mkdir -p /opt/android/sdk && chown -R vscode:vscode /opt/android

# ENV ANDROID_HOME=/opt/android/sdk
# ENV ANDROID_SDK_ROOT=/opt/android/sdk
# ENV JAVA_HOME=/usr/lib/jvm/java-11-openjdk-amd64

# USER vscode
