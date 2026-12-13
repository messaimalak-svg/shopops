
pipeline {
    agent any

    environment {
        AWS_REGION = 'us-east-1'
        ECR_REPOSITORY = 'retail-ui'
        EKS_CLUSTER = 'eks-shopops'
        K8S_NAMESPACE = 'retail'

        K8S_DEPLOYMENT = 'ui'
        K8S_CONTAINER = 'ui'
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
                    TRIVY_TMPDIR="$(mktemp -d "$WORKSPACE/.trivy-tmp.XXXXXX")"
                    trap 'rm -rf "$TRIVY_TMPDIR"' EXIT

                    TMPDIR="$TRIVY_TMPDIR" trivy image \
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

                    if ! kubectl rollout status \
                    deployment/"$K8S_DEPLOYMENT" \
                    --namespace "$K8S_NAMESPACE" \
                    --timeout=180s; then
                        echo 'UI rollout failed; restoring the previous deployment revision.'
                        kubectl rollout undo \
                        deployment/"$K8S_DEPLOYMENT" \
                        --namespace "$K8S_NAMESPACE" || exit 1

                        kubectl rollout status \
                        deployment/"$K8S_DEPLOYMENT" \
                        --namespace "$K8S_NAMESPACE" \
                        --timeout=180s || exit 1
                        exit 1
                    fi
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
