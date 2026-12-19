variable "environment" {
  description = "Ambiente isolado; da nome ao schema, ao namespace e aos segredos."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]{1,30}$", var.environment))
    error_message = "O ambiente deve ser um identificador PostgreSQL simples em minusculas."
  }
}

variable "name" {
  description = "Prefixo dos recursos e dos segredos."
  type        = string
}

variable "db_address" {
  description = "Endereco privado da instancia RDS."
  type        = string
}

variable "db_port" {
  description = "Porta do PostgreSQL."
  type        = number
}

variable "db_name" {
  description = "Database compartilhado pelos schemas."
  type        = string
}

variable "master_secret_arn" {
  description = "Segredo da senha mestre, lido somente pelo Job de provisionamento."
  type        = string
}

variable "oidc_provider_arn" {
  description = "Provedor OIDC do cluster EKS."
  type        = string
}

variable "oidc_issuer_url" {
  description = "Issuer OIDC do cluster EKS."
  type        = string
}

variable "credentials_version" {
  description = "Versao das credenciais; incrementar gera e grava novas senhas, aplicadas no banco pelo Job seguinte."
  type        = number
}
