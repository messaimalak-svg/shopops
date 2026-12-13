variable "vpc_id" {
  description = "VPC ID for Jenkins"
  type        = string
}

variable "subnet_id" {
  description = "Public subnet ID for Jenkins"
  type        = string
}

variable "allowed_cidr" {
  description = "Public IPv4 CIDR allowed to access Jenkins"
  type        = string
}

variable "github_webhook_cidrs" {
  description = "GitHub-published IPv4 source CIDRs allowed to deliver repository webhooks"
  type        = list(string)
}

variable "ssh_allowed_cidr" {
  description = "Optional public IPv4 CIDR for temporary Jenkins SSH access"
  type        = string
  default     = null
}

variable "initial_password_recovery_enabled" {
  description = "Temporarily print Jenkins' initial admin password to the EC2 console"
  type        = bool
  default     = false
}