resource "aws_db_instance" "db" {
  identifier             = "student-db"
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = "STUDENTS"
  username               = "admin"
  password               = var.db_password
  multi_az               = true
  publicly_accessible    = false
  vpc_security_group_ids = [aws_security_group.rds.id]
  skip_final_snapshot    = true
  apply_immediately      = true
}

# L'app lit exactement ce secret (config.js) : le nom ne doit pas changer
resource "aws_secretsmanager_secret" "db" {
  name                    = "Mydbsecret"
  recovery_window_in_days = 0
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    user     = "admin"
    password = var.db_password
    host     = aws_db_instance.db.address
    db       = "STUDENTS"
  })
}
