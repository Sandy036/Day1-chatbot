
#!/usr/bin/env bash
set -Eeuo pipefail

# ShopEase production deployment
# Usage: sudo bash deploy.sh <commit-sha>

IMAGE_NAME="ghcr.io/sandy036/day1-chatbot"
NEW_TAG="${1:?Commit SHA is required}"
NEW_IMAGE="${IMAGE_NAME}:${NEW_TAG}"
CONTAINER_NAME="shopease-prod"
PARAMETER_NAME="/shopease/prod/GROQ_API_KEY"
AWS_REGION="ap-southeast-2"

log() {
    echo "[$(date -Is)] $*"
}

fail() {
    log "ERROR: $*"
    exit 1
}

[[ "$NEW_TAG" =~ ^[a-f0-9]{40}$ ]] || fail "Invalid commit SHA"

command -v docker >/dev/null || fail "Docker is unavailable"
command -v aws >/dev/null || fail "AWS CLI is unavailable"

docker inspect "$CONTAINER_NAME" >/dev/null 2>&1 \
    || fail "Existing production container was not found"

PREVIOUS_IMAGE="$(docker inspect \
    --format '{{.Config.Image}}' "$CONTAINER_NAME")"

log "Previous image: $PREVIOUS_IMAGE"
log "New image: $NEW_IMAGE"

# Retrieve the application secret without printing it.
umask 077
ENV_FILE="$(mktemp)"
cleanup() {
    rm -f "$ENV_FILE"
}
trap cleanup EXIT

GROQ_API_KEY="$(aws ssm get-parameter \
    --region "$AWS_REGION" \
    --name "$PARAMETER_NAME" \
    --with-decryption \
    --query 'Parameter.Value' \
    --output text)"

[[ -n "$GROQ_API_KEY" && "$GROQ_API_KEY" != "None" ]] \
    || fail "Groq API key retrieval failed"

printf 'GROQ_API_KEY=%s\nGROQ_MODEL=openai/gpt-oss-20b\n' \
    "$GROQ_API_KEY" > "$ENV_FILE"

unset GROQ_API_KEY

# Pull the new immutable image before stopping production.
log "Pulling new image"
docker pull "$NEW_IMAGE" || fail "New image pull failed"

# Verify that the new image contains the expected application.
docker image inspect "$NEW_IMAGE" >/dev/null \
    || fail "New image verification failed"

# Stop and remove the previous container.
log "Stopping existing production container"
docker stop "$CONTAINER_NAME"
docker rm "$CONTAINER_NAME"

start_container() {
    local image="$1"

    docker run -d \
        --name "$CONTAINER_NAME" \
        --restart unless-stopped \
        --cpus="1" \
        --memory="512m" \
        --memory-swap="512m" \
        --read-only \
        --tmpfs /tmp:rw,noexec,nosuid,size=64m \
        --tmpfs /home/appuser/.streamlit:rw,noexec,nosuid,size=64m,uid=1000,gid=1000 \
        --log-driver local \
        --log-opt max-size=10m \
        --log-opt max-file=3 \
        --env-file "$ENV_FILE" \
        -p 8501:8501 \
        "$image"
}

check_health() {
    local attempt

    for attempt in $(seq 1 18); do
        local status health

        status="$(docker inspect \
            --format '{{.State.Status}}' "$CONTAINER_NAME" 2>/dev/null || true)"

        health="$(docker inspect \
            --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' \
            "$CONTAINER_NAME" 2>/dev/null || true)"

        if [[ "$status" == "running" && "$health" == "healthy" ]]; then
            if curl --fail --silent --show-error \
                --max-time 3 http://127.0.0.1:8501/_stcore/health \
                >/dev/null 2>&1; then
                return 0
            fi
        fi

        sleep 5
    done

    return 1
}

rollback() {
    log "New deployment failed. Starting rollback."

    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true

    if start_container "$PREVIOUS_IMAGE" && check_health; then
        log "Rollback successful. Previous image restored: $PREVIOUS_IMAGE"
    else
        log "CRITICAL: Rollback failed. Manual intervention required."
    fi

    exit 1
}

# Start new release.
if ! start_container "$NEW_IMAGE"; then
    rollback
fi

# Verify Docker health.
if ! check_health; then
    rollback
fi

# Verify the exact image running in production.
RUNNING_IMAGE="$(docker inspect \
    --format '{{.Config.Image}}' "$CONTAINER_NAME")"

if [[ "$RUNNING_IMAGE" != "$NEW_IMAGE" ]]; then
    rollback
fi

log "Deployment successful"
log "Running image: $RUNNING_IMAGE"
log "Commit SHA: $NEW_TAG"
