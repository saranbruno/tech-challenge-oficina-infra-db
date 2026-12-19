data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "terraform_remote_state" "platform" {
  backend = "s3"

  config = {
    bucket = var.state_bucket
    key    = "infra-k8s/shared/terraform.tfstate"
    region = var.aws_region
  }
}

module "postgresql" {
  source = "../../modules/rds-postgresql"

  name       = var.name
  vpc_id     = data.terraform_remote_state.platform.outputs.vpc_id
  subnet_ids = data.terraform_remote_state.platform.outputs.private_subnet_ids

  allowed_security_group_ids = {
    eks    = data.terraform_remote_state.platform.outputs.cluster_security_group_id
    lambda = data.terraform_remote_state.platform.outputs.lambda_security_group_id
  }

  engine_version          = var.engine_version
  instance_class          = var.instance_class
  allocated_storage       = var.allocated_storage
  backup_retention_period = var.backup_retention_period
  database_name           = var.database_name
  master_username         = var.master_username
  slow_query_threshold_ms = var.slow_query_threshold_ms
  log_retention_days      = var.log_retention_days
}
