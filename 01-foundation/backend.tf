# Bootstrap backend configuration
# Stage 1: Use local backend to create S3 bucket
# Stage 2: Migrate to S3 backend after bucket creation

terraform {
  backend "local" {
    path = "terraform.tfstate"
  }
}

# Uncomment after S3 bucket is created and run: terraform init -migrate-state
# terraform {
#   backend "s3" {
#     bucket       = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
#     key          = "01-foundation/terraform.tfstate"
#     region       = "us-west-2"
#     encrypt      = true
#     use_lockfile = true
#   }
# }


