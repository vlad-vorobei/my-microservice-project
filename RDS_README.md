# RDS Module - Simple Usage Examples

This document shows how to use the RDS module in Terraform configurations.

## Module Location
```
03-applications/modules/rds/
```

## Basic Examples

### 1. Simple PostgreSQL Database
```hcl
module "postgres_db" {
  source = "./modules/rds"

  # Required settings
  use_aurora     = false
  name_prefix    = "myapp"
  
  engine         = "postgres"
  engine_version = "15.4"
  instance_class = "db.t3.micro"
  
  db_name        = "myappdb"
  username       = "admin"
  password       = "mySecurePassword123!"
  
  # Network settings
  vpc_id         = "vpc-12345678"
  subnet_ids     = ["subnet-12345", "subnet-67890"]
  
  # Security - allow access from VPC
  allowed_cidr_blocks = ["10.0.0.0/16"]
  
  tags = {
    Environment = "development"
    Project     = "myapp"
  }
}
```

### 2. Simple MySQL Database
```hcl
module "mysql_db" {
  source = "./modules/rds"

  # Required settings
  use_aurora     = false
  name_prefix    = "myapp-mysql"
  
  engine         = "mysql"
  engine_version = "8.0.35"
  instance_class = "db.t3.micro"
  
  db_name        = "myappdb"
  username       = "admin"
  password       = "mySecurePassword123!"
  
  # Network settings
  vpc_id         = "vpc-12345678"
  subnet_ids     = ["subnet-12345", "subnet-67890"]
  
  # Security - allow access from VPC
  allowed_cidr_blocks = ["10.0.0.0/16"]
  
  tags = {
    Environment = "development"
    Project     = "myapp"
  }
}
```

### 3. Aurora PostgreSQL Cluster
```hcl
module "aurora_db" {
  source = "./modules/rds"

  # Aurora settings
  use_aurora     = true
  name_prefix    = "myapp-aurora"
  
  engine         = "postgres"
  engine_version = "15.4"
  instance_class = "db.r6g.large"
  
  db_name        = "myappdb"
  username       = "admin"
  password       = "mySecurePassword123!"
  
  # Network settings
  vpc_id         = "vpc-12345678"
  subnet_ids     = ["subnet-12345", "subnet-67890"]
  
  # Security - allow access from VPC
  allowed_cidr_blocks = ["10.0.0.0/16"]
  
  # Aurora specific
  aurora_cluster_instances = 2
  multi_az                = true
  
  tags = {
    Environment = "production"
    Project     = "myapp"
  }
}
```

### 4. Using with Data Sources (Real Project Example)
```hcl
# Get VPC info from foundation layer
data "terraform_remote_state" "foundation" {
  backend = "s3"
  config = {
    bucket = "my-terraform-state-bucket"
    key    = "01-foundation/terraform.tfstate"
    region = "us-west-2"
  }
}

module "app_database" {
  source = "./modules/rds"

  use_aurora     = false
  name_prefix    = "myapp-prod"
  
  engine         = "postgres"
  engine_version = "15.4"
  instance_class = "db.t3.small"
  
  db_name        = "production_db"
  username       = "app_user"
  password       = var.db_password  # Use variable for security
  
  # Use outputs from foundation layer
  vpc_id         = data.terraform_remote_state.foundation.outputs.vpc_id
  subnet_ids     = data.terraform_remote_state.foundation.outputs.private_subnet_ids
  
  # Allow access from VPC
  allowed_cidr_blocks = [data.terraform_remote_state.foundation.outputs.vpc_cidr_block]
  
  # Production settings
  allocated_storage       = 100
  backup_retention_period = 7
  deletion_protection     = true
  
  tags = {
    Environment = "production"
    Project     = "myapp"
    Backup      = "critical"
  }
}
```

### 5. Conditional Database Creation
```hcl
variable "create_database" {
  description = "Whether to create database"
  type        = bool
  default     = false
}

module "optional_database" {
  count  = var.create_database ? 1 : 0
  source = "./modules/rds"

  use_aurora     = false
  name_prefix    = "optional-db"
  
  engine         = "postgres"
  engine_version = "15.4"
  instance_class = "db.t3.micro"
  
  db_name        = "optionaldb"
  username       = "admin"
  password       = "password123"
  
  vpc_id         = var.vpc_id
  subnet_ids     = var.private_subnet_ids
  
  allowed_cidr_blocks = [var.vpc_cidr]
}
```

## Getting Database Connection Info

### Outputs
```hcl
# Get database endpoint
output "database_endpoint" {
  description = "Database connection endpoint"
  value       = module.postgres_db.endpoint
}

output "database_port" {
  description = "Database port"
  value       = module.postgres_db.port
}

output "database_name" {
  description = "Database name"
  value       = module.postgres_db.database_name
}

# For conditional database
output "optional_db_endpoint" {
  description = "Optional database endpoint"
  value       = var.create_database ? module.optional_database[0].endpoint : null
}
```

### Using Outputs
```bash
# Get connection info
terraform output database_endpoint
terraform output database_port

# Connect to database
psql -h $(terraform output -raw database_endpoint) -U admin -d myappdb
mysql -h $(terraform output -raw database_endpoint) -u admin -p myappdb
```

## 🔧 Required Variables

| Variable | Description | Example |
|----------|-------------|---------|
| `use_aurora` | Aurora (true) or RDS (false) | `false` |
| `name_prefix` | Name prefix for resources | `"myapp"` |
| `engine` | Database engine | `"postgres"` or `"mysql"` |
| `engine_version` | Database version | `"15.4"` or `"8.0.35"` |
| `instance_class` | Instance size | `"db.t3.micro"` |
| `db_name` | Database name | `"myappdb"` |
| `username` | Admin username | `"admin"` |
| `password` | Admin password | `"mySecurePassword123!"` |
| `vpc_id` | VPC ID | `"vpc-12345678"` |
| `subnet_ids` | Private subnet IDs | `["subnet-1", "subnet-2"]` |

## Instance Size Guide

| Instance Class | Monthly Cost* | Use Case |
|----------------|---------------|----------|
| `db.t3.micro` | ~$13 | Learning, testing |
| `db.t3.small` | ~$26 | Small apps |
| `db.t3.medium` | ~$52 | Medium apps |
| `db.r6g.large` | ~$122 | Production Aurora |

*Approximate costs in US East, may vary by region

## Security Best Practices

1. **Use Variables for Passwords:**
   ```hcl
   password = var.db_password  # Don't hardcode passwords
   ```

2. **Private Subnets Only:**
   ```hcl
   subnet_ids = var.private_subnet_ids  # Never use public subnets
   ```

3. **Restrict Access:**
   ```hcl
   allowed_cidr_blocks = ["10.0.0.0/16"]  # Only allow VPC access
   ```

4. **Enable Encryption:**
   ```hcl
   storage_encrypted = true  # Enabled by default
   ```

## Quick Start Commands

```bash
# Deploy with database
./deploy.sh --with-database --postgres

# Deploy with Aurora
./deploy.sh --with-database --aurora --postgres

# Deploy with MySQL
./deploy.sh --with-database --mysql
```

## What Gets Created Automatically

- ✅ **Database** (Aurora or RDS)
- ✅ **DB Subnet Group** (in private subnets)
- ✅ **Security Group** (with proper access rules)
- ✅ **Parameter Group** (with optimized settings)
- ✅ **Backup Configuration**
- ✅ **Monitoring** (Performance Insights enabled)

