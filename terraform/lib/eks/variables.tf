
variable "environment_name" {
  description = "Name of the ShopOps environment"
  type        = string
}

variable "cluster_version" {
  description = "Kubernetes version for EKS"
  type        = string
}

variable "vpc_id" {
  description = "ID of the VPC"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
}

variable "subnet_ids" {
  description = "Subnet IDs used by EKS"
  type        = list(string)
}

variable "tags" {
  description = "Tags applied to AWS resources"
  type        = map(string)
  default     = {}
}

variable "istio_enabled" {
  description = "Enable Istio"
  type        = bool
  default     = false
}

variable "opentelemetry_enabled" {
  description = "Enable OpenTelemetry"
  type        = bool
  default     = false
}
