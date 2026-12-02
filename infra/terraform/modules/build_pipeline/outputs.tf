output "ecr_ai_gateway_url" {
  value = aws_ecr_repository.ai_gateway.repository_url
}

output "ecr_chatbot_ui_url" {
  value = aws_ecr_repository.chatbot_ui.repository_url
}

output "ecr_rag_ingestor_url" {
  value = aws_ecr_repository.rag_ingestor.repository_url
}

output "build_source_bucket" {
  value = aws_s3_bucket.build_source.bucket
}

output "codebuild_project_name" {
  value = aws_codebuild_project.containers.name
}
