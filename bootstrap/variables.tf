variable "region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "budget_email" {
  description = "E-mail que recebe os alertas do AWS Budgets"
  type        = string
}

variable "github_owner" {
  description = "Dono do projeto no Github "
  type        = string
}

variable "github_repo" {
  description = "Nome do repositório no GitHub"
  type        = string
  default     = "eks-jobs-platform"
}

variable "monthly_budget_usd" {
  description = "Custo mensal em dólar"
  type        = number
  default     = 10
}