# S3 backend - will be configured after S3 bucket is created
terraform {
  backend "s3" {
    bucket       = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    key          = "01-foundation/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}


