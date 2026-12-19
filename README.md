# tech-challenge-oficina-infra-db

Infraestrutura do banco de dados gerenciado, em Terraform, do Sistema Integrado de Atendimento e Execução de Serviços da oficina mecânica. Faz parte da Fase 3 do Tech Challenge (Grupo 55, Bruno da Silva Saran).

## Propósito

Provisionar e manter o PostgreSQL gerenciado usado pela aplicação e pela Function de autenticação:

- instância Amazon RDS for PostgreSQL em subnets privadas, sem acesso público;
- criptografia em repouso, TLS obrigatório, backups automáticos e registro de consultas lentas;
- senha mestre gerenciada no AWS Secrets Manager;
- isolamento por ambiente com os schemas `homolog` e `production`, cada um com role própria de privilégio mínimo;
- role somente leitura para a Function de autenticação;
- Job idempotente de provisionamento de schemas e roles, executado pelo pipeline dentro do cluster EKS, porque o runner do GitHub não alcança o banco privado.

## Tecnologias

- Terraform com state em Amazon S3 e lock nativo;
- Amazon RDS for PostgreSQL;
- AWS Secrets Manager, IAM e Security Groups;
- Kubernetes Job para o provisionamento dentro da VPC;
- GitHub Actions com OIDC para CI/CD.

## Branches e ambientes

| Branch | Ambiente | Deploy |
| --- | --- | --- |
| `staging` | homologação (schema `homolog`) | automático a cada push |
| `main` | produção (schema `production`) | automático após merge do Pull Request |

`staging` é a branch de trabalho e recebe os commits diretamente; `main` é protegida e recebe alterações somente por Pull Request de `staging`. Nenhuma das duas aceita force push ou deleção. A instância é compartilhada entre os ambientes para reduzir custo.

Como a `staging` está sempre à frente da `main`, o stack compartilhado (`environments/shared`, com a instância) é aplicado somente pela `main`, depois do Pull Request. Um push na `staging` apenas planeja o compartilhado e aplica `environments/homolog`; um merge na `main` aplica `environments/shared` e depois `environments/production`.

## Repositórios relacionados

| Repositório | Responsabilidade |
| --- | --- |
| `saranbruno/Tech-Challenge-Oficina` | Aplicação principal executando em Kubernetes e documentação arquitetural consolidada |
| `saranbruno/tech-challenge-oficina-lambda-auth` | Function Serverless de autenticação |
| `saranbruno/tech-challenge-oficina-infra-k8s` | Infraestrutura Kubernetes, rede, API Gateway e observabilidade (Terraform) |
| `saranbruno/tech-challenge-oficina-infra-db` (este) | Infraestrutura do banco de dados gerenciado (Terraform) |

## Arquitetura deste repositório

```mermaid
flowchart LR
    subgraph GitHub["GitHub Actions"]
        PR["Pull Request para main<br/>role de plan"]
        STG["push em staging<br/>role homolog"]
        MAIN["merge em main<br/>role production"]
    end

    subgraph AWS["Conta AWS (us-east-2)"]
        S3[("S3 state<br/>infra-db/ e infra-k8s/shared")]
        SM["Secrets Manager<br/>senha mestre (RDS)<br/>tc-oficina/&lt;ambiente&gt;/database/app e auth"]
        subgraph VPC["VPC do infra-k8s"]
            subgraph Private["Subnets privadas"]
                RDS[("RDS PostgreSQL 18<br/>db.t4g.micro single-AZ<br/>database oficina")]
            end
            subgraph EKS["EKS tc-oficina"]
                JOB["Job db-provisioner<br/>namespace do ambiente<br/>IRSA"]
            end
            LSG["SG da Function"]
        end
    end

    PR -- "plan" --> S3
    STG -- "apply homolog + Job" --> SM
    MAIN -- "apply shared e production + Job" --> RDS
    STG --> JOB
    MAIN --> JOB
    JOB -- "GetSecretValue" --> SM
    JOB -- "TLS verify-full 5432<br/>roles, schema, grants" --> RDS
    LSG -- "5432" --> RDS
```

- `environments/shared` lê as saídas do `infra-k8s` (VPC, subnets privadas, Security Groups do cluster e da Function, OIDC do cluster) pelo state remoto e cria a instância RDS.
- `environments/homolog` e `environments/production` leem as saídas do `shared` e criam os segredos de credenciais do ambiente e a role IRSA do Job.
- O runner do GitHub não alcança o RDS privado; o pipeline aplica no namespace do ambiente um Job que lê as credenciais no Secrets Manager e cria roles, schema e privilégios dentro da VPC.

## Estrutura

| Caminho | Conteúdo |
| --- | --- |
| `modules/rds-postgresql/` | Instância RDS, DB subnet group, Security Group, parameter group e log group |
| `modules/db-environment/` | Segredos de credenciais do ambiente e role IRSA do Job de provisionamento |
| `environments/shared/` | Instância RDS, aplicada pela `main` |
| `environments/homolog/` | Credenciais e role do Job de homologação, aplicadas pela `staging` |
| `environments/production/` | Credenciais e role do Job de produção, aplicadas pela `main` |
| `k8s/provision-job.yaml` | ServiceAccount e Job de provisionamento, com variáveis substituídas pelo pipeline |
| `k8s/fetch-secrets.sh`, `k8s/provision.sh`, `k8s/provision.sql` | Leitura das credenciais e SQL idempotente de roles, schema e privilégios |
| `scripts/provision-schema.sh` | Aplica o Job no namespace do ambiente e aguarda a conclusão |
| `.github/workflows/terraform.yml` | Validação, plan e apply |
| `.github/workflows/destroy.yml` | Destruição manual e confirmada de um stack |

Os stacks usam backend S3 com `use_lockfile`; as chaves seguem `infra-db/<stack>/terraform.tfstate` no bucket criado pelo bootstrap do `tech-challenge-oficina-infra-k8s`.

## Banco gerenciado

| Item | Configuração |
| --- | --- |
| Engine | PostgreSQL 18.7 (local: 18.4, mesma versão principal), atualização de versão menor desligada para manter o plan estável |
| Instância | `db.t4g.micro`, single-AZ, `gp3` de 20 GiB criptografado com a chave gerenciada do RDS |
| Rede | subnets privadas sem rota para a internet, `publicly_accessible = false`; entrada 5432 somente do Security Group do cluster EKS e do Security Group da Function |
| TLS | `rds.force_ssl = 1` e `ssl_min_protocol_version = TLSv1.2`; clientes usam `sslmode=verify-full` com a cadeia do RDS |
| Credenciais | senha mestre gerada pelo RDS no Secrets Manager; credenciais por ambiente em `tc-oficina/<ambiente>/database/app` e `tc-oficina/<ambiente>/database/auth` |
| Backups | automáticos, retenção de 1 dia (variável `backup_retention_period`, mínima para manter os backups ligados com o menor custo), janela 06:00-06:30 UTC |
| Logs | consultas acima de 500 ms no log do PostgreSQL, exportado ao CloudWatch Logs com retenção de 7 dias |
| Ambiente sob demanda | `deletion_protection = false` e `skip_final_snapshot = true`, para desligar e recriar pelo pipeline |

As senhas dos ambientes são geradas por `ephemeral "random_password"` e gravadas nos segredos por atributos write-only (`secret_string_wo`), por isso não ficam no state do Terraform. Incrementar `credentials_version` gera novas senhas, e o Job seguinte as aplica no banco.

### Isolamento por ambiente

| Role no PostgreSQL | Permissões |
| --- | --- |
| `tc_oficina_<ambiente>` | dona do schema `<ambiente>`; `search_path` no próprio schema; sem `CREATEDB`, `CREATEROLE` ou acesso a outros schemas; até 40 conexões |
| `tc_oficina_auth_<ambiente>` | `USAGE` no schema e `SELECT` nas tabelas atuais e futuras (privilégio padrão); `default_transaction_read_only = on`; até 20 conexões |
| `PUBLIC` | sem `CONNECT` no database e sem privilégios nos schemas `public` e dos ambientes |

O Job usa a senha mestre, que alcança todos os schemas: é o risco aceito de uma instância compartilhada, limitado pela role IRSA de cada ambiente, que só lê a senha mestre e as credenciais do próprio ambiente, e pelo acesso do pipeline restrito ao namespace do ambiente.

### Job de provisionamento

`scripts/provision-schema.sh environments/<ambiente>` lê as saídas do stack, cria o ConfigMap com os scripts, recria o Job `db-provisioner` no namespace do ambiente e aguarda `Complete`. O init container (`aws-cli`, IRSA) grava as credenciais e a cadeia de certificados do RDS num volume em memória; o container `postgres:18.4` executa `provision.sql` com `ON_ERROR_STOP`. O SQL é idempotente: cria as roles se não existirem, redefine senhas, limites e `search_path`, cria o schema se não existir e reaplica os privilégios. Os dois containers rodam sem root, com sistema de arquivos somente leitura.

## Pré-requisitos

- bootstrap e stack `shared` do `tech-challenge-oficina-infra-k8s` aplicados (rede, cluster e access entries `AmazonEKSEditPolicy` das roles `tc-oficina-infra-db-<ambiente>` no namespace do ambiente);
- Terraform 1.16.5 e tflint 0.66.0;
- GitHub CLI autenticado, para cadastrar environments e secrets.

## Configuração do GitHub

Os valores vêm de `terraform -chdir=bootstrap output`, executado no repositório `tech-challenge-oficina-infra-k8s`, e ficam como secrets:

| Escopo | Nome | Valor |
| --- | --- | --- |
| Repositório | `TF_STATE_BUCKET` | `state_bucket` |
| Repositório | `AWS_PLAN_ROLE_ARN` | `plan_role_arns["infra-db"]` |
| Environment `homolog` | `AWS_ROLE_ARN` | `environment_role_arns["infra-db-homolog"]` |
| Environment `production` | `AWS_ROLE_ARN` | `environment_role_arns["infra-db-production"]` |

O environment `homolog` aceita deploy somente da branch `staging`, e o `production` somente da `main`.

## Pipelines

| Evento | Jobs |
| --- | --- |
| Pull Request para `main` | `terraform fmt -check`, `init -backend=false` e `validate` em todos os stacks, `tflint`; `plan` de `shared` e `production` com a role somente leitura |
| Push em `staging` | validação (incluindo `shellcheck`); `plan` de `shared`; `plan` e `apply` de `homolog`; Job de provisionamento do schema `homolog` |
| Merge em `main` | validação; `plan` e `apply` de `shared` e depois de `production`; Job de provisionamento do schema `production` |
| Manual (`destroy.yml`) | `destroy` do stack escolhido, somente se o nome for repetido na confirmação; `homolog` a partir da `staging` e `shared` ou `production` a partir da `main` |

## Validação local

```bash
terraform fmt -check -recursive
for dir in modules/rds-postgresql modules/db-environment environments/shared environments/homolog environments/production; do
  terraform -chdir="$dir" init -backend=false
  terraform -chdir="$dir" validate
done
tflint --init
tflint --recursive
shellcheck scripts/*.sh k8s/*.sh
```

## Desligamento

A ordem de destroy é inversa à de criação: `homolog` e `production` antes de `shared` neste repositório, e este repositório antes do `shared` do `tech-challenge-oficina-infra-k8s`, porque os stacks leem as saídas uns dos outros pelo state remoto. Os segredos usam `recovery_window_in_days = 0` para que os nomes possam ser recriados logo depois.

## Situação

Pipelines Terraform implementados no Dia 2 da Fase 3. Instância RDS, credenciais por ambiente e Job de provisionamento implementados no Dia 4 e aplicados em 2026-12-19: o stack compartilhado e `production` pela `main`, `homolog` pela `staging`.

Validação na AWS em 2026-12-19:

- `describe-db-instances`: `available`, PostgreSQL 18.7, `db.t4g.micro`, gp3 de 20 GiB, `StorageEncrypted: true`, `PubliclyAccessible: false`, `MultiAZ: false`, parameter group `in-sync`, log `postgresql` exportado e senha mestre `active` no Secrets Manager; as subnets do DB subnet group têm somente a rota local da VPC; o Security Group aceita 5432 apenas do Security Group do cluster e do da Function;
- Job `Complete` em `homolog` e em `production`, e de novo em `homolog` numa reexecução sem alterações;
- pod temporário em `homolog` com as credenciais do ambiente: sessão TLSv1.3 (`TLS_AES_256_GCM_SHA384`) com `sslmode=verify-full`; a role da aplicação escreve no schema `homolog` e recebe `permission denied` nos schemas `production` e `public` e ao criar database; a role da Function lê, recebe `cannot execute INSERT in a read-only transaction` e não acessa `production`; a conexão sem TLS é recusada com `no pg_hba.conf entry ... no encryption`.

O Security Group do VPC Endpoint do Secrets Manager, mantido no `infra-k8s`, precisou aceitar 443 a partir do cluster: com DNS privado, todas as chamadas da VPC ao Secrets Manager passam pelo endpoint, e a primeira execução do Job terminou em timeout.
