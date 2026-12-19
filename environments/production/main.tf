data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "terraform_remote_state" "database" {
  backend = "s3"

  config = {
    bucket = var.state_bucket
    key    = "infra-db/shared/terraform.tfstate"
    region = var.aws_region
  }
}

module "database" {
  source = "../../modules/db-environment"

  environment         = "production"
  name                = var.name
  db_address          = data.terraform_remote_state.database.outputs.db_address
  db_port             = data.terraform_remote_state.database.outputs.db_port
  db_name             = data.terraform_remote_state.database.outputs.db_name
  master_secret_arn   = data.terraform_remote_state.database.outputs.master_secret_arn
  oidc_provider_arn   = data.terraform_remote_state.database.outputs.oidc_provider_arn
  oidc_issuer_url     = data.terraform_remote_state.database.outputs.oidc_issuer_url
  credentials_version = var.credentials_version
}
