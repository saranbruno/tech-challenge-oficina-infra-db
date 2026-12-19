variable "name" {
  description = "Identificador da instancia e prefixo dos recursos associados."
  type        = string
}

variable "vpc_id" {
  description = "VPC em que a instancia e criada."
  type        = string
}

variable "subnet_ids" {
  description = "Subnets privadas do DB subnet group, em pelo menos duas zonas."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "O DB subnet group exige subnets em pelo menos duas zonas."
  }
}

variable "allowed_security_group_ids" {
  description = "Security Groups autorizados a conectar na porta do banco, indexados por um nome estavel."
  type        = map(string)
}

variable "engine_version" {
  description = "Versao do PostgreSQL."
  type        = string
}

variable "instance_class" {
  description = "Classe da instancia."
  type        = string
}

variable "allocated_storage" {
  description = "Armazenamento gp3 em GiB."
  type        = number
}

variable "backup_retention_period" {
  description = "Dias de retencao dos backups automaticos."
  type        = number

  validation {
    condition     = var.backup_retention_period >= 1
    error_message = "Os backups automaticos devem ficar habilitados."
  }
}

variable "database_name" {
  description = "Database criado com a instancia."
  type        = string
}

variable "master_username" {
  description = "Usuario mestre; a senha e gerada e guardada pelo RDS no Secrets Manager."
  type        = string
}

variable "slow_query_threshold_ms" {
  description = "Duracao a partir da qual a consulta e registrada no log."
  type        = number
}

variable "log_retention_days" {
  description = "Retencao do log do PostgreSQL no CloudWatch Logs."
  type        = number
}
