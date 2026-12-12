# SpendWise – Expense Tracker

A containerized expense-tracking application built with **FastAPI, SQLite, Docker, Jenkins, Prometheus and Grafana**. This project demonstrates application development, containerization, persistent storage, CI/CD automation, deployment verification and application monitoring.

## Project Overview

SpendWise is a web-based expense tracker that allows users to manage expense records through a FastAPI backend and a simple frontend.

The application is containerized with Docker and deployed locally using Docker Compose. A Jenkins pipeline automates validation, Docker image building, publishing and deployment. Prometheus collects application metrics, while Grafana provides monitoring dashboards.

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
          +----------+----------+
          |          |          |
          v          v          v
       Validate   Build      Publish
       Python     Docker     Docker Hub
                     |
                     v
              Docker Compose
                     |
                     v
              SpendWise App
               FastAPI
                     |
                     v
              SQLite Database
               Docker Volume

       Prometheus ---> /metrics
            |
            v
          Grafana
            |
            v
      Monitoring Dashboard
```

## Features

- Create and manage expense records through the application.
- REST API built using FastAPI.
- SQLite database for expense storage.
- Docker-based application deployment.
- Persistent database storage using a Docker named volume.
- Automatic container restart using Docker restart policies.
- Jenkins-based CI/CD pipeline.
- Versioned Docker image builds and Docker Hub publishing.
- Application health and API smoke testing after deployment.
- Prometheus application metrics collection.
- Grafana dashboards for application monitoring.
- Prometheus alert rules for application availability and HTTP error rates.

## Docker Implementation

The application runs inside a Docker container using a custom Dockerfile.

Key implementation details:

- Uses `python:3.14-slim` as the base image.
- Runs the application as a non-root user (`appuser`, UID 10001).
- Stores SQLite data under `/data/expenses.db`.
- Uses Docker Compose to manage the application.
- Exposes the application on host port `8001`.

### Persistent Storage

A Docker named volume called `spendwise-data` stores the SQLite database independently of the container lifecycle.

This ensures expense records remain available when the application container is restarted, stopped or recreated.

The configured restart policy is `unless-stopped`.

## CI/CD Pipeline – Jenkins

A Jenkins pipeline automates the application delivery workflow.

### Pipeline stages

1. **Checkout:** Retrieves the source code from the GitHub repository.
2. **Validation:** Checks Python source files for compilation errors.
3. **Docker Build:** Builds a Docker image from the application source.
4. **Image Verification:** Verifies the generated image.
5. **Docker Hub Publishing:** Publishes versioned and latest images to Docker Hub.
6. **Deployment:** Deploys the application using Docker Compose.
7. **Smoke Testing:** Checks application health and API availability after deployment.

The pipeline uses Jenkins credentials for Docker Hub authentication rather than storing registry credentials directly in the Jenkinsfile.

## Monitoring – Prometheus and Grafana

Prometheus collects metrics exposed by the FastAPI application through its `/metrics` endpoint.

Grafana uses Prometheus as its data source to visualize application performance and availability.

### Grafana Dashboard

The SpendWise Application Monitoring dashboard contains four panels:

| Panel | Prometheus Query |
|---|---|
| HTTP Requests Per Second | `rate(http_requests_total{job="spendwise"}[5m])` |
| P95 Request Latency | `histogram_quantile(0.95, sum by (le) (rate(http_request_duration_highr_seconds_bucket{job="spendwise"}[5m])))` |
| HTTP Requests by Status | `sum by (status) (rate(http_requests_total{job="spendwise"}[5m]))` |
| Application Availability | `up{job="spendwise"}` |

### Alert Rules

Two Prometheus alert rules are configured:

**1. SpendWiseDown**
- Detects when the application becomes unavailable.
- Expression: `up{job="spendwise"} == 0`
- Evaluation duration: 30 seconds.
- Severity: Critical.

**2. HighErrorRate**
- Detects an elevated HTTP 5xx error rate.
- Triggers when the 5-minute error rate exceeds 5%.
- Evaluation duration: 2 minutes.
- Severity: Warning.

### Monitoring Verification

The monitoring setup was tested by:

- Generating application traffic and observing request metrics.
- Stopping the application container and verifying that availability changed to 0.
- Confirming that the SpendWiseDown alert entered the firing state.
- Restarting the application and verifying recovery.
- Generating controlled HTTP 500 responses to test the HighErrorRate alert.

## Troubleshooting and Operational Experience

During implementation, several real deployment and infrastructure issues were diagnosed and resolved:

| Issue | Resolution |
|---|---|
| Docker build failed due to PyPI network timeouts | Used host networking and improved pip timeout/retry settings |
| Jenkins could not access Docker | Configured Jenkins Docker group access |
| Jenkins pipeline used an incorrect Git branch | Corrected the branch configuration to `main` |
| Docker deployment used an outdated image | Corrected image versioning and deployment configuration |
| Jenkinsfile Groovy compilation failed | Corrected pipeline syntax and verified the build |
| Git push rejected due to remote changes | Fetched, rebased and pushed the updated branch |
| Prometheus configuration mount failed under SELinux | Corrected bind-mount labeling with `:Z` |
| Application availability alert triggered | Diagnosed the stopped container and verified recovery |

These incidents provided practical experience with Linux administration, Docker, Jenkins, networking, permissions, deployment troubleshooting and monitoring.

## Local Setup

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

### Run with Docker Compose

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

- Application: `http://localhost:8001`
- FastAPI Swagger documentation: `http://localhost:8001/docs`
- Expense API: `http://localhost:8001/expenses`
- Metrics endpoint: `http://localhost:8001/metrics`

### Stop the Application

```bash
docker compose down
```

The named database volume is retained when using this command. Do not use `docker compose down -v` if you want to preserve expense records.

## Project Structure

```text
spendwise-expense-tracker/
├── api.py
├── database.py
├── main.py
├── frontend/
├── monitoring/
│   ├── prometheus.yml
│   └── alerts.yml
├── terraform/
│   ├── versions.tf
│   └── provider.tf
├── Dockerfile
├── compose.yaml
├── Jenkinsfile
├── requirements.txt
└── README.md
```

## Future Improvements

- Complete AWS infrastructure provisioning using Terraform.
- Deploy the application to AWS.
- Introduce Kubernetes orchestration.
- Add automated application tests.
- Improve monitoring and notification integrations.
- Implement automated deployment rollback.

## Learning Outcomes

Through this project, I gained practical experience with:

- Linux-based application operations.
- Git and GitHub version control.
- Docker image creation and container management.
- Persistent storage and container lifecycle management.
- Jenkins CI/CD pipeline development.
- Docker Hub image publishing.
- Prometheus metrics and alert rules.
- Grafana dashboard creation.
- Application availability and error-rate testing.
- Troubleshooting deployment and infrastructure issues.

---

**Author:** Hemakanth Reddy

**Project:** [SpendWise Expense Tracker](https://github.com/Hemakanthreddy/spendwise-expense-tracker)

