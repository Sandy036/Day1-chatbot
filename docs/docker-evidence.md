# ShopEase Assistant – Docker Evidence

## 1. Docker Environment

- Development environment: Ubuntu on WSL2
- Container platform: Docker Desktop
- Docker Engine version: 29.10.1
- Base image: `python:3.13-slim`
- Application framework: Streamlit
- Application port: 8501

## 2. Docker Image Build

- Image name: `shopease-assistant`
- Initial image tag: `v1`
- Non-root image tag: `v2`
- Health-check image tag: `v3`
- Dockerfile created to containerize the existing ShopEase application.
- `.dockerignore` added to exclude environment files, Python virtual environments, Git metadata, and IDE configuration.
- Dependencies installed using `requirements.txt`.
- Application files copied into the image without modifying `app.py` or `llm_client.py`.

### Build observations

- Initial build time: approximately 104 seconds.
- Subsequent v3 builds: approximately 1.9 seconds and 0.7 seconds.
- Docker layer caching reused previously built layers during subsequent builds.
- Initial image inspection showed approximately 849 MB disk usage and 194 MB content size.

## 3. Container Security Hardening

### 3.1 Non-root execution

- Created a dedicated Linux user named `appuser` inside the Docker image.
- Changed ownership of `/app` to `appuser`.
- Configured Dockerfile with `USER appuser`.
- Verified container identity using `docker exec`.
- Verified UID: 1000.
- Verified GID: 1000.

### 3.2 Docker Health Check

Configured the following health-check settings in the Dockerfile:

- Interval: 30 seconds
- Timeout: 5 seconds
- Start period: 10 seconds
- Retries: 3

Health-check endpoint:

`http://localhost:8501/_stcore/health`

Verified that the endpoint returned HTTP 200 OK and Docker reported the container as healthy.

### 3.3 Restart Policy

Configured:

`unless-stopped`

Verified using Docker inspect.

### 3.4 CPU and Memory Limits

Configured the production container with:

- CPU limit: 1 CPU
- Memory limit: 512 MiB
- Memory + swap limit: 512 MiB

Verified the configured values using Docker inspect.

### 3.5 Log Rotation

Configured:

- Logging driver: `local`
- Maximum log file size: 10 MB
- Maximum retained log files: 3

Verified the configuration using Docker inspect.

### 3.6 Read-only Root Filesystem

- Enabled `--read-only` for the test and production containers.
- Mounted `/tmp` as a writable temporary filesystem.
- Mounted `/home/appuser/.streamlit` as a writable temporary filesystem.
- Verified that `/app` could not be modified.
- Verified that `/tmp` remained writable.
- Confirmed that the container continued running as non-root.

### 3.7 Application Validation

- Started the read-only test container.
- Verified Docker health status.
- Opened the application in a browser at `http://localhost:8504`.
- Tested an actual chatbot interaction successfully.
- Confirmed that the application and LLM integration worked with the read-only filesystem.

## 4. Final Production Container

Final container name:

`shopease-prod`

Image:

`shopease-assistant:v3`

Container port: `8501`

Host port: `8503`

### Production Configuration

The final container was launched with the following settings:

- Non-root execution using `appuser`.
- Read-only root filesystem.
- Writable temporary filesystem at `/tmp`.
- Writable Streamlit configuration directory.
- Automatic restart policy: `unless-stopped`.
- CPU limit: 1 CPU.
- Memory limit: 512 MiB.
- Memory + swap limit: 512 MiB.
- Local logging driver.
- Log rotation: 10 MB maximum file size and 3 files.

### Final Verification

Verified using Docker commands:

- `docker ps` – container running and healthy.
- `docker inspect` – verified runtime user and security configuration.
- `docker exec` – verified non-root execution.
- Docker health check – application reported healthy.
- Browser test – read-only test container successfully served the ShopEase chatbot.

### Conclusion

The ShopEase application was successfully containerized and hardened with non-root execution, resource limits, automatic health monitoring, restart policy, log rotation and a read-only root filesystem.

The original application source files `app.py` and `llm_client.py` were not modified.