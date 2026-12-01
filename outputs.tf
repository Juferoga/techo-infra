output "vpc_id" {
  value = module.red.vpc_id
}

output "alb_dns_name" {
  value = module.balanceador.alb_dns_name
}

output "cloudfront_domain_names" {
  value = module.almacenamiento.cloudfront_domain_names
}

output "files_bucket_name" {
  value = module.almacenamiento.files_bucket_name
}

output "database_endpoint" {
  value = module.base_datos.endpoint
}

output "domain_events_topic_arn" {
  value = module.mensajeria.topic_arn
}

output "queue_urls" {
  value = module.mensajeria.queue_urls
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}

output "ecs_services" {
  value = { for k, svc in module.servicio_ecs : k => svc.service_name }
}

output "reminders_function_arn" {
  value = module.funciones.reminders_function_arn
}

output "receipts_function_arn" {
  value = module.funciones.receipts_function_arn
}
