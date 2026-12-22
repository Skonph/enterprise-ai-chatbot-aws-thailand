data "aws_caller_identity" "current" {}

resource "random_id" "suffix" {
  byte_length = 3
}

# Raw Knowledge Base S3 Bucket (KMS encrypted)
resource "aws_s3_bucket" "kb_raw" {
  bucket        = "${var.project_name}-kb-${random_id.suffix.hex}"
  force_destroy = !var.is_production
}

resource "aws_s3_bucket_public_access_block" "kb_raw" {
  bucket                  = aws_s3_bucket.kb_raw.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "kb_raw" {
  bucket = aws_s3_bucket.kb_raw.id
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.kms_key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}

# Immutable Audit Log S3 Bucket (S3 Object Lock WORM enabled in production for CCA Sec. 26)
resource "aws_s3_bucket" "audit_logs" {
  bucket              = "${var.project_name}-audit-${random_id.suffix.hex}"
  force_destroy       = !var.is_production
  object_lock_enabled = var.is_production
}

resource "aws_s3_bucket_versioning" "audit_logs" {
  bucket = aws_s3_bucket.audit_logs.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_object_lock_configuration" "audit_logs" {
  count  = var.is_production ? 1 : 0
  bucket = aws_s3_bucket.audit_logs.id

  rule {
    default_retention {
      mode = "COMPLIANCE"
      days = var.audit_retention_days
    }
  }

  depends_on = [aws_s3_bucket_versioning.audit_logs]
}

resource "aws_s3_bucket_public_access_block" "audit_logs" {
  bucket                  = aws_s3_bucket.audit_logs.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "audit_logs" {
  bucket = aws_s3_bucket.audit_logs.id
  rule {
    apply_server_side_encryption_by_default {
      kms_master_key_id = var.kms_key_arn
      sse_algorithm     = "aws:kms"
    }
  }
}

# SQS Ingestion Queue + DLQ
resource "aws_sqs_queue" "ingest_dlq" {
  name              = "${var.project_name}-ingest-dlq"
  kms_master_key_id = var.kms_key_arn
}

resource "aws_sqs_queue" "ingest" {
  name                       = "${var.project_name}-ingest-queue"
  visibility_timeout_seconds = 120
  kms_master_key_id          = var.kms_key_arn
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.ingest_dlq.arn
    maxReceiveCount     = 3
  })
}

resource "aws_sqs_queue_policy" "ingest" {
  queue_url = aws_sqs_queue.ingest.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { Service = "s3.amazonaws.com" }
        Action    = "sqs:SendMessage"
        Resource  = aws_sqs_queue.ingest.arn
        Condition = {
          ArnEquals = {
            "aws:SourceArn" = aws_s3_bucket.kb_raw.arn
          }
        }
      }
    ]
  })
}

resource "aws_s3_bucket_notification" "kb_events" {
  bucket = aws_s3_bucket.kb_raw.id

  queue {
    queue_arn = aws_sqs_queue.ingest.arn
    events    = ["s3:ObjectCreated:*"]
  }

  depends_on = [aws_sqs_queue_policy.ingest]
}

# DynamoDB Chat History & Sessions
resource "aws_dynamodb_table" "chat_sessions" {
  name         = "${var.project_name}-chat-sessions"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "session_id"
  range_key    = "timestamp"

  attribute {
    name = "session_id"
    type = "S"
  }

  attribute {
    name = "timestamp"
    type = "S"
  }

  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_key_arn
  }
}

# Amazon OpenSearch Service (Single-node t3.small.search in ap-southeast-7 for MVP)
resource "aws_opensearch_domain" "kb" {
  domain_name    = substr("${var.project_name}-kb", 0, 28)
  engine_version = "OpenSearch_2.15"

  cluster_config {
    instance_type          = var.opensearch_instance_type
    instance_count         = var.opensearch_instance_count
    zone_awareness_enabled = var.opensearch_zone_awareness
  }

  ebs_options {
    ebs_enabled = true
    volume_size = 10
    volume_type = "gp3"
  }

  vpc_options {
    subnet_ids         = var.opensearch_zone_awareness ? var.private_subnet_ids : [var.private_subnet_ids[0]]
    security_group_ids = [var.sg_opensearch_id]
  }

  encrypt_at_rest {
    enabled    = true
    kms_key_id = var.kms_key_arn
  }

  node_to_node_encryption {
    enabled = true
  }

  domain_endpoint_options {
    enforce_https       = true
    tls_security_policy = "Policy-Min-TLS-1-2-2019-07"
  }

  advanced_security_options {
    enabled                        = true
    internal_user_database_enabled = true
    master_user_options {
      master_user_name     = var.opensearch_username
      master_user_password = var.opensearch_password
    }
  }

  access_policies = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root" }
        Action    = "es:*"
        Resource  = "arn:aws:es:${var.aws_region}:${data.aws_caller_identity.current.account_id}:domain/${substr("${var.project_name}-kb", 0, 28)}/*"
      }
    ]
  })
}
