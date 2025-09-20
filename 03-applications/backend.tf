# S3 backend using foundation layer bucket
terraform {
  backend "s3" {
    bucket         = "super-tf-state-bucket-nomad-goit-lesson-5-vlad-2025"
    key            = "03-applications/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
    use_lockfile   = true
  }
}


