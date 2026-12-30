# ShopEase AWS Deployment Evidence

## 1. AWS Region and Infrastructure

- AWS Region: ap-southeast-2 (Sydney)
- VPC: ShopEase-VPC
- VPC CIDR: 10.0.0.0/16
- Public subnet: 10.0.1.0/24
- Private subnet: 10.0.2.0/24
- Internet Gateway: ShopEase-IGW
- EC2 operating system: Ubuntu Server 24.04 LTS
- EC2 instance type: t3.small

## 2. Network Security

- Security Group: ShopEase-SG
- Application inbound port: TCP 8501
- Allowed source: 152.57.149.225/32
- SSH port 22: Not opened
- Private subnet: No internet route configured

## 3. IAM and Secret Management

- EC2 IAM role: ShopEase-EC2-SSM-Role
- SSM access: AmazonSSMManagedInstanceCore
- Parameter Store access: Restricted to the ShopEase Groq parameter
- Parameter type: SecureString
- Secret value is not included in this repository.

## 4. EC2 Bootstrap Automation

Bootstrap script: scripts/bootstrap.sh

The script:
- Validates Ubuntu 24.04.
- Verifies AWS CLI availability.
- Installs Docker packages if Docker is missing.
- Enables and starts Docker.
- Verifies Docker service status.

The script passed Bash syntax validation and was executed twice.
Both executions completed successfully with Docker already installed.

The Docker APT repository was configured separately before
the bootstrap script was executed.

## 5. Docker Deployment

- Image: shopease-assistant:phase3
- Container: shopease-prod
- Application port: 8501
- Container user: appuser
- Restart policy: unless-stopped
- CPU limit: 1 CPU
- Memory limit: 512 MiB
- Read-only root filesystem: Enabled
- Log driver: local
- Log rotation: 10 MB, maximum 3 files
- Docker healthcheck: Configured

## 6. Application Verification

- Application accessed through EC2 public IP.
- Streamlit application responded to a chatbot query.
- Local health endpoint returned HTTP 200.
- Docker container status showed healthy.

## 7. Docker Network Verification

- Docker container IP: 172.17.0.2
- Docker gateway: 172.17.0.1
- Host port 8501 mapped to container port 8501.

## 8. Security and Operational Notes

- EC2 administration uses Systems Manager Session Manager.
- No SSH inbound rule was configured.
- Groq API key was retrieved from Parameter Store.
- Temporary secret files were removed after deployment.
- The application source files app.py and llm_client.py were not modified.
- The private subnet remains reserved and does not have internet access.
