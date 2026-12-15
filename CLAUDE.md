# eks-jobs-platform

Projeto de portfólio DevOps/Cloud: jobs assíncronos em Kubernetes (EKS), Terraform, GitHub Actions, Argo CD e KEDA. Leia antes de começar:

- `docs/design.md`: design aprovado, decisões e fases.
- `docs/plans/`: um plano por fase (pasta local, fora do Git). Atual: `2026-12-14-fase-0-fundacao.md`.

## Como trabalhar aqui

Responder em português. O objetivo é **aprender construindo**, não receber pronto.

- **Infra (Terraform, Kubernetes/Helm, pipelines, Dockerfile): escrita pelo autor do repositório.** Explique o conceito antes, dê um esqueleto com poucos `TODO`, revise lendo os arquivos e rodando `fmt`/`validate`/`plan`.
- **Código Python da aplicação:** simples e feito com apoio de IA, com explicação.
- Um conceito por vez. Ao travar, dê um exemplo com outros nomes ou uma pista maior antes da resposta.
- `apply`, `destroy`, commits, pushes e ações no console AWS são feitos só pelo autor do repositório, nunca pela IA.
- Ao fim de cada task, 2 ou 3 perguntas de revisão, com correção.
- Confirme o resultado na AWS ou no GitHub antes de dar uma task como concluída.

## Regras do projeto

- O repositório é **público**: nunca versionar e-mail, ID da conta AWS, state, `terraform.tfvars` ou `backend.hcl`.
- Nenhuma access key: acesso local via SSO (profile `portfolio`, região `us-east-1`), CI via OIDC.
- Nada pago fica ligado. EKS sobe só em sessões curtas e é destruído no fim.

## Decisões tomadas depois do plano

- `tflint` não está no Homebrew: roda via Docker (`ghcr.io/terraform-linters/tflint`) e, no CI, via action.
- Backend S3 com configuração parcial: `backend.tf` versionado, nome do bucket em `backend.hcl` (ignorado pelo git).
- Budget real de US$ 10/mês (no `tfvars`); o default da variável continua 20.

## Progresso (atualizar ao fim de cada task)

- [x] Fase 0, Tasks 1 a 3: ferramentas, conta AWS com SSO, repositório.
- [ ] Fase 0, Task 4: `bootstrap/`
  - [x] Budget, bucket de state, OIDC provider e role aplicados na AWS (10 recursos).
  - [ ] Passo 6: migrar o state local para o S3. **Conferir primeiro se já foi feito:** `aws s3 ls s3://<bucket>/bootstrap/ --profile portfolio`.
  - [ ] Passo 7: confirmar que `plan -destroy` falha por causa do `prevent_destroy`.
  - [ ] Perguntas de revisão da task.
- [ ] Fase 0, Task 5: workflow que prova o OIDC no GitHub Actions.
- [ ] Fase 0, Task 6: script de verificação de sobras.

## Configurar em uma máquina nova

1. Instalar git, GitHub CLI, AWS CLI v2, Terraform >= 1.10 e Docker.
2. `gh auth login` e `aws configure sso` (session e profile `portfolio`, região `us-east-1`).
3. Clonar o repositório.
4. Criar `bootstrap/terraform.tfvars` a partir do `terraform.tfvars.example`.
5. Criar `bootstrap/backend.hcl` com `bucket = "eks-jobs-platform-tfstate-<ID da conta>"`.
6. `terraform -chdir=bootstrap init -backend-config=backend.hcl`
7. `terraform -chdir=bootstrap plan` deve mostrar **No changes**. Se mostrar 10 recursos a criar, o state não foi encontrado: **não rodar `apply`**, conferir os passos 5 e 6.
