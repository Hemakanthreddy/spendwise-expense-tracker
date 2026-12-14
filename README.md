# SpendWise – Expense Tracker

A containerized expense-tracking application built with **FastAPI, SQLite, Docker, Jenkins, Kubernetes, Prometheus and Grafana**. This project demonstrates application development, containerization, CI/CD automation, Kubernetes deployment, persistent storage, monitoring and infrastructure troubleshooting.

## Project Overview

SpendWise is a web-based expense tracker that allows users to manage expense records through a FastAPI backend and a simple frontend.

The application is containerized using Docker. A Jenkins CI/CD pipeline automates source validation, Docker image creation, publishing to Docker Hub and deployment verification.

The application is also deployed on a local Kubernetes cluster using kind. Persistent storage is configured for the SQLite database. Prometheus collects application metrics, while Grafana provides dashboards for monitoring application performance and availability.

> **Deployment scope:** Kubernetes runs locally using kind. AWS infrastructure provisioning is not yet completed.

## Technology Stack

| Category | Technologies |
|---|---|
| Backend | Python, FastAPI |
| Database | SQLite |
| Frontend | HTML, CSS, JavaScript |
| Version Control | Git, GitHub |
| Containerization | Docker, Docker Compose |
| CI/CD | Jenkins |
| Image Registry | Docker Hub |
| Orchestration | Kubernetes, kind, kubectl |
| Monitoring | Prometheus |
| Visualization | Grafana |
| Operating System | Fedora Linux |

## Architecture

```text
                    Developer
                        |
                        v
                   GitHub Repo
                        |
                        v
                  Jenkins CI/CD
                        |
              +---------+---------+
              |         |         |
              v         v         v
          Validate    Build    Verify
                      Docker
                        |
                        v
                   Docker Hub
                        |
                        v
                 Kubernetes (kind)
                        |
                        v
                  SpendWise App
                     FastAPI
                        |
                        v
                  SQLite Database
                  Persistent PVC

              Prometheus Monitoring
                        |
                        v
                 FastAPI /metrics
                        |
                        v
                     Grafana
                        |
                        v
                Monitoring Dashboard
```

## Features

- Create and manage expense records through the application.
- REST API developed using FastAPI.
- SQLite database for expense storage.
- Docker-based application containerization.
- Persistent database storage using Docker volumes and Kubernetes PersistentVolumeClaims.
- Non-root application container execution.
- Jenkins-based CI/CD automation.
- Versioned Docker image builds and Docker Hub publishing.
- Kubernetes deployment using kind.
- Prometheus application metrics collection.
- Grafana dashboards with live application metrics.
- Prometheus alert rules for application availability and HTTP error rates.
- Application health checks and API smoke testing.

## Docker Implementation

The application runs inside a Docker container using a custom Dockerfile.

Key implementation details:

- Uses `python:3.14-slim` as the base image.
- Runs the application as a non-root user (UID 10001).
- Stores SQLite data at `/data/expenses.db`.
- Uses Docker Compose for local container management.
- Exposes the application on host port `8001`.
- Uses the `unless-stopped` restart policy.

### Persistent Storage

A Docker named volume called `spendwise-data` stores the SQLite database independently of the application container lifecycle.

This allows expense records to remain available when the container is stopped or recreated, provided the volume is retained.

## CI/CD Pipeline – Jenkins

A Jenkins pipeline automates the application delivery workflow.

### Pipeline stages

1. **Checkout:** Retrieves source code from the GitHub repository.
2. **Validation:** Checks Python source files for compilation errors.
3. **Docker Build:** Builds a Docker image from the application source.
4. **Image Verification:** Verifies the generated image.
5. **Docker Hub Publishing:** Publishes versioned and latest images.
6. **Deployment:** Deploys the application using the configured deployment workflow.
7. **Health Verification:** Waits for application health checks.
8. **API Smoke Testing:** Verifies application API availability after deployment.

Jenkins credentials are used for Docker Hub authentication rather than storing registry credentials directly in the Jenkinsfile.

## Kubernetes Deployment

The application is deployed to a local Kubernetes cluster created using **kind**.

### Kubernetes components

- **Deployment:** Manages the SpendWise application pod.
- **Service:** Exposes the application inside the Kubernetes cluster.
- **PersistentVolumeClaim:** Provides persistent storage for the SQLite database.
- **Namespaces:** Separates monitoring components into a dedicated `monitoring` namespace.

The application uses the database path:

```text
/data/expenses.db
```

The Kubernetes deployment mounts the `spendwise-data` PersistentVolumeClaim at `/data`.

### Kubernetes monitoring infrastructure

Prometheus and Grafana are deployed separately in the `monitoring` namespace.

PersistentVolumeClaims are configured for both monitoring services:

| Component | Persistent Storage |
|---|---:|
| Prometheus | 2 GiB |
| Grafana | 1 GiB |

Prometheus stores its time-series data on persistent storage, and Grafana stores its configuration and dashboard data on its persistent volume.

## Monitoring – Prometheus and Grafana

The FastAPI application exposes metrics through its `/metrics` endpoint using `prometheus-fastapi-instrumentator`.

Prometheus scrapes the application through its Kubernetes Service DNS address:

```text
spendwise.default.svc.cluster.local:8000
```

Grafana uses Prometheus as its data source to display application metrics.

### Grafana Dashboard

The `SpendWise Monitoring` dashboard contains four panels:

| Panel | Prometheus Query |
|---|---|
| Requests Per Second | `sum(rate(http_requests_total{job="spendwise"}[1m]))` |
| P95 Response Latency | `histogram_quantile(0.95, sum(rate(http_request_duration_seconds_bucket{job="spendwise"}[5m])) by (le))` |
| HTTP Status Codes | `sum by (status) (rate(http_requests_total{job="spendwise"}[5m]))` |
| Application Availability | `up{job="spendwise"}` |

### Prometheus Alert Rules

Two alert rules are configured:

**1. SpendWiseDown**

- Detects when the application becomes unavailable.
- Expression: `up{job="spendwise"} == 0`
- Evaluation duration: 30 seconds.
- Severity: Critical.

**2. HighErrorRate**

- Detects elevated HTTP 5xx error rates.
- Triggers when the 5-minute error rate exceeds 5%.
- Evaluation duration: 2 minutes.
- Severity: Warning.

The alert rules are loaded and visible in Prometheus. Their actual firing behavior still requires a separate end-to-end test.

### Monitoring Verification

The following checks have been completed:

- Verified that the SpendWise Prometheus target is up (`up = 1`).
- Confirmed application metrics are being collected.
- Queried HTTP request metrics from Prometheus.
- Verified that Prometheus reports a healthy server.
- Confirmed both alert rules are loaded.
- Verified that Grafana displays live application metrics.
- Configured persistent storage for Prometheus and Grafana.

## Troubleshooting and Operational Experience

During implementation, several deployment and infrastructure issues were diagnosed and resolved.

| Issue | Resolution |
|---|---|
| Docker build failed due to PyPI network timeouts | Used host networking and improved pip timeout/retry settings |
| Jenkins could not access Docker | Configured Jenkins Docker group access |
| Jenkins pipeline used an incorrect Git branch | Corrected the branch configuration to `main` |
| Docker deployment used an outdated image | Corrected image versioning and deployment configuration |
| Jenkinsfile Groovy compilation failed | Corrected pipeline syntax and verified the build |
| Git push rejected due to remote changes | Fetched, rebased and pushed the updated branch |
| Prometheus configuration mount failed under SELinux | Corrected bind-mount labeling |
| Kubernetes monitoring storage needed persistence | Configured PersistentVolumeClaims for Prometheus and Grafana |
| Kubernetes monitoring configuration needed updating | Generated and applied a ConfigMap from the Prometheus configuration files |

These incidents provided practical experience with Linux administration, Docker, Jenkins, Kubernetes, networking, permissions, persistent storage and monitoring.

## Local Setup – Docker Compose

### Prerequisites

- Linux
- Python 3.14
- Docker
- Docker Compose

### Clone the Repository

```bash
git clone https://github.com/Hemakanthreddy/spendwise-expense-tracker.git
cd spendwise-expense-tracker
```

### Run the Application

```bash
docker compose up -d --build
```

Check the running container:

```bash
docker ps
```

Check application logs:

```bash
docker logs spendwise
```

### Access the Application

- Application: http://localhost:8001
- FastAPI Swagger documentation: http://localhost:8001/docs
- Expense API: http://localhost:8001/expenses
- Metrics endpoint: http://localhost:8001/metrics

### Stop the Application

```bash
docker compose down
```

The named database volume is retained when using this command. Avoid `docker compose down -v` if you want to preserve expense records.

## Project Structure

```text
spendwise-expense-tracker/
├── frontend/
├── k8s/
│   ├── deployment.yaml
│   ├── service.yaml
│   └── pvc.yaml
├── monitoring/
│   ├── alerts.yml
│   ├── namespace.yaml
│   ├── prometheus-k8s.yml
│   ├── prometheus-configmap.yaml
│   ├── prometheus-deployment.yaml
│   ├── prometheus-pvc.yaml
│   ├── prometheus-service.yaml
│   ├── grafana-deployment.yaml
│   ├── grafana-pvc.yaml
│   └── grafana-service.yaml
├── api.py
├── database.py
├── main.py
├── Dockerfile
├── compose.yaml
├── Jenkinsfile
├── requirements.txt
└── README.md
```

## Future Improvements

- Complete AWS infrastructure provisioning using Terraform.
- Deploy the application to AWS.
- Automate Kubernetes deployment through the CI/CD pipeline.
- Export and provision Grafana dashboards through version-controlled configuration.
- Test alert firing and recovery end to end.
- Add automated application tests.
- Integrate alert notification channels.
- Implement automated deployment rollback.

## Learning Outcomes

Through this project, I gained practical experience with:

- Linux-based application operations.
- Git and GitHub version control.
- Docker image creation and container management.
- Persistent storage and container lifecycle management.
- Jenkins CI/CD pipeline development.
- Docker Hub image publishing.
- Kubernetes deployments, services and PersistentVolumeClaims.
- Prometheus metrics collection and alert rule configuration.
- Grafana dashboard creation and live monitoring.
- Application health checks and troubleshooting.
- Infrastructure configuration and deployment debugging.

---

**Author:** Hemakanth Reddy

**Project:** SpendWise – Expense Tracker

**GitHub:** https://github.com/Hemakanthreddy/spendwise-expense-tracker

