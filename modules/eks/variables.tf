variable "cluster_name"    { type = string }
variable "cluster_version" { type = string }
variable "instance_type"   { type = string }
variable "desired_size"    { type = number }
variable "min_size"        { type = number }
variable "max_size"        { type = number }

variable "node_subnet_ids" {
  type        = list(string)
  description = "Subnets for EKS managed node group (usually private)"
}

variable "public_subnet_ids"  { type = list(string) }
variable "private_subnet_ids" { type = list(string) }