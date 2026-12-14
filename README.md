# eks-jobs-platform

> 🚧 Em construção

Plataforma de processamento assíncrono de jobs rodando em **Kubernetes (Amazon EKS)**, com infraestrutura 100% em **Terraform**, CI/CD com **GitHub Actions + Argo CD (GitOps)** e autoscaling de workers pela profundidade da fila (**KEDA + SQS**).

Projeto de portfólio com foco em DevOps/Cloud na AWS. Toda a infraestrutura sobe com um comando e é destruída com outro: custo zero quando não está em uso.

## Documentação

- [Design e decisões de arquitetura](docs/design.md)
- [Planos de implementação](docs/plans/)

## Status

| Fase | Descrição | Status |
|---|---|---|
| 0 | Fundação: conta AWS, state remoto, OIDC, budget | 🔄 |
| 1 | Aplicação + Docker | ⏳ |
| 2 | Kubernetes local (kind + Helm) | ⏳ |
| 3 | CI (GitHub Actions) | ⏳ |
| 4 | GitOps (Argo CD) | ⏳ |
| 5 | Autoscaling + observabilidade | ⏳ |
| 6 | Terraform AWS (VPC, EKS, SQS, DynamoDB) | ⏳ |
| 7 | Sessões EKS + demo | ⏳ |
| 8 | Polimento | ⏳ |
