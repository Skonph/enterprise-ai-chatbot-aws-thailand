output "kb_bucket_name" {
  value = aws_s3_bucket.kb_raw.bucket
}

output "kb_bucket_arn" {
  value = aws_s3_bucket.kb_raw.arn
}

output "audit_bucket_name" {
  value = aws_s3_bucket.audit_logs.bucket
}

output "audit_bucket_arn" {
  value = aws_s3_bucket.audit_logs.arn
}

output "sqs_queue_url" {
  value = aws_sqs_queue.ingest.url
}

output "sqs_queue_arn" {
  value = aws_sqs_queue.ingest.arn
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.chat_sessions.name
}

output "dynamodb_table_arn" {
  value = aws_dynamodb_table.chat_sessions.arn
}

output "opensearch_endpoint" {
  value = aws_opensearch_domain.kb.endpoint
}
