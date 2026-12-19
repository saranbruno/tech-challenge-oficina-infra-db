variable "aws_region" {
  description = "Regiao AWS do stack."
  type        = string
  default     = "us-east-2"
}

variable "state_bucket" {
  description = "Bucket do state remoto, usado para ler as saidas do stack compartilhado do infra-k8s."
  type        = string
}

variable "name" {
  description = "Identificador da instancia RDS."
  type        = string
  default     = "tc-oficina"
}

variable "engine_version" {
  description = "Versao do PostgreSQL, na mesma versao principal usada localmente."
  type        = string
  default     = "18.7"
}

variable "instance_class" {
  description = "Classe da instancia RDS."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Armazenamento gp3 em GiB."
  type        = number
  default     = 20
}

variable "backup_retention_period" {
  description = "Dias de retencao dos backups automaticos."
  type        = number
  default     = 1
}

variable "database_name" {
  description = "Database compartilhado pelos schemas dos ambientes."
  type        = string
  default     = "oficina"
}

variable "master_username" {
  description = "Usuario mestre da instancia."
  type        = string
  default     = "oficina_admin"
}

variable "slow_query_threshold_ms" {
  description = "Duracao a partir da qual a consulta e registrada no log."
  type        = number
  default     = 500
}

variable "log_retention_days" {
  description = "Retencao do log do PostgreSQL no CloudWatch Logs."
  type        = number
  default     = 7
}
