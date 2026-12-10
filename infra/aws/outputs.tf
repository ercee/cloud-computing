output "bucket" {
  value = aws_s3_bucket.uploads.bucket
}

output "table" {
  value = aws_dynamodb_table.notes.name
}

output "api_access_key_id" {
  value = aws_iam_access_key.api.id
}

output "api_secret_access_key" {
  value     = aws_iam_access_key.api.secret
  sensitive = true
}

output "gha_deploy_role_arn" {
  value = aws_iam_role.gha_deploy.arn
}

output "gha_plan_role_arn" {
  value = aws_iam_role.gha_plan.arn
}
