variable "ecr_name" {
  description = "ECR repo name"
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-_/]*$", var.ecr_name))
    error_message = "The ECR repo name must start with a lowercase letter and contain only lowercase letters, numbers, hyphens, underscores, and forward slashes."
  }
}

variable "scan_on_push" {
  description = "Enable automatic image scanning on push"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Resources tags"
  type        = map(string)
  default     = {}
}