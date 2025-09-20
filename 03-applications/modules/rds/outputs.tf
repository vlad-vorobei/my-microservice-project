# Common outputs
output "db_subnet_group_name" {
  description = "Name of the DB subnet group"
  value       = aws_db_subnet_group.main.name
}

output "security_group_id" {
  description = "ID of the database security group"
  value       = aws_security_group.main.id
}

output "port" {
  description = "Database port"
  value       = local.db_port
}

# Aurora-specific outputs
output "aurora_cluster_id" {
  description = "ID of the Aurora cluster"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].id : null
}

output "aurora_cluster_endpoint" {
  description = "Aurora cluster endpoint"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].endpoint : null
}

output "aurora_cluster_reader_endpoint" {
  description = "Aurora cluster reader endpoint"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].reader_endpoint : null
}

output "aurora_cluster_arn" {
  description = "ARN of the Aurora cluster"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].arn : null
}

output "aurora_cluster_resource_id" {
  description = "Resource ID of the Aurora cluster"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].cluster_resource_id : null
}

output "aurora_cluster_members" {
  description = "List of Aurora cluster members"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].cluster_members : null
}

output "aurora_instance_endpoints" {
  description = "List of Aurora instance endpoints"
  value       = var.use_aurora && !var.aurora_serverless ? aws_rds_cluster_instance.aurora_instances[*].endpoint : null
}

output "aurora_instance_ids" {
  description = "List of Aurora instance IDs"
  value       = var.use_aurora && !var.aurora_serverless ? aws_rds_cluster_instance.aurora_instances[*].id : null
}

# RDS-specific outputs
output "rds_instance_id" {
  description = "ID of the RDS instance"
  value       = var.use_aurora ? null : aws_db_instance.rds[0].id
}

output "rds_instance_endpoint" {
  description = "RDS instance endpoint"
  value       = var.use_aurora ? null : aws_db_instance.rds[0].endpoint
}

output "rds_instance_address" {
  description = "RDS instance address"
  value       = var.use_aurora ? null : aws_db_instance.rds[0].address
}

output "rds_instance_arn" {
  description = "ARN of the RDS instance"
  value       = var.use_aurora ? null : aws_db_instance.rds[0].arn
}

output "rds_instance_resource_id" {
  description = "Resource ID of the RDS instance"
  value       = var.use_aurora ? null : aws_db_instance.rds[0].resource_id
}

# Universal outputs (work for both Aurora and RDS)
output "endpoint" {
  description = "Database endpoint (Aurora cluster endpoint or RDS instance endpoint)"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].endpoint : aws_db_instance.rds[0].endpoint
}

output "database_name" {
  description = "Name of the database"
  value       = var.db_name
}

output "username" {
  description = "Master username"
  value       = var.username
  sensitive   = true
}

output "engine" {
  description = "Database engine"
  value       = var.engine
}

output "engine_version" {
  description = "Database engine version"
  value       = var.use_aurora ? aws_rds_cluster.aurora[0].engine_version : aws_db_instance.rds[0].engine_version
}

# Parameter group outputs
output "parameter_group_name" {
  description = "Name of the parameter group"
  value       = var.use_aurora ? aws_rds_cluster_parameter_group.aurora[0].name : aws_db_parameter_group.rds[0].name
}

# Connection string helper
output "connection_string" {
  description = "Database connection string template"
  value = var.engine == "postgres" ? (
    "postgresql://${var.username}:${var.password}@${var.use_aurora ? aws_rds_cluster.aurora[0].endpoint : aws_db_instance.rds[0].endpoint}:${local.db_port}/${var.db_name}"
  ) : var.engine == "mysql" ? (
    "mysql://${var.username}:${var.password}@${var.use_aurora ? aws_rds_cluster.aurora[0].endpoint : aws_db_instance.rds[0].endpoint}:${local.db_port}/${var.db_name}"
  ) : null
  sensitive = true
}
