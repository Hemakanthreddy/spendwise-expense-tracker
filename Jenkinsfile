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
                    for attempt in 1 2 3 4 5 6 7 8 9 10; do
                        if curl --fail --silent http://127.0.0.1:8001/expenses; then
                            echo "SpendWise API is responding."
                            exit 0
                        fi
                        sleep 3
                    done

                    echo "Smoke test failed."
                    exit 1
                '''
            }
        }
    }
}
