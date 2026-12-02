output "demo_url" {
  description = "Open this URL in your browser after running scripts/deploy-mvp.sh"
  value       = "http://${module.ecs_services.alb_dns_name}"
}

output "ecs_cluster_name" {
  value = module.ecs_services.ecs_cluster_name
}

output "codebuild_project_name" {
  value = module.build_pipeline.codebuild_project_name
}

output "build_source_bucket" {
  value = module.build_pipeline.build_source_bucket
}

output "kb_bucket_name" {
  value = module.rag_storage.kb_bucket_name
}

output "audit_bucket_name" {
  value = module.rag_storage.audit_bucket_name
}

output "opensearch_endpoint" {
  value = module.rag_storage.opensearch_endpoint
}
