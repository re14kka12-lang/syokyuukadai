output "region" {
  value = var.region
}

output "instance_id" {
  value = aws_instance.app.id
}

output "db_identifier" {
  value = aws_db_instance.main.identifier
}
