# Projeto de Portfólio AWS DevOps — Design

Data: 2026-12-14 · Status: aguardando aprovação

## 1. Intenção e porquê

Vinícius (AWS SAA-C03, Dev RPA com Python/FastAPI/Celery/RabbitMQ/Docker) quer migrar para vagas **DevOps/Cloud**. Precisa de um projeto no GitHub que:

- prove na prática os requisitos mais pedidos nas vagas, em ordem: **Kubernetes > CI/CD > Terraform > Docker**;
- feche as lacunas do currículo: Terraform "básico", nenhum CI/CD, EKS/ECS só "conceitos", sem observabilidade;
- conte uma história coerente na entrevista: *"opero hoje um sistema distribuído de jobs; aqui mostro como levo isso para AWS do jeito certo"*.

Ele quer **aprender construindo**, não receber pronto (ver seção 6).

## 2. Metas, não-metas, anti-metas

**Metas**
- Aplicação de jobs assíncronos rodando em Kubernetes (local e EKS), escalando workers pelo tamanho da fila.
- 100% da infra AWS em Terraform; `make up` / `make down` sobem e destroem tudo.
- Pipeline CI/CD completo com GitHub Actions + GitOps (Argo CD).
- README de nível profissional: diagrama, decisões e trade-offs, custo por hora, prints/vídeo da demo.

**Não-metas**
- Aplicação sofisticada (o produto é a infra; app fica simples).
- Multi-região, multi-conta, service mesh, alta disponibilidade de produção.

**Anti-metas** (falha mesmo se "funcionar")
- Custo recorrente após o fim: nada pago pode ficar ligado.
- Credenciais AWS estáticas no GitHub ou no código.
- Recursos criados pelo console sem estar no Terraform.
- Projeto que ele não consiga explicar linha a linha numa entrevista.

## 3. Restrições

- **Custo:** paga só durante construção. Alerta AWS Budgets em US$ 20 (50/80/100%). EKS sobe só em sessões curtas (2–4h) e é destruído no fim de cada uma. Meta total: US$ 10–30.
- **Permanentes (custo ~zero):** bucket S3 de state do Terraform, role IAM OIDC do GitHub, budget. Removidos no encerramento final (ou mantidos, a critério dele — centavos/mês).
- Máquina de desenvolvimento: macOS.

## 4. Abordagens consideradas

| | Abordagem | Trade-off | Escolha |
|---|---|---|---|
| A | EKS ligado durante todo o desenvolvimento | Mais simples; ~US$ 150/mês | ✗ |
| **B** | **Dev em Kubernetes local (kind); EKS só em sessões apply/destroy** | Barato (US$ 10–30); exige paridade local↔AWS; vira argumento de entrevista (infra reproduzível + consciência de custo) | **✓ escolhida por ele** |
| C | k3s numa EC2 | Quase grátis; vale pouco no currículo (vagas pedem EKS) | ✗ |

## 5. Arquitetura

### Aplicação (simples, Python)
- **API (FastAPI):** `POST /jobs` (recebe URL pública) → grava status `PENDING` → publica mensagem na fila → retorna `job_id`. `GET /jobs/{id}` → status/resultado. `/healthz`, `/readyz`, `/metrics` (Prometheus).
- **Worker:** consome fila, busca a URL, extrai dados simples (título, contagem de links, tempo de resposta, etc.), grava resultado, marca `DONE`/`FAILED`. Retries + DLQ.
- **Persistência:** fila **SQS** (+ DLQ), status/resultados em **DynamoDB**.
- **Local:** **LocalStack** emula SQS + DynamoDB (um container só); mesma aplicação, só muda endpoint via env var.

*Por que SQS e não RabbitMQ:* mostra integração nativa AWS + IAM por pod (EKS Pod Identity), sem servidor de fila para operar. RabbitMQ ele já tem na experiência real — o contraste vira assunto de entrevista.

### Containers (Docker)
- Dockerfile multi-stage, imagem slim, usuário não-root, healthcheck.
- `docker compose` para o primeiro contato local (API + worker + LocalStack).

### Kubernetes
- Local: **kind**. AWS: **EKS** (managed node group **spot**, t3/t3a.medium, 1–3 nodes).
- Empacotamento: **Helm chart** próprio da app, com `values-local.yaml` e `values-eks.yaml`.
- Deployments com requests/limits, probes, PodDisruptionBudget, ServiceAccount dedicada.
- **KEDA** escala workers pela profundidade da fila SQS (0→N).
- Ingress: local via port-forward/ingress-nginx; EKS via AWS Load Balancer Controller (ALB) só durante a sessão.

### Terraform (AWS)
- Módulos: `network` (VPC), `eks`, `iam` (OIDC GitHub, Pod Identity), `data` (SQS, DLQ, DynamoDB), `ecr` opcional.
- State remoto em **S3 com lock nativo** (`use_lockfile`, sem DynamoDB).
- Pasta `bootstrap/` separada cria o bucket de state e a role OIDC (aplicada uma vez).
- **Rede sem NAT Gateway:** nodes em subnets públicas com security groups restritos. Trade-off consciente de custo, documentado no README ("em produção: subnets privadas + NAT/VPC endpoints").
- Tags padrão (`Project`, `Owner`, `ManagedBy=terraform`) em tudo, para auditar sobras.

### CI/CD
- **GitHub Actions**, autenticação AWS via **OIDC** (zero chave estática).
- PR da app: lint (ruff), testes (pytest), build, **Trivy** (scan de imagem).
- PR de infra: `terraform fmt/validate`, **tflint**, **Checkov**, `terraform plan` comentado no PR.
- Merge em `main`: push da imagem para **GHCR** (grátis, sem custo parado) com tag do commit → atualiza tag no repositório de deploy (values do Helm).
- **CD via GitOps: Argo CD** no cluster observa o repo e sincroniza. Mesmo fluxo em kind e EKS.

### Observabilidade
- **kube-prometheus-stack** (Prometheus + Grafana) via Helm, em ambos os ambientes.
- Dashboard: jobs/s, latência, erros, profundidade da fila, nº de workers (mostra KEDA escalando).
- Demo do README: rajada de 500 jobs → workers escalam → fila esvazia → escala a zero.

### Operação
- `Makefile`: `make local-up`, `make local-down`, `make aws-up`, `make aws-down`, `make load-test`.
- Script de verificação pós-destroy: lista recursos com a tag `Project` ainda existentes (garante custo zero).

## 6. Formato de trabalho (decidido por ele: híbrido)

- **Infra (Terraform, manifests/Helm, pipelines, Dockerfile): Vinícius escreve.** Claude explica conceito e porquê, dá esqueleto/dicas, revisa; ao fim de cada etapa, 2–3 perguntas estilo entrevista.
- **Código Python da app: Claude escreve** e explica.
- Etapas pequenas; cada uma termina com algo funcionando + commit.

## 7. Fases

0. **Fundação:** repo GitHub, estrutura de pastas, AWS Budgets, acesso AWS (IAM Identity Center ou usuário admin com MFA), `bootstrap/` (state S3 + OIDC).
1. **App + Docker:** API e worker, LocalStack, docker compose, testes.
2. **Kubernetes local:** kind, manifests → Helm chart, probes, recursos.
3. **CI:** GitHub Actions app (lint, test, Trivy, push GHCR).
4. **GitOps:** Argo CD no kind sincronizando o chart.
5. **Escala + observabilidade:** KEDA, Prometheus/Grafana, teste de carga.
6. **Terraform AWS:** módulos + pipeline de infra (fmt, tflint, Checkov, plan).
7. **Sessões EKS:** `make aws-up`, validar fluxo completo, gravar demo/prints, `make aws-down`, verificação de custo zero.
8. **Polimento:** README, diagrama de arquitetura, tabela de custo, ADRs curtos das decisões, seção "o que eu faria em produção".

## 8. Fica a critério do builder

- Nomes de recursos, estrutura exata de pastas, versões (usar as estáveis atuais).
- Detalhes do que o worker extrai da URL.
- Escolha entre `kubectl port-forward` e ingress-nginx no kind.
