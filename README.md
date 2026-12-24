# Wisecow – Docker, Kubernetes & CI/CD

**AccuKnox DevOps Trainee Practical Assessment**

## Project Overview

Containerized the Wisecow Bash application using Docker and deployed it on a Kubernetes cluster. Implemented automated CI/CD using GitHub Actions and configured HTTPS using Traefik Ingress and TLS.

## Tech Stack

- Linux (Ubuntu / WSL)
- Docker & Docker Hub
- Kubernetes (Kind)
- Git & GitHub
- GitHub Actions
- Helm & Traefik
- OpenSSL

## Architecture

```text
Developer → GitHub → GitHub Actions
                         |
                    Build Docker Image
                         |
                      Docker Hub
                         |
                 Self-hosted Runner
                         |
                  Kubernetes Cluster
                         |
                  Wisecow Deployment
                    (2 Replicas)
                         |
                  Kubernetes Service
                         |
                   Traefik Ingress
                         |
                       HTTPS
```

## Implementation

**1. Dockerization**
- Created a Dockerfile with required application dependencies.
- Built and tested the Wisecow container on port `4499`.

**2. Kubernetes Deployment**
- Created Deployment with two replicas.
- Exposed the application using a ClusterIP Service.
- Verified pods and service connectivity.

**3. CI/CD Pipeline**
- GitHub Actions builds and pushes Docker images to Docker Hub.
- Uses commit-based image tags.
- Self-hosted runner updates the Kubernetes Deployment.
- Verifies rollout status after deployment.

**4. TLS Configuration**
- Installed Traefik using Helm.
- Generated a self-signed TLS certificate using OpenSSL.
- Created a Kubernetes TLS Secret.
- Configured Ingress to route HTTPS traffic to Wisecow.

## Run & Verify

```bash
# Build Docker image
docker build -t wisecow:v1 .

# Apply Kubernetes resources
kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml

# Verify resources
kubectl get pods
kubectl get services
kubectl get ingress

# Test HTTPS (with Traefik port-forward active)
curl -k https://wisecow.local:8443
```

## Repository Structure

```text
.
├── .github/workflows/ci.yml
├── Dockerfile
├── deployment.yaml
├── service.yaml
├── ingress.yaml
├── .gitignore
├── README.md
└── wisecow.sh
```

## Security

- Docker Hub credentials stored in GitHub Secrets.
- TLS private key and certificate excluded from Git.
- Self-hosted runner files excluded from Git.
- Self-signed certificate used for local testing.

## Outcome

Successfully implemented Docker containerization, Kubernetes deployment, automated CI/CD, and HTTPS communication using Traefik Ingress.

**GitHub:** https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment
