terraform {
  backend "s3" {
    bucket         = "super-tf-state-bucket-nomad-goit-lesson-5"
    key            = "lesson-5/terraform.tfstate"
    region         = "us-west-2"
    dynamodb_table = "terraform-locks"
    encrypt        = true
  }
}