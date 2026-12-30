#!/usr/bin/env bash

set -Eeuo pipefail

LOG_PREFIX="[ShopEase Bootstrap]"

log() {
    echo "$LOG_PREFIX $1"
}

fail() {
    echo "$LOG_PREFIX ERROR: $1" >&2
    exit 1
}

log "Starting EC2 bootstrap..."

# 1. Verify operating system
if [[ ! -f /etc/os-release ]]; then
    fail "Cannot identify operating system."
fi

source /etc/os-release

if [[ "${ID:-}" != "ubuntu" || "${VERSION_ID:-}" != "24.04" ]]; then
    fail "This script requires Ubuntu 24.04."
fi

log "Operating system verified: $PRETTY_NAME"

# 2. Verify AWS CLI
if ! command -v aws >/dev/null 2>&1; then
    fail "AWS CLI is missing. Install AWS CLI v2 first."
fi

log "AWS CLI found: $(aws --version 2>&1)"

# 3. Install Docker only if missing
if ! command -v docker >/dev/null 2>&1; then
    log "Docker is missing. Installing Docker packages..."

    apt-get update
    apt-get install -y \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin
else
    log "Docker already installed: $(docker --version)"
fi

# 4. Enable and start Docker
systemctl enable docker
systemctl start docker

# 5. Verify Docker service
if ! systemctl is-active --quiet docker; then
    fail "Docker service is not active."
fi

log "Docker service is active."
log "Bootstrap completed successfully."
