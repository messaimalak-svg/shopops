pipeline {
    agent any

    options {
        timestamps()
        skipDefaultCheckout(true)
    }

    parameters {
        booleanParam(
            name: 'DEPLOY_TO_EKS',
            defaultValue: false,
            description: 'Activer uniquement lorsque les noeuds EKS sont Ready'
        )
    }

    environment {
        AWS_REGION = 'us-east-1'
        ECR_REPOSITORY = 'retail-ui'
        EKS_CLUSTER = 'retail-store'
        K8S_NAMESPACE = 'retail'
        K8S_DEPLOYMENT = 'ui'
        K8S_CONTAINER = 'ui'
    }

    stages {
        stage('Checkout') {
            steps {
                git branch: 'feature/student3-jenkins',
                    url: 'https://github.com/messaimalak-svg/shopops.git'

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

                echo "Commit : ${env.IMAGE_TAG}"
                echo "Image UI : ${env.IMAGE_URI}"
            }
        }

        stage('Test Cart') {
            steps {
                dir('src/cart') {
                    sh '''
                        docker build --pull --no-cache --progress=plain -f- . <<'EOF'
FROM maven:3.9-eclipse-temurin-21
WORKDIR /app
COPY . .
RUN mvn -B test -DexcludedGroups=integration
EOF
                    '''
                }
            }
        }

        stage('Test Orders') {
            steps {
                dir('src/orders') {
                    sh '''
                        docker build --pull --no-cache --progress=plain -f- . <<'EOF'
FROM maven:3.9-eclipse-temurin-21
WORKDIR /app
COPY . .
RUN mvn -B clean test -DexcludedGroups=integration
EOF
                    '''
                }
            }
        }

        stage('Test UI') {
            steps {
                dir('src/ui') {
                    sh '''
                        docker build --pull --no-cache --progress=plain -f- . <<'EOF'
FROM maven:3.9-eclipse-temurin-21
WORKDIR /app
COPY . .
RUN mvn -B clean package -DexcludedGroups=integration
EOF
                    '''
                }
            }
        }

        stage('Build Docker Images') {
            steps {
                sh '''
                    docker build --pull --no-cache -t shopops-catalog:ci src/catalog
                    docker build --pull --no-cache -t shopops-checkout:ci src/checkout
                    docker build --pull --no-cache -t shopops-cart:ci src/cart
                    docker build --pull --no-cache -t shopops-orders:ci src/orders
                    docker build --pull --no-cache \
                        -t shopops-ui:ci \
                        -t "$IMAGE_URI" src/ui
                    docker build --pull --no-cache -t shopops-load-generator:ci src/load-generator
                '''
            }
        }

        stage('Security Scan - Trivy') {
            steps {
                sh '''
                    trivy image \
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
            when {
                expression {
                    return params.DEPLOY_TO_EKS
                }
            }
            steps {
                sh '''
                    aws eks update-kubeconfig \
                        --region "$AWS_REGION" \
                        --name "$EKS_CLUSTER"

                    kubectl get nodes

                    NODE_COUNT=$(kubectl get nodes --no-headers | wc -l)
                    if [ "$NODE_COUNT" -eq 0 ]; then
                        echo "ERREUR : aucun noeud EKS disponible."
                        exit 1
                    fi

                    kubectl set image \
                        deployment/"$K8S_DEPLOYMENT" \
                        "$K8S_CONTAINER"="$IMAGE_URI" \
                        --namespace "$K8S_NAMESPACE"

                    kubectl rollout status \
                        deployment/"$K8S_DEPLOYMENT" \
                        --namespace "$K8S_NAMESPACE" \
                        --timeout=180s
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

        always {
            echo 'ShopOps CI/CD pipeline finished.'
        }
    }
}
