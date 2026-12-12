variable "environment_name" {
  description = "Name of the environment"
  type        = string
  default     = "eks-shopops"
}

variable "jenkins_allowed_cidr" {
  description = "Public IPv4 CIDR allowed to access Jenkins; pass it via TF_VAR_jenkins_allowed_cidr"
  type        = string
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
