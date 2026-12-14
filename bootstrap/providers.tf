provider "aws" {
  region  = var.region
  profile = "portfolio"

  default_tags {
    tags = {
      Project   = "eks-jobs-platform",
      Owner     = "vinicius",
      ManagedBy = "terraform"
    }
  }
}