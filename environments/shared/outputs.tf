output "account_id" {
  description = "Conta AWS em que o stack e aplicado."
  value       = data.aws_caller_identity.current.account_id
}

output "region" {
  description = "Regiao AWS em que o stack e aplicado."
  value       = data.aws_region.current.region
}

output "caller_arn" {
  description = "Identidade usada pelo pipeline, comprovando a autenticacao OIDC."
  value       = data.aws_caller_identity.current.arn
}

output "db_instance_identifier" {
  description = "Identificador da instancia RDS."
  value       = module.postgresql.instance_identifier
}

output "db_address" {
  description = "Endereco privado da instancia."
  value       = module.postgresql.address
}

output "db_port" {
  description = "Porta do PostgreSQL."
  value       = module.postgresql.port
}

output "db_name" {
  description = "Database compartilhado pelos schemas dos ambientes."
  value       = module.postgresql.database_name
}

output "db_engine_version" {
  description = "Versao do PostgreSQL em execucao."
  value       = module.postgresql.engine_version
}

output "master_secret_arn" {
  description = "ARN do segredo da senha mestre, gerenciado pelo RDS."
  value       = module.postgresql.master_secret_arn
}

output "db_security_group_id" {
  description = "Security Group da instancia."
  value       = module.postgresql.security_group_id
}

output "cluster_name" {
  description = "Cluster EKS em que o Job de provisionamento e executado."
  value       = data.terraform_remote_state.platform.outputs.cluster_name
}

output "oidc_provider_arn" {
  description = "Provedor OIDC do cluster, usado pelas roles IRSA do Job de provisionamento."
  value       = data.terraform_remote_state.platform.outputs.oidc_provider_arn
}

output "oidc_issuer_url" {
  description = "Issuer OIDC do cluster."
  value       = data.terraform_remote_state.platform.outputs.oidc_issuer_url
}
