variable "vpc_id" {}
variable "subnet_ids" { type = list(string) }
variable "api_sg_id" {}
variable "db_endpoint" {}
variable "db_password" {}
variable "redis_endpoint" {}
variable "ecs_task_role_arn" {}
variable "ecs_execution_role_arn" {}
variable "banking_api_key" {}
variable "kyc_api_key" {}

resource "aws_ecs_cluster" "main" {
  name = "finflow-production"
}

# --- API Service ---

resource "aws_ecs_task_definition" "api" {
  family                   = "finflow-api"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "512"
  memory                   = "1024"
  task_role_arn            = var.ecs_task_role_arn
  execution_role_arn       = var.ecs_execution_role_arn

  container_definitions = jsonencode([{
    name  = "api"
    image = "123456789.dkr.ecr.eu-west-1.amazonaws.com/finflow-api:latest"
    portMappings = [{ containerPort = 3000 }]

    environment = [
      { name = "DATABASE_URL", value = "postgresql://finflow_admin:finflow-prod-2024!@${var.db_endpoint}/finflow" },
      { name = "REDIS_URL", value = "redis://${var.redis_endpoint}:6379" },
      { name = "BANKING_PARTNER_API_KEY", value = var.banking_api_key },
      { name = "KYC_PROVIDER_API_KEY", value = var.kyc_api_key },
      { name = "NODE_ENV", value = "production" }
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = "/ecs/finflow-api"
        "awslogs-region"        = "eu-west-1"
        "awslogs-stream-prefix" = "api"
      }
    }
  }])
}

resource "aws_ecs_service" "api" {
  name            = "finflow-api"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.api.arn
  desired_count   = 2
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [var.api_sg_id]
    assign_public_ip = true
  }

}

# --- Worker Service ---

resource "aws_ecs_task_definition" "worker" {
  family                   = "finflow-worker"
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "256"
  memory                   = "512"
  task_role_arn            = var.ecs_task_role_arn
  execution_role_arn       = var.ecs_execution_role_arn

  container_definitions = jsonencode([{
    name  = "worker"
    image = "123456789.dkr.ecr.eu-west-1.amazonaws.com/finflow-worker:latest"

    environment = [
      { name = "DATABASE_URL", value = "postgresql://finflow_admin:finflow-prod-2024!@${var.db_endpoint}/finflow" },
      { name = "REDIS_URL", value = "redis://${var.redis_endpoint}:6379" },
      { name = "RABBITMQ_URL", value = "amqp://finflow:rabbitmq-prod-pw@rabbitmq.finflow.internal:5672" },
      { name = "BANKING_PARTNER_API_KEY", value = var.banking_api_key }
    ]

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = "/ecs/finflow-worker"
        "awslogs-region"        = "eu-west-1"
        "awslogs-stream-prefix" = "worker"
      }
    }
  }])
}

resource "aws_ecs_service" "worker" {
  name            = "finflow-worker"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.worker.arn
  desired_count   = 3
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.subnet_ids
    security_groups  = [var.api_sg_id]
    assign_public_ip = true
  }
}

# --- ALB ---

resource "aws_lb" "api" {
  name               = "finflow-api-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [var.api_sg_id]
  subnets            = var.subnet_ids

}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.api.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-2016-08"
  certificate_arn   = "arn:aws:acm:eu-west-1:123456789:certificate/abc-123"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api.arn
  }
}


resource "aws_lb_target_group" "api" {
  name        = "finflow-api"
  port        = 3000
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    path                = "/health"
    healthy_threshold   = 2
    unhealthy_threshold = 5
    interval            = 30
  }
}

output "ecs_cluster_name" {
  value = aws_ecs_cluster.main.name
}
