output "schema" {
  description = "Schema do ambiente."
  value       = var.environment
}

output "app_username" {
  description = "Role da aplicacao no banco."
  value       = local.credentials.app.username
}

output "auth_username" {
  description = "Role somente leitura da Function de autenticacao."
  value       = local.credentials.auth.username
}

output "app_secret_arn" {
  description = "Segredo com a credencial da aplicacao."
  value       = aws_secretsmanager_secret.credential["app"].arn
}

output "app_secret_name" {
  description = "Nome do segredo da aplicacao, lido pelo External Secrets Operator."
  value       = aws_secretsmanager_secret.credential["app"].name
}

output "auth_secret_arn" {
  description = "Segredo com a credencial da Function de autenticacao."
  value       = aws_secretsmanager_secret.credential["auth"].arn
}

output "auth_secret_name" {
  description = "Nome do segredo da Function de autenticacao."
  value       = aws_secretsmanager_secret.credential["auth"].name
}

output "provisioner_role_arn" {
  description = "Role IRSA do Job de provisionamento."
  value       = aws_iam_role.provisioner.arn
}
