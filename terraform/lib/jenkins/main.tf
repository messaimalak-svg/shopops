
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
    cidr_blocks = ["154.253.85.68/32"]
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
  lifecycle {
    ignore_changes = [user_data]
  }

  
  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail

    # Java et outils de base
    dnf update -y
    dnf install -y java-21-amazon-corretto wget curl unzip docker

    # Jenkins
    wget -O /etc/yum.repos.d/jenkins.repo \
      https://pkg.jenkins.io/redhat-stable/jenkins.repo

    rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
    dnf install -y jenkins

    # Docker
    systemctl enable --now docker
    usermod -aG docker jenkins

    # Trivy
    cat > /etc/yum.repos.d/trivy.repo <<'REPO'
    [trivy]
    name=Trivy repository
    baseurl=https://aquasecurity.github.io/trivy-repo/rpm/releases/$releasever/$basearch/
    enabled=1
    gpgcheck=1
    gpgkey=https://aquasecurity.github.io/trivy-repo/rpm/public.key
    REPO

    dnf install -y trivy

    # kubectl compatible avec EKS 1.30
    curl -L --fail --silent --show-error \
      -o /usr/local/bin/kubectl \
      https://dl.k8s.io/release/v1.30.0/bin/linux/amd64/kubectl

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

    # Vérification des installations dans les logs
    java -version
    docker --version
    trivy --version
    kubectl version --client
    aws --version
  EOF


  tags = {
    Name    = "shopops-jenkins"
    Project = "ShopOps"
  }
}

