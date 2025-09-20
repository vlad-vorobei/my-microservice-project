# Local values for common configurations
locals {
  # Determine the port based on engine if not specified
  default_ports = {
    mysql    = 3306
    postgres = 5432
    mariadb  = 3306
  }
  
  db_port = var.port != null ? var.port : lookup(local.default_ports, var.engine, 3306)
  
  # Parameter group family mapping if not specified
  default_families = {
    mysql    = "mysql8.0"
    postgres = "postgres15"
    mariadb  = "mariadb10.6"
  }
  
  parameter_family = var.parameter_group_family != null ? var.parameter_group_family : lookup(local.default_families, var.engine, "mysql8.0")
  
  # Common tags
  common_tags = merge(var.tags, {
    ManagedBy = "terraform"
    Module    = "rds"
  })
  
  # Final snapshot identifier
  final_snapshot_id = var.final_snapshot_identifier != null ? var.final_snapshot_identifier : "${var.name_prefix}-final-snapshot-${formatdate("YYYY-MM-DD-hhmm", timestamp())}"
}

# DB Subnet Group (common for both Aurora and RDS)
resource "aws_db_subnet_group" "main" {
  name       = "${var.name_prefix}-subnet-group"
  subnet_ids = var.subnet_ids

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-subnet-group"
  })
}

# Security Group (common for both Aurora and RDS)
resource "aws_security_group" "main" {
  name        = "${var.name_prefix}-sg"
  description = "Security group for ${var.name_prefix} database"
  vpc_id      = var.vpc_id

  # Ingress rules for CIDR blocks
  dynamic "ingress" {
    for_each = length(var.allowed_cidr_blocks) > 0 ? [1] : []
    content {
      from_port   = local.db_port
      to_port     = local.db_port
      protocol    = "tcp"
      cidr_blocks = var.allowed_cidr_blocks
    }
  }

  # Ingress rules for security groups
  dynamic "ingress" {
    for_each = length(var.allowed_security_group_ids) > 0 ? [1] : []
    content {
      from_port       = local.db_port
      to_port         = local.db_port
      protocol        = "tcp"
      security_groups = var.allowed_security_group_ids
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-sg"
  })
}

# Parameter Group for Aurora
resource "aws_rds_cluster_parameter_group" "aurora" {
  count  = var.use_aurora ? 1 : 0
  family = local.parameter_family
  name   = "${var.name_prefix}-aurora-cluster-params"

  # Basic parameters for PostgreSQL
  dynamic "parameter" {
    for_each = var.engine == "postgres" ? [
      { name = "log_statement", value = "all", apply_method = "immediate" },
      { name = "max_connections", value = "200", apply_method = "pending-reboot" },
      { name = "work_mem", value = "4096", apply_method = "immediate" }
    ] : []
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  # Basic parameters for MySQL
  dynamic "parameter" {
    for_each = var.engine == "mysql" ? [
      { name = "general_log", value = "1" },
      { name = "max_connections", value = "200" },
      { name = "innodb_buffer_pool_size", value = "{DBInstanceClassMemory*3/4}" }
    ] : []
    content {
      name  = parameter.value.name
      value = parameter.value.value
    }
  }

  # Custom parameters
  dynamic "parameter" {
    for_each = var.custom_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = try(parameter.value.apply_method, "immediate")
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-aurora-cluster-params"
  })
}

# Parameter Group for standard RDS
resource "aws_db_parameter_group" "rds" {
  count  = var.use_aurora ? 0 : 1
  family = local.parameter_family
  name   = "${var.name_prefix}-rds-params"

  # Basic parameters for PostgreSQL
  dynamic "parameter" {
    for_each = var.engine == "postgres" ? [
      { name = "log_statement", value = "all", apply_method = "immediate" },
      { name = "max_connections", value = "200", apply_method = "pending-reboot" },
      { name = "work_mem", value = "4096", apply_method = "immediate" }
    ] : []
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = parameter.value.apply_method
    }
  }

  # Basic parameters for MySQL
  dynamic "parameter" {
    for_each = var.engine == "mysql" ? [
      { name = "general_log", value = "1" },
      { name = "max_connections", value = "200" },
      { name = "innodb_buffer_pool_size", value = "{DBInstanceClassMemory*3/4}" }
    ] : []
    content {
      name  = parameter.value.name
      value = parameter.value.value
    }
  }

  # Custom parameters
  dynamic "parameter" {
    for_each = var.custom_parameters
    content {
      name         = parameter.value.name
      value        = parameter.value.value
      apply_method = try(parameter.value.apply_method, "immediate")
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-rds-params"
  })
}

# Aurora Cluster
resource "aws_rds_cluster" "aurora" {
  count = var.use_aurora ? 1 : 0

  cluster_identifier     = "${var.name_prefix}-aurora-cluster"
  engine                = var.engine
  engine_version        = var.engine_version
  database_name         = var.db_name
  master_username       = var.username
  master_password       = var.password
  port                  = local.db_port
  
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.main.id]
  
  db_cluster_parameter_group_name = var.use_aurora ? aws_rds_cluster_parameter_group.aurora[0].name : null
  
  backup_retention_period = var.backup_retention_period
  preferred_backup_window = var.backup_window
  preferred_maintenance_window = var.maintenance_window
  
  storage_encrypted = var.storage_encrypted
  kms_key_id       = var.kms_key_id
  
  deletion_protection     = var.deletion_protection
  skip_final_snapshot    = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : local.final_snapshot_id
  
  # Serverless configuration
  dynamic "serverlessv2_scaling_configuration" {
    for_each = var.aurora_serverless_v2 ? [1] : []
    content {
      max_capacity = var.aurora_max_capacity
      min_capacity = var.aurora_min_capacity
    }
  }

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-aurora-cluster"
  })
}

# Aurora Cluster Instances
resource "aws_rds_cluster_instance" "aurora_instances" {
  count = var.use_aurora && !var.aurora_serverless ? var.aurora_cluster_instances : 0

  identifier         = "${var.name_prefix}-aurora-${count.index + 1}"
  cluster_identifier = aws_rds_cluster.aurora[0].id
  instance_class     = var.instance_class
  engine             = aws_rds_cluster.aurora[0].engine
  engine_version     = aws_rds_cluster.aurora[0].engine_version

  performance_insights_enabled = true
  monitoring_interval         = 0

  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-aurora-${count.index + 1}"
  })
}

# Standard RDS Instance
resource "aws_db_instance" "rds" {
  count = var.use_aurora ? 0 : 1

  identifier = "${var.name_prefix}-rds"
  
  engine         = var.engine
  engine_version = var.engine_version
  instance_class = var.instance_class
  
  allocated_storage     = var.allocated_storage
  max_allocated_storage = var.max_allocated_storage
  storage_type         = var.storage_type
  storage_encrypted    = var.storage_encrypted
  kms_key_id          = var.kms_key_id
  
  db_name  = var.db_name
  username = var.username
  password = var.password
  port     = local.db_port
  
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.main.id]
  parameter_group_name   = aws_db_parameter_group.rds[0].name
  
  multi_az = var.multi_az
  
  backup_retention_period = var.backup_retention_period
  backup_window          = var.backup_window
  maintenance_window     = var.maintenance_window
  
  deletion_protection   = var.deletion_protection
  skip_final_snapshot  = var.skip_final_snapshot
  final_snapshot_identifier = var.skip_final_snapshot ? null : local.final_snapshot_id
  
  performance_insights_enabled = true
  monitoring_interval         = 0
  
  tags = merge(local.common_tags, {
    Name = "${var.name_prefix}-rds"
  })
}
