variable "environment_name" {
  description = "Name of the environment"
  type        = string
  default     = "eks-shopops"
}

variable "jenkins_allowed_cidr" {
  description = "Public IPv4 CIDR allowed to access Jenkins; pass it via TF_VAR_jenkins_allowed_cidr"
  type        = string
}

variable "jenkins_github_webhook_cidrs" {
  description = "GitHub-published IPv4 source CIDRs allowed to deliver repository webhooks to Jenkins"
  type        = list(string)
  default = [
    "9.234.106.48/28",
    "9.234.98.160/28",
    "9.234.98.176/28",
    "192.30.252.0/22",
    "185.199.108.0/22",
    "140.82.112.0/20",
    "143.55.64.0/20",
  ]
}

variable "jenkins_ssh_allowed_cidr" {
  description = "Optional temporary public IPv4 CIDR allowed to SSH to Jenkins"
  type        = string
  default     = null
}

variable "jenkins_password_recovery_enabled" {
  description = "Temporarily print Jenkins' initial admin password to the EC2 console during recovery"
  type        = bool
  default     = false
}

variable "istio_enabled" {
  description = "Boolean value that enables istio."
  type        = bool
  default     = false
}

variable "opentelemetry_enabled" {
  description = "Boolean value that enables OpenTelemetry."
  type        = bool
  default     = false
}

variable "container_image_overrides" {
  type = object({
    default_repository = optional(string)
    default_tag        = optional(string)

    ui       = optional(string)
    catalog  = optional(string)
    cart     = optional(string)
    checkout = optional(string)
    orders   = optional(string)
  })
  default     = {}
  description = "Object that encapsulates any overrides to default values"
}
