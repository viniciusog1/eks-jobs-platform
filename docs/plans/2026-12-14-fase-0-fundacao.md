# Fase 0 — Fundação: Plano de Implementação

> **Modo de execução:** guiado, na sessão (formato híbrido). Passos marcados **[Vinícius]** são escritos por ele — Claude explica o conceito antes, dá o esqueleto, revisa depois e faz 2–3 perguntas estilo entrevista ao fim de cada task. Passos **[Claude]** Claude executa e explica. Ações no console AWS (conta, MFA, senha) são sempre do Vinícius.

**Goal:** Conta AWS segura, ferramentas locais, repositório GitHub estruturado, e um `bootstrap/` Terraform que cria budget de US$ 20, bucket de state remoto e role OIDC para o GitHub Actions — provado por um workflow que se autentica na AWS sem nenhuma chave salva.

**Architecture:** `bootstrap/` é um root module Terraform aplicado manualmente uma vez; começa com state local e depois migra o próprio state para o bucket que criou. Todo o resto do projeto (fases 1–8) usa esse bucket e essa role.

**Tech Stack:** Terraform >= 1.10 (lock nativo S3), AWS provider ~> 6.0, AWS CLI v2, GitHub CLI, GitHub Actions.

**Spec:** `docs/design.md`

## Global Constraints

- Região padrão: `us-east-1`.
- Tags em todo recurso: `Project=eks-jobs-platform`, `Owner=vinicius`, `ManagedBy=terraform` (via `default_tags` do provider).
- Zero credencial estática: nada de access key em arquivo, repo ou secret do GitHub.
- Budget: US$ 20/mês, alertas em 50%, 80%, 100% (forecast em 100% também) por e-mail.
- State remoto: S3 com `use_lockfile = true`, versionamento ligado, criptografia, bloqueio de acesso público, só TLS.
- Nome do repo (proposta, ele pode trocar): `eks-jobs-platform`.

## Review Focus

1. **Trust policy OIDC aberta demais** (`sub` com curinga de repo) deixaria qualquer repo do GitHub assumir a role → condição `sub` deve fixar `repo:<owner>/eks-jobs-platform:*` e `aud` = `sts.amazonaws.com`. Teste: `terraform plan` + leitura da policy renderizada na Task 4, passo de verificação.
2. **Nome de bucket já usado no mundo** (S3 é global) → nome inclui o account ID: `eks-jobs-platform-tfstate-<account_id>`. Teste: apply não falha com `BucketAlreadyExists`.
3. **State do bootstrap commitado por acidente** (contém ARNs/IDs) → `.gitignore` cobre `*.tfstate*` e `.terraform/`. Teste: `git status` limpo após apply (Task 4).
4. **`terraform destroy` futuro apagando o bucket com o state dentro** → `prevent_destroy` no bucket. Teste: `terraform plan -destroy` mostra erro de lifecycle (Task 4).
5. **Uso de root/credencial longa no dia a dia** → login via IAM Identity Center (SSO) com sessão temporária. Teste: `aws sts get-caller-identity --profile portfolio` mostra ARN `AWSReservedSSO_...`, não `root` (Task 2).

---

### Task 1: Ferramentas locais

**Files:** nenhum.

- [ ] **Step 1 [Claude]:** checar o que já existe: `brew --version; git --version; gh --version; aws --version; terraform version; docker --version`.
- [x] **Step 2 [Vinícius]:** instalar o que faltar: `brew install awscli hashicorp/tap/terraform`. (Ruling: tflint saiu do Homebrew; roda via Docker local e via action no CI.)
- [ ] **Step 3 — verificação:** `terraform version` mostra >= 1.10; `aws --version` mostra `aws-cli/2.`; `gh auth status` logado.

*(Docker/kind/kubectl/helm ficam para as fases 1–2.)*

### Task 2: Conta AWS segura + acesso via SSO

**Files:** nenhum (console AWS + `~/.aws/config`).

- [ ] **Step 1 [Vinícius, console]:** MFA no usuário root; root não é mais usado depois disso.
- [ ] **Step 2 [Vinícius, console]:** ativar IAM Identity Center em `us-east-1`; criar usuário `vinicius`, permission set `AdministratorAccess` (sessão 8h), atribuir à conta. Ativar MFA no usuário.
- [ ] **Step 3 [Vinícius]:** `aws configure sso` → profile `portfolio`, região `us-east-1`.
- [ ] **Step 4 — verificação:** `aws sts get-caller-identity --profile portfolio` → `Arn` contém `AWSReservedSSO_AdministratorAccess`.
- [ ] **Step 5 [Claude]:** perguntas: por que SSO e não access key? O que é uma sessão temporária?

### Task 3: Repositório e estrutura

**Files:**
- Create: `README.md` (esqueleto: título, objetivo, "em construção", link para `docs/design.md`)
- Create: `.gitignore` (Terraform: `.terraform/`, `*.tfstate`, `*.tfstate.*`, `*.tfvars`, `crash.log`; Python; macOS `.DS_Store`)
- Create: `LICENSE` (MIT)
- Create: pastas vazias com `.gitkeep`: `app/`, `deploy/`, `infra/`, `bootstrap/`, `scripts/`, `.github/workflows/`
- Move: `docs/design.md` (já existe)

- [ ] **Step 1 [Vinícius]:** `git init`, branch `main`.
- [ ] **Step 2 [Claude]:** criar arquivos acima e explicar cada pasta.
- [ ] **Step 3 [Vinícius]:** `gh repo create eks-jobs-platform --public --source=. --push`.
- [ ] **Step 4 — verificação:** `gh repo view --web` abre o repo com README e `docs/design.md`.

### Task 4: `bootstrap/` em Terraform (budget, state, OIDC)

**Files (todos [Vinícius], com esqueleto do Claude):**
- Create: `bootstrap/versions.tf` — `required_version >= 1.10`, provider `aws ~> 6.0`.
- Create: `bootstrap/providers.tf` — região `var.region`, `profile = "portfolio"`, `default_tags` (Global Constraints).
- Create: `bootstrap/variables.tf` — `region` (default `us-east-1`), `budget_email` (sem default), `github_owner`, `github_repo` (default `eks-jobs-platform`), `monthly_budget_usd` (default `20`).
- Create: `bootstrap/budget.tf` — `aws_budgets_budget` mensal COST; notificações ACTUAL 50/80/100 e FORECASTED 100 → `budget_email`.
- Create: `bootstrap/state.tf` — `aws_s3_bucket` `eks-jobs-platform-tfstate-${account_id}` com `prevent_destroy`; `_versioning` Enabled; `_server_side_encryption_configuration` AES256; `_public_access_block` tudo true; `_policy` negando `aws:SecureTransport = false`.
- Create: `bootstrap/oidc.tf` — `aws_iam_openid_connect_provider` `https://token.actions.githubusercontent.com`, client `sts.amazonaws.com`; `aws_iam_role` `github-actions-eks-jobs-platform` com trust `StringEquals aud = sts.amazonaws.com` e `StringLike sub = repo:${github_owner}/${github_repo}:*`; anexar `ReadOnlyAccess` + policy inline de leitura/escrita só no bucket de state (permissões de apply entram na Fase 6).
- Create: `bootstrap/outputs.tf` — `state_bucket_name`, `github_role_arn`.
- Create: `bootstrap/terraform.tfvars.example` — exemplo sem dados reais.

- [ ] **Step 1 [Claude]:** explicar: por que bootstrap separado (problema do ovo e da galinha do state), o que é OIDC e por que elimina chaves.
- [ ] **Step 2 [Vinícius]:** escrever os arquivos.
- [ ] **Step 3 — verificação:** `terraform -chdir=bootstrap fmt -check && terraform -chdir=bootstrap init && terraform -chdir=bootstrap validate && docker run --rm -v "$PWD/bootstrap:/data" -t ghcr.io/terraform-linters/tflint` → sem erros.
- [ ] **Step 4 — verificação:** `terraform -chdir=bootstrap plan -var-file=terraform.tfvars` → lista budget, bucket (+4 configs), OIDC provider, role, attachments; **0 to destroy**. Claude revisa a trust policy renderizada (Review Focus 1).
- [ ] **Step 5 [Vinícius]:** `apply`. Verificação: e-mail de teste não é enviado (normal); `aws budgets describe-budgets --account-id <id> --profile portfolio` lista o budget.
- [ ] **Step 6 [Vinícius]:** migrar o state: criar `bootstrap/backend.tf` com `backend "s3" { bucket = "<output>", key = "bootstrap/terraform.tfstate", region = "us-east-1", use_lockfile = true, profile = "portfolio" }`; `terraform init -migrate-state`. Verificação: `aws s3 ls s3://<bucket>/bootstrap/ --profile portfolio` mostra `terraform.tfstate`; apagar `bootstrap/terraform.tfstate*` local.
- [ ] **Step 7 — verificação:** `terraform -chdir=bootstrap plan -destroy` falha por `prevent_destroy` no bucket (Review Focus 4); `git status` não mostra tfstate nem tfvars (Review Focus 3).
- [ ] **Step 8 [Vinícius]:** commit `feat(bootstrap): budget, remote state bucket and GitHub OIDC role`.
- [ ] **Step 9 [Claude]:** perguntas de entrevista (ex.: "como você evitaria que outro repo assuma essa role?", "por que versionar o bucket de state?").

### Task 5: Provar o OIDC no GitHub Actions

**Files:**
- Create: `.github/workflows/aws-oidc-check.yml` **[Vinícius]** — `on: workflow_dispatch`; `permissions: id-token: write, contents: read`; step `aws-actions/configure-aws-credentials@v4` com `role-to-assume: ${{ vars.AWS_ROLE_ARN }}`, `aws-region: us-east-1`; step `aws sts get-caller-identity`.

- [ ] **Step 1 [Vinícius]:** `gh variable set AWS_ROLE_ARN --body "<output github_role_arn>"` (variável, não secret: ARN não é segredo).
- [ ] **Step 2:** push + `gh workflow run aws-oidc-check.yml` + `gh run watch`.
- [ ] **Step 3 — verificação:** run verde; log mostra `assumed-role/github-actions-eks-jobs-platform/...`. Settings → Secrets do repo continua vazio.
- [ ] **Step 4 [Vinícius]:** commit `ci: add OIDC smoke-test workflow`.

### Task 6: Script de verificação de sobras

**Files:**
- Create: `scripts/check-leftovers.sh` **[Claude escreve, Vinícius lê e explica de volta]** — `aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=eks-jobs-platform --profile "${AWS_PROFILE:-portfolio}" --region us-east-1`; imprime ARNs; exit 0 se só restarem recursos permitidos (bucket de state, role/provider OIDC, budget não aparece na API), exit 1 caso contrário, listando os extras.

- [ ] **Step 1 — verificação:** rodar agora → exit 0, lista só bucket + role (+ OIDC provider se aparecer).
- [ ] **Step 2:** commit `chore: add leftover-resources checker`.

**Fim da Fase 0:** custo corrente ≈ US$ 0,00/mês (S3 com KB de state). Próximo: plano da Fase 1 (app + Docker + LocalStack).
