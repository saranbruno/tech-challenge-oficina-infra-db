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

output "cluster_name" {
  description = "Cluster EKS em que o Job de provisionamento e executado."
  value       = data.terraform_remote_state.database.outputs.cluster_name
}

output "db_address" {
  description = "Endereco privado da instancia RDS."
  value       = data.terraform_remote_state.database.outputs.db_address
}

output "db_port" {
  description = "Porta do PostgreSQL."
  value       = data.terraform_remote_state.database.outputs.db_port
}

output "db_name" {
  description = "Database compartilhado pelos schemas."
  value       = data.terraform_remote_state.database.outputs.db_name
}

output "master_secret_arn" {
  description = "Segredo da senha mestre."
  value       = data.terraform_remote_state.database.outputs.master_secret_arn
}

output "schema" {
  description = "Schema do ambiente."
  value       = module.database.schema
}

output "app_username" {
  description = "Role da aplicacao no banco."
  value       = module.database.app_username
}

output "auth_username" {
  description = "Role somente leitura da Function de autenticacao."
  value       = module.database.auth_username
}

output "app_secret_arn" {
  description = "Segredo com a credencial da aplicacao."
  value       = module.database.app_secret_arn
}

output "app_secret_name" {
  description = "Nome do segredo da aplicacao."
  value       = module.database.app_secret_name
}

output "auth_secret_arn" {
  description = "Segredo com a credencial da Function de autenticacao."
  value       = module.database.auth_secret_arn
}

output "auth_secret_name" {
  description = "Nome do segredo da Function de autenticacao."
  value       = module.database.auth_secret_name
}

output "provisioner_role_arn" {
  description = "Role IRSA do Job de provisionamento."
  value       = module.database.provisioner_role_arn
}
