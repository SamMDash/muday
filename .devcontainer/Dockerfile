# Base image with Flutter preinstalled
FROM cirrusci/flutter:stable

# Create a non-root user called flutter
RUN useradd -ms /bin/bash flutter

# Set working directory
WORKDIR /workspace

# Make sure the flutter user owns the workspace
RUN chown -R flutter:flutter /workspace

# Switch to flutter user
USER flutter
