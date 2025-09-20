#!/bin/bash

# Bootstrap script for Terraform S3 backend setup
# This solves the chicken-and-egg problem of needing S3 to store state

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
S3_BUCKET="super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
DYNAMODB_TABLE="terraform-locks"
AWS_REGION="us-west-2"

print_step() {
    echo -e "\n${BLUE}🔧 $1${NC}"
    echo "--------------------------------"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_step "Bootstrap: Setting up Terraform S3 Backend"

# Stage 1: Deploy with local backend to create S3 bucket
print_step "Stage 1: Creating S3 bucket with local backend"

cd 01-foundation

# Ensure we're using local backend
if grep -q 'backend "s3"' backend.tf; then
    print_warning "Found S3 backend configuration. Switching to local backend for bootstrap..."
    
    # Comment out S3 backend, uncomment local backend
    sed -i 's/^terraform {$/# terraform {/' backend.tf
    sed -i 's/^  backend "s3" {$/# backend "s3" {/' backend.tf
    sed -i 's/^    bucket/# bucket/' backend.tf
    sed -i 's/^    key/# key/' backend.tf
    sed -i 's/^    region/# region/' backend.tf
    sed -i 's/^    encrypt/# encrypt/' backend.tf
    sed -i 's/^    use_lockfile/# use_lockfile/' backend.tf
    sed -i 's/^  }$/# }/' backend.tf
    sed -i 's/^}$/# }/' backend.tf
    
    # Uncomment local backend
    sed -i 's/^# terraform {$/terraform {/' backend.tf
    sed -i 's/^#   backend "local" {$/  backend "local" {/' backend.tf
    sed -i 's/^#     path = "terraform.tfstate"$/    path = "terraform.tfstate"/' backend.tf
    sed -i 's/^# }$/}/' backend.tf
fi

# Initialize with local backend
echo "Initializing Terraform with local backend..."
terraform init

# Deploy foundation resources
echo "Deploying foundation resources..."
terraform plan -out=tfplan
terraform apply tfplan

print_success "S3 bucket and DynamoDB table created!"

# Stage 2: Migrate to S3 backend
print_step "Stage 2: Migrating to S3 backend"

# Switch to S3 backend configuration
echo "Updating backend configuration to use S3..."

cat > backend.tf << 'EOF'
# S3 backend configuration (migrated from local)
terraform {
  backend "s3" {
    bucket       = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    key          = "01-foundation/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
EOF

# Migrate state to S3
echo "Migrating state from local to S3..."
terraform init -migrate-state -force-copy

print_success "State migrated to S3 backend!"

# Verify S3 state
echo "Verifying state in S3..."
aws s3 ls s3://$S3_BUCKET/01-foundation/ || print_error "State file not found in S3"

cd ..

print_step "Bootstrap Complete!"
print_success "Foundation layer is now using S3 backend"
print_success "Other layers can now reference foundation state from S3"

echo -e "\n${GREEN}🎉 Bootstrap successful!${NC}"
echo -e "${BLUE}Next steps:${NC}"
echo "1. Deploy other layers: ./deploy.sh --skip foundation"
echo "2. Or deploy everything: ./deploy.sh"
