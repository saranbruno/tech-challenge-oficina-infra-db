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

## Repositórios relacionados

| Repositório | Responsabilidade |
| --- | --- |
| `saranbruno/Tech-Challenge-Oficina` | Aplicação principal executando em Kubernetes e documentação arquitetural consolidada |
| `saranbruno/tech-challenge-oficina-lambda-auth` | Function Serverless de autenticação |
| `saranbruno/tech-challenge-oficina-infra-k8s` | Infraestrutura Kubernetes, rede, API Gateway e observabilidade (Terraform) |
| `saranbruno/tech-challenge-oficina-infra-db` (este) | Infraestrutura do banco de dados gerenciado (Terraform) |

## Situação

Repositório criado no Dia 1 da Fase 3. O pipeline Terraform entra no Dia 2 e o banco gerenciado no Dia 4, junto com as instruções de execução e o diagrama da arquitetura deste repositório.
