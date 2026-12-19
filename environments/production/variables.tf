variable "aws_region" {
  description = "Regiao AWS do stack."
  type        = string
  default     = "us-east-2"
}

variable "state_bucket" {
  description = "Bucket do state remoto, usado para ler as saidas do stack compartilhado."
  type        = string
}

variable "name" {
  description = "Prefixo dos recursos e dos segredos."
  type        = string
  default     = "tc-oficina"
}

variable "credentials_version" {
  description = "Versao das credenciais do ambiente; incrementar gera novas senhas."
  type        = number
  default     = 1
}
