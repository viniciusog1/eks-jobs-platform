output "state_bucket_name" {
  description = "Bucket do state remoto do Terraform"
  value       = aws_s3_bucket.tfstate.id
}

output "github_role_arn" {
  description = "ARN da role assumida pelo GitHub Actions via OIDC"
  value       = aws_iam_role.github_actions.arn
}
