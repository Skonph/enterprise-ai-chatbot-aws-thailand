output "kb_bucket_name" {
  value = aws_s3_bucket.kb_raw.bucket
}

output "audit_bucket_name" {
  value = aws_s3_bucket.audit_logs.bucket
}

output "sqs_queue_url" {
  value = aws_sqs_queue.ingest.url
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.chat_sessions.name
}

output "opensearch_endpoint" {
  value = aws_opensearch_domain.kb.endpoint
}
