output "internal_alb_url" {
  description = "Internal HTTPS endpoint accessible via Direct Connect / corporate VPN"
  value       = "https://${module.ecs_services.alb_dns_name}"
}

output "ecs_cluster_name" {
  value = module.ecs_services.ecs_cluster_name
}

output "audit_bucket_name" {
  value = module.rag_storage.audit_bucket_name
}

output "kb_bucket_name" {
  value = module.rag_storage.kb_bucket_name
}

output "opensearch_endpoint" {
  value = module.rag_storage.opensearch_endpoint
}
