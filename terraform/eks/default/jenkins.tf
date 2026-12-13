module "jenkins" {
  source = "../../lib/jenkins"

  vpc_id                            = module.vpc.inner.vpc_id
  subnet_id                         = module.vpc.inner.public_subnets[0]
  allowed_cidr                      = var.jenkins_allowed_cidr
  github_webhook_cidrs              = var.jenkins_github_webhook_cidrs
  ssh_allowed_cidr                  = var.jenkins_ssh_allowed_cidr
  initial_password_recovery_enabled = var.jenkins_password_recovery_enabled
}