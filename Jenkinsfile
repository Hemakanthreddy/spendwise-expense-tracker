
pipeline {
    agent any

    environment {
        KUBECONFIG = '/var/lib/jenkins/.kube/config'
        DOCKER_IMAGE = 'hemakanthreddy/spendwise'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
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
                      -t spendwise:${BUILD_NUMBER} .
                '''
            }
        }

        stage('Verify Image') {
            steps {
                sh 'docker image inspect spendwise:${BUILD_NUMBER} >/dev/null'
            }
        }

        stage('Push to Docker Hub') {
            steps {
                withCredentials([
                    usernamePassword(
                        credentialsId: 'dockerhub-creds',
                        usernameVariable: 'DOCKER_USER',
                        passwordVariable: 'DOCKER_TOKEN'
                    )
                ]) {
                    sh '''
                        set -eu
                        set +x

                        printf '%s' "$DOCKER_TOKEN" | \
                          docker login -u "$DOCKER_USER" --password-stdin

                        docker tag spendwise:${BUILD_NUMBER} \
                          ${DOCKER_IMAGE}:${BUILD_NUMBER}

                        docker push ${DOCKER_IMAGE}:${BUILD_NUMBER}

                        docker logout
                    '''
                }
            }
        }

        stage('Deploy to Kubernetes') {
            steps {
                sh '''
                    kubectl set image deployment/spendwise \
                      spendwise=${DOCKER_IMAGE}:${BUILD_NUMBER}

                    kubectl rollout status deployment/spendwise \
                      --timeout=120s
                '''
            }
        }

        stage('Smoke Test') {
            steps {
                sh '''
                    set -eu

                    kubectl port-forward service/spendwise \
                      18001:8000 >/tmp/spendwise-forward.log 2>&1 &

                    PF_PID=$!
                    trap 'kill $PF_PID 2>/dev/null || true' EXIT

                    for i in $(seq 1 15); do
                        if curl -fsS http://127.0.0.1:18001/expenses; then
                            echo "SpendWise API test passed."
                            exit 0
                        fi
                        sleep 2
                    done

                    echo "SpendWise API test failed."
                    exit 1
                '''
            }
        }
    }
}
