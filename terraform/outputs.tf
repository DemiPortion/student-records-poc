output "alb_dns" {
  value = aws_lb.alb.dns_name
}

output "manager_public_ip" {
  value = aws_instance.manager.public_ip
}

output "rds_endpoint" {
  value = aws_db_instance.db.address
}
