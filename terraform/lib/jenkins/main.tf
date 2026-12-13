
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_security_group" "jenkins" {
  name        = "shopops-jenkins-sg"
  description = "Security group for Jenkins"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.allowed_cidr]
  }

  dynamic "ingress" {
    for_each = var.github_webhook_cidrs

    content {
      description = "GitHub webhook delivery"
      from_port   = 8080
      to_port     = 8080
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  dynamic "ingress" {
    for_each = var.ssh_allowed_cidr == null ? [] : [var.ssh_allowed_cidr]

    content {
      description = "Temporary Jenkins SSH access"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "shopops-jenkins-sg"
    Project = "ShopOps"
  }
}

resource "aws_instance" "jenkins" {
  ami                         = data.aws_ami.amazon_linux.id
  instance_type               = "t3.small"
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.jenkins.id]
  iam_instance_profile        = "LabInstanceProfile"
  associate_public_ip_address = true
  user_data_replace_on_change = true

  metadata_options {
    http_endpoint          = "enabled"
    http_tokens            = "required"
    instance_metadata_tags = "enabled"
  }

  root_block_device {
    volume_size           = 20
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail

    # Java et outils de base
    dnf update -y
    dnf clean all
    dnf install -y java-21-amazon-corretto wget unzip docker git

    # Jenkins
    wget -O /etc/yum.repos.d/jenkins.repo \
      https://pkg.jenkins.io/redhat-stable/jenkins.repo

    rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
    dnf install -y jenkins

    # Docker
    systemctl enable --now docker
    usermod -aG docker jenkins

    TRIVY_VERSION=0.77.0
    curl -L --fail --silent --show-error \
      "https://github.com/aquasecurity/trivy/releases/download/v$TRIVY_VERSION/trivy_$${TRIVY_VERSION}_Linux-64bit.tar.gz" \
      -o /tmp/trivy.tar.gz
    echo "c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6  /tmp/trivy.tar.gz" | sha256sum --check -
    tar -xzf /tmp/trivy.tar.gz -C /tmp trivy
    install -m 0755 /tmp/trivy /usr/local/bin/trivy
    rm -f /tmp/trivy.tar.gz /tmp/trivy

    # kubectl compatible with EKS 1.36
    curl -L --fail --silent --show-error \
      -o /usr/local/bin/kubectl \
      https://dl.k8s.io/release/v1.36.0/bin/linux/amd64/kubectl

    chmod +x /usr/local/bin/kubectl

    # AWS CLI v2
    curl -L --fail --silent --show-error \
      "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" \
      -o /tmp/awscliv2.zip

    unzip -q /tmp/awscliv2.zip -d /tmp
    /tmp/aws/install
    rm -rf /tmp/aws /tmp/awscliv2.zip

    # Démarrage Jenkins après configuration Docker
    systemctl enable jenkins
    systemctl start jenkins

    RECOVERY_TOKEN=$(curl -sS -X PUT \
      "http://169.254.169.254/latest/api/token" \
      -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
    RECOVERY_TAG=$(curl -sS \
      -H "X-aws-ec2-metadata-token: $RECOVERY_TOKEN" \
      "http://169.254.169.254/latest/meta-data/tags/instance/JenkinsInitialPasswordRecovery" || true)

    if [ "$RECOVERY_TAG" = "enabled" ]; then
      for attempt in $(seq 1 90); do
        if [ -s /var/lib/jenkins/secrets/initialAdminPassword ]; then
          set +x
          INITIAL_ADMIN_PASSWORD=$(cat /var/lib/jenkins/secrets/initialAdminPassword)
          printf 'JENKINS_INITIAL_ADMIN_PASSWORD=%s\n' "$INITIAL_ADMIN_PASSWORD" > /dev/console
          unset INITIAL_ADMIN_PASSWORD
          set -x
          break
        fi
        sleep 2
      done

      if [ ! -s /var/lib/jenkins/secrets/initialAdminPassword ]; then
        printf 'JENKINS_INITIAL_ADMIN_PASSWORD_NOT_READY\n' > /dev/console
        exit 1
      fi
    fi

    # Vérification des installations dans les logs
    java -version
    docker --version
    git --version
    trivy --version
    kubectl version --client
    aws --version
  EOF


  tags = merge(
    {
      Name    = "shopops-jenkins"
      Project = "ShopOps"
    },
    var.initial_password_recovery_enabled ? {
      JenkinsInitialPasswordRecovery = "enabled"
    } : {}
  )
}

