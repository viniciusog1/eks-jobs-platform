# 1. "Confie em tokens assinados pelo GitHub" (reconhecer o crachá)
resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# 2. Trust policy: QUEM pode assumir a role
data "aws_iam_policy_document" "github_trust" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    # O token precisa ter sido emitido PARA a AWS
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # O token precisa vir do SEU repo (a trava mais importante!)
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_owner}@${var.github_owner_id}/${var.github_repo}@${var.github_repo_id}:*"]
    }
  }
}

# 3. A role que o pipeline vai assumir
resource "aws_iam_role" "github_actions" {
  name               = "github-actions-eks-jobs-platform"
  assume_role_policy = data.aws_iam_policy_document.github_trust.json
}

# 4. O que a role PODE FAZER: só leitura na conta, por enquanto
resource "aws_iam_role_policy_attachment" "readonly" {
  role       = aws_iam_role.github_actions.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# 5. ...e ler/gravar o state no bucket (o terraform plan precisa disso)
data "aws_iam_policy_document" "tfstate_access" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.tfstate.arn]
  }
  statement {
    actions   = ["s3:GetObject", "s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.tfstate.arn}/*"]
  }
}

resource "aws_iam_role_policy" "tfstate_access" {
  name   = "tfstate-access"
  role   = aws_iam_role.github_actions.id
  policy = data.aws_iam_policy_document.tfstate_access.json
}