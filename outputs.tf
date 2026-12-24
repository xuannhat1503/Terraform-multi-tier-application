output "alb_dns_name" {
  description = "Open this address in a browser to reach the application"
  value       = module.autoscaling.alb_dns_name
}

output "db_endpoint" {
  description = "RDS connection endpoint"
  value       = module.database.db_endpoint
}