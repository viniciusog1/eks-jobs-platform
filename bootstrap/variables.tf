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

variable "github_owner_id" {
  description = "ID numérico do dono do repositório no GitHub"
  type        = string
  default     = "61568422"
}

variable "github_repo_id" {
  description = "ID numérico do repositório no GitHub"
  type        = string
  default     = "1496373160"
}