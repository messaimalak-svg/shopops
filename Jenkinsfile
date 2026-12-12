```groovy
pipeline {
    agent any

    environment {
        AWS_REGION = 'us-east-1'
        ECR_REPOSITORY = 'shopops-ui'
        EKS_CLUSTER = 'retail-store'
        K8S_NAMESPACE = 'retail'

        K8S_DEPLOYMENT = 'ui'
        K8S_CONTAINER = 'ui'

        TMPDIR = '/var/lib/jenkins/tmp'
    }

    stages {

        stage('Checkout') {
            steps {
                echo 'Retrieving ShopOps source code'
                checkout scm
            }
        }

        stage('Build Docker Image') {
            steps {
                script {
                    env.IMAGE_TAG = sh(
                        script: 'git rev-parse --short HEAD',
                        returnStdout: true
                    ).trim()

                    env.AWS_ACCOUNT_ID = sh(
                        script: 'aws sts get-caller-identity --query Account --output text',
                        returnStdout: true
                    ).trim()

                    env.ECR_REGISTRY =
                        "${env.AWS_ACCOUNT_ID}.dkr.ecr.${env.AWS_REGION}.amazonaws.com"

                    env.IMAGE_URI =
                        "${env.ECR_REGISTRY}/${env.ECR_REPOSITORY}:${env.IMAGE_TAG}"
                }

                sh 'docker build -t "$IMAGE_URI" src/ui'
            }
        }

        stage('Security Scan - Trivy') {
            steps {
                sh '''
                    mkdir -p "$TMPDIR"
                    chmod 700 "$TMPDIR"

                    trivy image \
                        --cache-dir /var/lib/jenkins/trivy-cache \
                        --severity HIGH,CRITICAL \
                        --exit-code 1 \
                        "$IMAGE_URI"
                '''
            }
        }

        stage('Push to Amazon ECR') {
            steps {
                sh '''
                    aws ecr get-login-password --region "$AWS_REGION" |
                    docker login --username AWS --password-stdin "$ECR_REGISTRY"

                    docker push "$IMAGE_URI"
                '''
            }
        }

        stage('Deploy to Amazon EKS') {
            steps {
                sh '''
                    aws eks update-kubeconfig \
                        --region "$AWS_REGION" \
                        --name "$EKS_CLUSTER"

                    kubectl set image \
                        deployment/"$K8S_DEPLOYMENT" \
                        "$K8S_CONTAINER"="$IMAGE_URI" \
                        --namespace "$K8S_NAMESPACE"

                    kubectl rollout status \
                        deployment/"$K8S_DEPLOYMENT" \
                        --namespace "$K8S_NAMESPACE"
                '''
            }
        }
    }

    post {
        success {
            echo 'ShopOps CI/CD pipeline completed successfully!'
        }

        failure {
            echo 'ShopOps CI/CD pipeline failed. Check the logs.'
        }
    }
}
```
