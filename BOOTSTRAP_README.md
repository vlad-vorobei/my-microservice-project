# Bootstrap Process for S3 Backend

## The Problem

When using Terraform with S3 backend, we have a **chicken-and-egg problem**:
- We need S3 bucket to store Terraform state
- But we need Terraform to create the S3 bucket
- Can't use S3 backend until S3 bucket exists

## The Solution: Two-Stage Bootstrap

### Stage 1: Local Backend (Create S3)
1. Use `local` backend in foundation layer
2. Deploy foundation resources (creates S3 bucket)
3. State stored locally in `terraform.tfstate`

### Stage 2: Migrate to S3 Backend
1. Update backend configuration to use S3
2. Migrate state from local to S3
3. All future operations use S3 backend

## How to Use

### Option 1: Automatic Bootstrap
```bash
# First time deployment
./deploy.sh --bootstrap

# Then deploy normally
./deploy.sh --with-monitoring
```

### Option 2: Manual Bootstrap
```bash
# Run bootstrap script directly
./bootstrap.sh

# Then deploy
./deploy.sh --skip foundation
```

### Option 3: Step by Step
```bash
# 1. Deploy foundation with local backend
cd 01-foundation
terraform init
terraform apply

# 2. Update backend.tf to use S3
# 3. Migrate state
terraform init -migrate-state

# 4. Deploy other layers
cd ..
./deploy.sh --skip foundation
```

## What the Bootstrap Does

1. **Checks current backend**: Local or S3?
2. **Deploys foundation**: Creates S3 bucket and DynamoDB table
3. **Updates configuration**: Switches to S3 backend
4. **Migrates state**: Moves state from local to S3
5. **Verifies**: Confirms state is in S3

## Files Involved

- `01-foundation/backend.tf` - Backend configuration
- `bootstrap.sh` - Automated bootstrap script
- `deploy.sh --bootstrap` - Bootstrap mode in main script

## For Junior DevOps

This is a **common pattern** in infrastructure:
- **Bootstrap problem**: Need resource A to create resource B, but need B to store info about A
- **Solution**: Start simple (local), then upgrade (cloud)
- **Best practice**: Automate the migration process

## Troubleshooting

### State file not in S3?
```bash
aws s3 ls s3://super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025/01-foundation/
```

### Migration failed?
```bash
cd 01-foundation
terraform init -migrate-state -force-copy
```

### Start over?
```bash
# Delete local state and S3 bucket, then bootstrap again
rm terraform.tfstate*
aws s3 rb s3://super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025 --force
./bootstrap.sh
```

This approach ensures **reliable, repeatable infrastructure setup** even for complex state management scenarios.
