output "s3_bucket_name" {
  description = "S3 bucket name for terraform state"
  value       = module.s3_backend.bucket_name
}

output "dynamodb_table_name" {
  description = "DynamoDB table name for locks"
  value       = module.s3_backend.dynamodb_table_name
}

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "internet_gateway_id" {
  description = "ID Internet Gateway"
  value       = module.vpc.internet_gateway_id
}

output "nat_gateway_ids" {
  description = "ID NAT Gateway"
  value       = module.vpc.nat_gateway_ids
}
