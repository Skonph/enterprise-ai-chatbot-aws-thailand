output "vpc_id" {
  value = aws_vpc.main.id
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "sg_alb_id" {
  value = aws_security_group.alb.id
}

output "sg_app_id" {
  value = aws_security_group.app.id
}

output "sg_ingest_id" {
  value = aws_security_group.ingest.id
}

output "sg_aigw_id" {
  value = aws_security_group.aigw.id
}

output "sg_opensearch_id" {
  value = aws_security_group.opensearch.id
}
