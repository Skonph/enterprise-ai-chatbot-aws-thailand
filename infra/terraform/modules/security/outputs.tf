output "kms_key_arn" {
  value = aws_kms_key.main.arn
}

output "opensearch_password" {
  value     = random_password.opensearch_master.result
  sensitive = true
}

output "opensearch_password_secret_arn" {
  value = aws_secretsmanager_secret.opensearch_password.arn
}

output "jwt_secret_arn" {
  value = aws_secretsmanager_secret.jwt_secret.arn
}

output "cloudflare_account_id_secret_arn" {
  value = aws_secretsmanager_secret.cloudflare_account_id.arn
}

output "cloudflare_api_token_secret_arn" {
  value = aws_secretsmanager_secret.cloudflare_api_token.arn
}

output "ai_gateway_virtual_key_secret_arn" {
  value = aws_secretsmanager_secret.ai_gateway_virtual_key.arn
}

output "ai_gateway_admin_key_secret_arn" {
  value = aws_secretsmanager_secret.ai_gateway_admin_key.arn
}

output "ecs_execution_role_arn" {
  value = aws_iam_role.ecs_execution.arn
}

output "aigw_task_role_arn" {
  value = aws_iam_role.aigw_task.arn
}

output "aigw_task_role_name" {
  value = aws_iam_role.aigw_task.name
}

output "chatbot_task_role_arn" {
  value = aws_iam_role.chatbot_task.arn
}

output "chatbot_task_role_name" {
  value = aws_iam_role.chatbot_task.name
}

output "ingestor_task_role_arn" {
  value = aws_iam_role.ingestor_task.arn
}

output "ingestor_task_role_name" {
  value = aws_iam_role.ingestor_task.name
}
