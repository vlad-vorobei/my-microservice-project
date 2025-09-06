variable "bucket_name" {
  description = "S3 bucket name for saving tfstate"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9][a-z0-9-]*[a-z0-9]$", var.bucket_name))
    error_message = "Bucket name must Publish only lowercase letters, numbers, and hyphens."
  }
}

variable "table_name" {
  description = "DynamoDB table name for terraform locks"
  type        = string
  default     = "terraform-locks"
}

variable "tags" {
  description = "Resources tags"
  type        = map(string)
  default     = {}
}