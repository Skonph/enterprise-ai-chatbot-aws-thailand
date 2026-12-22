# Production Thailand Environment (ap-southeast-7) — Zero .trivyignore baseline (EC-F-07)
module "vpc" {
  source                  = "../../modules/vpc"
  project_name            = var.project_name
  aws_region              = var.aws_region
  my_ip_cidr              = var.my_ip_cidr
  enable_nat_gateway      = true
  map_public_ip_on_launch = false
  restrict_sg_egress      = true
}

module "security" {
  source                 = "../../modules/security"
  project_name           = var.project_name
  aws_region             = var.aws_region
  is_production          = true
  cloudflare_account_id  = var.cloudflare_account_id
  cloudflare_api_token   = var.cloudflare_api_token
  ai_gateway_virtual_key = var.ai_gateway_virtual_key
  ai_gateway_admin_key   = var.ai_gateway_admin_key
}

module "rag_storage" {
  source                    = "../../modules/rag_storage"
  project_name              = var.project_name
  aws_region                = var.aws_region
  kms_key_arn               = module.security.kms_key_arn
  private_subnet_ids        = module.vpc.private_subnet_ids
  sg_opensearch_id          = module.vpc.sg_opensearch_id
  opensearch_password       = module.security.opensearch_password
  opensearch_instance_type  = var.opensearch_instance_type
  opensearch_instance_count = var.opensearch_az_count
  opensearch_zone_awareness = var.opensearch_az_count > 1
  is_production             = true
  audit_retention_days      = var.audit_retention_days
}

module "build_pipeline" {
  source        = "../../modules/build_pipeline"
  project_name  = var.project_name
  aws_region    = var.aws_region
  kms_key_arn   = module.security.kms_key_arn
  is_production = true
}

module "ecs_services" {
  source                            = "../../modules/ecs_services"
  project_name                      = var.project_name
  aws_region                        = var.aws_region
  vpc_id                            = module.vpc.vpc_id
  public_subnet_ids                 = module.vpc.public_subnet_ids
  ecs_subnet_ids                    = module.vpc.private_subnet_ids
  assign_public_ip                  = false
  sg_alb_id                         = module.vpc.sg_alb_id
  sg_app_id                         = module.vpc.sg_app_id
  sg_aigw_id                        = module.vpc.sg_aigw_id
  sg_ingest_id                      = module.vpc.sg_ingest_id
  ecs_execution_role_arn            = module.security.ecs_execution_role_arn
  aigw_task_role_arn                = module.security.aigw_task_role_arn
  aigw_task_role_name               = module.security.aigw_task_role_name
  chatbot_task_role_arn             = module.security.chatbot_task_role_arn
  chatbot_task_role_name            = module.security.chatbot_task_role_name
  ingestor_task_role_arn            = module.security.ingestor_task_role_arn
  ingestor_task_role_name           = module.security.ingestor_task_role_name
  kms_key_arn                       = module.security.kms_key_arn
  ecr_ai_gateway_url                = module.build_pipeline.ecr_ai_gateway_url
  ecr_chatbot_ui_url                = module.build_pipeline.ecr_chatbot_ui_url
  ecr_rag_ingestor_url              = module.build_pipeline.ecr_rag_ingestor_url
  chatbot_ui_image_tag              = var.chatbot_ui_image_tag
  rag_ingestor_image_tag            = var.rag_ingestor_image_tag
  kb_bucket_name                    = module.rag_storage.kb_bucket_name
  kb_bucket_arn                     = module.rag_storage.kb_bucket_arn
  audit_bucket_name                 = module.rag_storage.audit_bucket_name
  audit_bucket_arn                  = module.rag_storage.audit_bucket_arn
  sqs_queue_url                     = module.rag_storage.sqs_queue_url
  sqs_queue_arn                     = module.rag_storage.sqs_queue_arn
  dynamodb_table_name               = module.rag_storage.dynamodb_table_name
  dynamodb_table_arn                = module.rag_storage.dynamodb_table_arn
  opensearch_endpoint               = module.rag_storage.opensearch_endpoint
  opensearch_password_secret_arn    = module.security.opensearch_password_secret_arn
  jwt_secret_arn                    = module.security.jwt_secret_arn
  cloudflare_account_id_secret_arn  = module.security.cloudflare_account_id_secret_arn
  cloudflare_api_token_secret_arn   = module.security.cloudflare_api_token_secret_arn
  ai_gateway_virtual_key_secret_arn = module.security.ai_gateway_virtual_key_secret_arn
  ai_gateway_admin_key_secret_arn   = module.security.ai_gateway_admin_key_secret_arn
  bedrock_model_id                  = var.bedrock_model_id
  cloudflare_model_id               = var.cloudflare_model_id
  ai_gateway_image                  = var.ai_gateway_image
  alb_internal                      = true
  require_https                     = true
  alb_certificate_arn               = var.alb_certificate_arn
  log_retention_days                = var.log_retention_days
  app_env                           = "production"
  auth_mode                         = "oidc"
  entra_tenant_id                   = var.entra_tenant_id
  entra_client_id                   = var.entra_client_id
}
