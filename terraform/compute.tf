locals {
  manager_userdata = join("\n", [
    file("${path.module}/../docs/userdata-swarm-manager.sh"),
    <<-EOT
    apt-get update -y
    apt-get install -y mysql-client jq || apt-get install -y default-mysql-client jq
    S=$(aws secretsmanager get-secret-value --secret-id Mydbsecret --query SecretString --output text)
    H=$(echo "$S" | jq -r .host)
    U=$(echo "$S" | jq -r .user)
    P=$(echo "$S" | jq -r .password)
    for i in $(seq 1 30); do
      mysql -h "$H" -u "$U" -p"$P" STUDENTS -e "CREATE TABLE IF NOT EXISTS students(id INT NOT NULL AUTO_INCREMENT, name VARCHAR(255) NOT NULL, address VARCHAR(255) NOT NULL, city VARCHAR(255) NOT NULL, state VARCHAR(255) NOT NULL, email VARCHAR(255) NOT NULL, phone VARCHAR(100) NOT NULL, PRIMARY KEY (id));" && break
      sleep 20
    done
    docker service create --name app --replicas 3 -p 80:80 ${var.image}
    EOT
  ])
}

resource "aws_instance" "manager" {
  ami                         = var.ami_id
  instance_type               = "t3.micro"
  key_name                    = "vockey"
  subnet_id                   = data.aws_subnets.default.ids[0]
  vpc_security_group_ids      = [aws_security_group.nodes.id, aws_security_group.manager.id]
  iam_instance_profile        = "LabInstanceProfile"
  associate_public_ip_address = true
  user_data                   = local.manager_userdata

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  tags = { Name = "swarm-manager" }

  depends_on = [aws_secretsmanager_secret_version.db]
}

resource "aws_launch_template" "worker" {
  name          = "lt-student"
  image_id      = var.ami_id
  instance_type = "t3.micro"
  key_name      = "vockey"
  user_data     = base64encode(file("${path.module}/../docs/userdata-swarm-worker.sh"))

  iam_instance_profile {
    name = "LabInstanceProfile"
  }
  vpc_security_group_ids = [aws_security_group.nodes.id]

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }
}

resource "aws_lb_target_group" "tg" {
  name     = "tg-student"
  port     = 80
  protocol = "HTTP"
  vpc_id   = data.aws_vpc.default.id

  health_check {
    path = "/"
  }
}

resource "aws_lb" "alb" {
  name               = "alb-student"
  load_balancer_type = "application"
  subnets            = data.aws_subnets.default.ids
  security_groups    = [aws_security_group.alb.id]
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg.arn
  }
}

resource "aws_autoscaling_group" "asg" {
  name                      = "asg-student"
  min_size                  = 2
  max_size                  = 4
  desired_capacity          = 2
  vpc_zone_identifier       = data.aws_subnets.default.ids
  target_group_arns         = [aws_lb_target_group.tg.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300
  wait_for_capacity_timeout = "0"

  launch_template {
    id      = aws_launch_template.worker.id
    version = "$Latest"
  }

  depends_on = [aws_instance.manager]
}

resource "aws_autoscaling_policy" "cpu" {
  name                   = "cpu-50"
  autoscaling_group_name = aws_autoscaling_group.asg.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50
  }
}
