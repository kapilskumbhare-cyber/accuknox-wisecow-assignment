# AccuKnox DevOps Trainee – Practical Assessment

This repository contains my implementation of the AccuKnox DevOps Trainee Practical Assessment.

The assessment covers Docker containerization, Kubernetes deployment, CI/CD automation, TLS security, and Linux automation using Bash scripting.

---

# Problem Statement 1: Wisecow – Docker, Kubernetes & CI/CD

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

---

# Problem Statement 2: Linux Automation Using Bash

Selected and implemented two objectives from the assessment.

## Objective 1: System Health Monitoring Script

**Branch:** [system-health-monitor](https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment/tree/system-health-monitor)

### Project Overview

Developed a Bash script to monitor Linux system health and identify resource utilization exceeding predefined thresholds.

### Monitoring Parameters

- CPU utilization
- Memory utilization
- Disk space utilization
- Running processes

### Key Features

- Automated system health monitoring.
- Predefined resource utilization thresholds.
- Threshold-based alerts.
- Console-based health reporting.

**Technology:** Bash Scripting | Linux System Administration

**View Implementation:** [System Health Monitoring – GitHub Branch](https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment/tree/system-health-monitor)

---

## Objective 4: Application Health Checker

**Branch:** [application-health-checker](https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment/tree/application-health-checker)

### Project Overview

Developed a Bash script to monitor application availability and determine whether an application is functioning correctly by checking HTTP status codes.

### Key Features

- Application availability monitoring.
- HTTP status-code verification.
- UP/DOWN status detection.
- Application response checking.
- Health-check reporting.

**Technology:** Bash Scripting | HTTP Monitoring | Linux Automation

**View Implementation:** [Application Health Checker – GitHub Branch](https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment/tree/application-health-checker)

---

# Assessment Summary

| Assessment Component | Implementation |
|---|---|
| Problem Statement 1 | Wisecow Docker & Kubernetes Deployment |
| CI/CD | GitHub Actions |
| TLS | Traefik Ingress & HTTPS |
| Problem Statement 2 – Objective 1 | System Health Monitoring |
| Problem Statement 2 – Objective 4 | Application Health Checker |

## Repository & Source Code

**Main Repository:**

https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment

**Additional Branches:**

- [System Health Monitoring](https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment/tree/system-health-monitor)
- [Application Health Checker](https://github.com/kapilskumbhare-cyber/accuknox-wisecow-assignment/tree/application-health-checker)

---

## Conclusion

Through this practical assessment, I demonstrated hands-on experience with Docker containerization, Kubernetes orchestration, CI/CD automation, TLS configuration, Linux system administration, and Bash scripting.

