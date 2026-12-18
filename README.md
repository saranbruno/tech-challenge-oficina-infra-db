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
        PR["Pull Request para main"]
        STG["push em staging<br/>environment homolog"]
        MAIN["merge em main<br/>environment production"]
    end

    subgraph AWS["Conta AWS (us-east-2)"]
        OIDC["IAM OIDC provider"]
        PLAN["Role tc-oficina-infra-db-plan<br/>ReadOnlyAccess + lock do state"]
        HOM["Role tc-oficina-infra-db-homolog"]
        PROD["Role tc-oficina-infra-db-production"]
        S3[("S3 state<br/>prefixo infra-db/")]
    end

    PR -- "sub: pull_request" --> OIDC --> PLAN
    STG -- "sub: environment:homolog" --> OIDC --> HOM
    MAIN -- "sub: environment:production" --> OIDC --> PROD
    PLAN -- "plan shared e production" --> S3
    HOM -- "plan shared e apply homolog" --> S3
    PROD -- "apply shared e production" --> S3
```

O diagrama mostra o que já está implementado: o fluxo dos pipelines. O OIDC, as roles e o bucket são criados pelo bootstrap do repositório `tech-challenge-oficina-infra-k8s`. O RDS, os segredos e o Job de provisionamento entram no Dia 4 e são acrescentados aqui.

## Estrutura

| Caminho | Conteúdo |
| --- | --- |
| `environments/shared/` | Instância RDS e recursos compartilhados, aplicados pela `main` |
| `environments/homolog/` | Schema, role e segredos de homologação, aplicados pela `staging` |
| `environments/production/` | Schema, role e segredos de produção, aplicados pela `main` |
| `.github/workflows/terraform.yml` | Validação, plan e apply |
| `.github/workflows/destroy.yml` | Destruição manual e confirmada de um stack |

Os stacks usam backend S3 com `use_lockfile`; as chaves seguem `infra-db/<stack>/terraform.tfstate` no bucket criado pelo bootstrap do `tech-challenge-oficina-infra-k8s`.

## Pré-requisitos

- bootstrap do `tech-challenge-oficina-infra-k8s` aplicado;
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
| Push em `staging` | validação; `plan` de `shared`; `plan` e `apply` de `homolog` |
| Merge em `main` | validação; `plan` e `apply` de `shared` e depois de `production` |
| Manual (`destroy.yml`) | `destroy` do stack escolhido, somente se o nome for repetido na confirmação; `homolog` a partir da `staging` e `shared` ou `production` a partir da `main` |

## Validação local

```bash
terraform fmt -check -recursive
for dir in environments/shared environments/homolog environments/production; do
  terraform -chdir="$dir" init -backend=false
  terraform -chdir="$dir" validate
done
tflint --init
tflint --recursive
```

## Situação

Pipelines Terraform implementados no Dia 2 da Fase 3. O banco gerenciado entra no Dia 4.
