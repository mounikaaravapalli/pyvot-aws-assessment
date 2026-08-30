output "url" {
  value = "http://${aws_lb.main.dns_name}"
}
output "region" {
  value = var.region
}
output "frontend_repository_url" {
  value = aws_ecr_repository.frontend.repository_url
}
output "backend_repository_url" {
  value = aws_ecr_repository.backend.repository_url
}

