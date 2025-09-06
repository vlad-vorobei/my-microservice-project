output "repository_url" {
  description = "URL ECR repo"
  value       = aws_ecr_repository.main.repository_url
}

output "repository_arn" {
  description = "ARN ECR repo"
  value       = aws_ecr_repository.main.arn
}

output "repository_name" {
  description = "ECR repo name"
  value       = aws_ecr_repository.main.name
}

output "registry_id" {
  description = "Registry ID"
  value       = aws_ecr_repository.main.registry_id
}