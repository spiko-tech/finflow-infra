variable "ecs_cluster" {}


resource "aws_cloudwatch_log_group" "api" {
  name              = "/ecs/finflow-api"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_group" "worker" {
  name              = "/ecs/finflow-worker"
  retention_in_days = 30
}

