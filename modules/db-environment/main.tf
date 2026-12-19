locals {
  oidc_host = trimprefix(var.oidc_issuer_url, "https://")

  credentials = {
    app = {
      username    = "${replace(var.name, "-", "_")}_${var.environment}"
      description = "Credencial da aplicacao no schema ${var.environment}."
    }
    auth = {
      username    = "${replace(var.name, "-", "_")}_auth_${var.environment}"
      description = "Credencial somente leitura da Function de autenticacao no schema ${var.environment}."
    }
  }
}

ephemeral "random_password" "credential" {
  for_each = local.credentials

  length  = 40
  special = false
}

resource "aws_secretsmanager_secret" "credential" {
  for_each = local.credentials

  name                    = "${var.name}/${var.environment}/database/${each.key}"
  description             = each.value.description
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "credential" {
  for_each = local.credentials

  secret_id = aws_secretsmanager_secret.credential[each.key].id
  secret_string_wo = jsonencode({
    engine   = "postgres"
    host     = var.db_address
    port     = var.db_port
    dbname   = var.db_name
    schema   = var.environment
    username = each.value.username
    password = ephemeral.random_password.credential[each.key].result
    sslmode  = "verify-full"
  })
  secret_string_wo_version = var.credentials_version
}

data "aws_iam_policy_document" "provisioner_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [var.oidc_provider_arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = ["system:serviceaccount:${var.environment}:db-provisioner"]
    }
  }
}

resource "aws_iam_role" "provisioner" {
  name                 = "${var.name}-db-provisioner-${var.environment}"
  description          = "Job de provisionamento do schema ${var.environment}."
  assume_role_policy   = data.aws_iam_policy_document.provisioner_trust.json
  max_session_duration = 3600
}

data "aws_iam_policy_document" "provisioner" {
  statement {
    sid     = "LerCredenciais"
    effect  = "Allow"
    actions = ["secretsmanager:GetSecretValue"]
    resources = concat(
      [var.master_secret_arn],
      [for secret in aws_secretsmanager_secret.credential : secret.arn],
    )
  }
}

resource "aws_iam_role_policy" "provisioner" {
  name   = "ler-credenciais"
  role   = aws_iam_role.provisioner.id
  policy = data.aws_iam_policy_document.provisioner.json
}
