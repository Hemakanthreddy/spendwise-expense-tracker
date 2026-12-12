pipeline {
    agent any

    options {
        timestamps()
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Validate') {
            steps {
                sh 'python3 -m compileall -q api.py database.py main.py'
            }
        }

        stage('Build Docker Image') {
            steps {
                sh '''
                    docker build --network=host \
                      -t spendwise:${BUILD_NUMBER} \
                      -t spendwise:latest .
                   '''
            }
        }

        stage('Verify Image') {
            steps {
                sh 'docker image inspect spendwise:${BUILD_NUMBER} >/dev/null'
            }
        }

        stage('Publish to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKERHUB_USER',
                        passwordVariable: 'DOCKERHUB_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu
                        set +x

                        trap 'docker logout >/dev/null 2>&1 || true' EXIT

                        printf '%s' "$DOCKERHUB_TOKEN" | \
                          docker login \
                          --username "$DOCKERHUB_USER" \
                          --password-stdin

                        docker tag spendwise:${BUILD_NUMBER} \
                          "$DOCKERHUB_USER/spendwise:${BUILD_NUMBER}"

                        docker tag spendwise:${BUILD_NUMBER} \
                          "$DOCKERHUB_USER/spendwise:latest"

                        docker push "$DOCKERHUB_USER/spendwise:${BUILD_NUMBER}"
                        docker push "$DOCKERHUB_USER/spendwise:latest"
                    '''
                }
            }
        }

        stage('Deploy') {
            steps {
                sh '''
                    IMAGE_TAG=${BUILD_NUMBER} \
                    docker compose -p expenses-tracker up -d --remove-orphans
                '''
            }
        }
        
        stage('Smoke Test') {
            steps {
                sh '''
                    set -eu

                    echo "Waiting for Docker health check..."

                    for attempt in $(seq 1 15); do
                        STATUS=$(docker inspect spendwise \
                            --format '{{.State.Health.Status}}')

                        echo "Container health: $STATUS"

                        if [ "$STATUS" = "healthy" ]; then
                            break
                        fi

                        if [ "$STATUS" = "unhealthy" ]; then
                            echo "Container is unhealthy."
                            exit 1
                        fi

                        sleep 2
                    done

                    test "$STATUS" = "healthy"

                    echo "Checking application API..."
                    curl --fail --silent --show-error \
                        http://127.0.0.1:8001/expenses

                    echo "Checking Prometheus metrics endpoint..."
                    curl --fail --silent --show-error \
                        http://127.0.0.1:8001/metrics \
                        -o /tmp/spendwise-metrics.txt

                    grep -q "http_requests_total" \
                        /tmp/spendwise-metrics.txt

                    echo "Docker health, API and metrics checks passed."
                '''
            }
        }

    }
}
