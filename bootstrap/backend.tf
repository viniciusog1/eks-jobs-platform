terraform {
  backend "s3" {
    key          = "bootstrap/terraform.tfstate" # caminho do state dentro do bucket
    region       = "us-east-1"
    profile      = "portfolio"
    use_lockfile = true
    encrypt      = true
  }
}
