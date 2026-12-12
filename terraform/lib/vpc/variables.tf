
variable "environment_name" {
  type        = string
  description = "Name of the ShopOps environment"
}

variable "vpc_cidr" {
  type        = string
  default     = "10.0.0.0/16"
  description = "CIDR block for the ShopOps VPC"
}

variable "public_subnet_tags" {
  type        = map(any)
  default     = {}
  description = "Additional tags for public subnets"
}

variable "private_subnet_tags" {
  type        = map(any)
  default     = {}
  description = "Additional tags for private subnets"
}

variable "tags" {
  description = "Tags associated with ShopOps resources"
  type        = any
  default     = {}
}
