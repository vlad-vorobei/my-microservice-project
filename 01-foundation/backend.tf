# Local backend for initial deployment
terraform {
  backend "local" {
    path = "terraform.tfstate"
  }
}


