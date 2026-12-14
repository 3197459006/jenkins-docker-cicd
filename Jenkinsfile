pipeline {
    agent any

    options {
        skipDefaultCheckout(true)
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
        timeout(time: 20, unit: 'MINUTES')
    }

    environment {
        IMAGE_NAME = 'ops-web'
        APP_URL = 'http://127.0.0.1:8135'
        TEST_PORT = '18135'
        TEST_CONTAINER = "ops-web-test-${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm

                script {
                    env.GIT_SHORT = sh(
                        script: 'git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()

                    env.IMAGE_TAG = "${BUILD_NUMBER}-${env.GIT_SHORT}"
                    env.DEPLOY_IMAGE = "${IMAGE_NAME}:${env.IMAGE_TAG}"
                }

                echo "Git commit: ${GIT_SHORT}"
                echo "Image tag: ${IMAGE_TAG}"
                echo "Deploy image: ${DEPLOY_IMAGE}"
            }
        }

        stage('Validate') {
            steps {
                sh 'chmod +x scripts/*.sh'
                sh 'bash -n scripts/*.sh'
                sh './scripts/validate.sh'
            }
        }

        stage('Write Version') {
            steps {
                sh '''
                    cat > web/version.json <<EOF
{
  "version": "${DEPLOY_IMAGE}",
  "build": "${BUILD_NUMBER}",
  "commit": "${GIT_SHORT}"
}
EOF
                '''

                sh 'python3 -m json.tool web/version.json'
                sh 'cat web/version.json'
            }
        }

        stage('Build Image') {
            steps {
                sh 'docker build --pull -t "${DEPLOY_IMAGE}" .'
                sh 'docker image inspect "${DEPLOY_IMAGE}" >/dev/null'
            }
        }

        stage('Test Image') {
            steps {
                sh '''
                    docker rm -f "${TEST_CONTAINER}" \
                      >/dev/null 2>&1 || true

                    docker run -d \
                      --name "${TEST_CONTAINER}" \
                      -p "${TEST_PORT}:80" \
                      "${DEPLOY_IMAGE}"
                '''

                sh '''
                    ./scripts/smoke-test.sh \
                      "http://127.0.0.1:${TEST_PORT}" \
                      "${DEPLOY_IMAGE}"
                '''
            }

            post {
                always {
                    sh '''
                        docker logs "${TEST_CONTAINER}" \
                          > test-container.log 2>&1 || true

                        docker rm -f "${TEST_CONTAINER}" \
                          >/dev/null 2>&1 || true
                    '''
                }
            }
        }

        stage('Deploy') {
            steps {
                sh './scripts/deploy.sh "${DEPLOY_IMAGE}"'
            }
        }

        stage('Verify') {
            steps {
                sh '''
                    ./scripts/smoke-test.sh \
                      "${APP_URL}" \
                      "${DEPLOY_IMAGE}"
                '''

                sh 'docker compose ps > compose-status.txt'

                sh '''
                    curl -fsS \
                      "${APP_URL}/version.json" \
                      > deployed-version.json
                '''

                sh '''
                    docker inspect ops-web \
                      --format 'image={{.Config.Image}} health={{.State.Health.Status}}' \
                      > deployed-container.txt
                '''
            }
        }
    }

    post {
        success {
            echo "Deployment succeeded: ${DEPLOY_IMAGE}"
        }

        failure {
            echo 'Pipeline failed. Collecting additional diagnostics.'

            sh '''
                ./scripts/collect-diagnostics.sh \
                  "diagnostics/jenkins-${BUILD_NUMBER}" || true
            '''

            archiveArtifacts(
                artifacts: 'diagnostics/**/*',
                allowEmptyArchive: true
            )
        }

        always {
            archiveArtifacts(
                artifacts: 'test-container.log,compose-status.txt,deployed-version.json,deployed-container.txt',
                allowEmptyArchive: true
            )
        }

        cleanup {
            sh '''
                docker rm -f "${TEST_CONTAINER}" \
                  >/dev/null 2>&1 || true
            '''
        }
    }
}
