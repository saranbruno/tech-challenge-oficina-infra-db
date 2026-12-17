provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project    = "tech-challenge-oficina"
      Repository = "tech-challenge-oficina-infra-db"
      Stack      = "production"
      ManagedBy  = "terraform"
    }
  }
}
