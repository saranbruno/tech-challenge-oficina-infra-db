output "instance_identifier" {
  description = "Identificador da instancia RDS."
  value       = aws_db_instance.this.identifier
}

output "address" {
  description = "Endereco privado da instancia."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Porta do PostgreSQL."
  value       = aws_db_instance.this.port
}

output "database_name" {
  description = "Database criado com a instancia."
  value       = aws_db_instance.this.db_name
}

output "engine_version" {
  description = "Versao do PostgreSQL em execucao."
  value       = aws_db_instance.this.engine_version_actual
}

output "master_secret_arn" {
  description = "ARN do segredo da senha mestre, gerenciado pelo RDS."
  value       = aws_db_instance.this.master_user_secret[0].secret_arn
}

output "security_group_id" {
  description = "Security Group da instancia."
  value       = aws_security_group.this.id
}
