variable "eks_cluster" {}

resource "aws_cloudwatch_log_group" "api" {
  name              = "/eks/finflow-api"
  retention_in_days = 30
}

resource "aws_cloudwatch_log_group" "worker" {
  name              = "/eks/finflow-worker"
  retention_in_days = 30
}
