variable "vpc_id" {}
variable "subnet_ids" { type = list(string) }
variable "api_sg_id" {}

# --- RDS PostgreSQL ---

resource "aws_db_subnet_group" "main" {
  name       = "finflow-db-subnet"
  subnet_ids = var.subnet_ids
}

resource "aws_db_instance" "postgres" {
  identifier     = "finflow-production"
  engine         = "postgres"
  engine_version = "13.13"
  instance_class = "db.r5.large"

  allocated_storage = 100
  storage_encrypted = true

  db_name  = "finflow"
  username = "finflow_admin"
  password = "finflow-prod-2024!"

  multi_az               = true
  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = true

  backup_retention_period = 7
  skip_final_snapshot     = true

}

resource "aws_security_group" "rds" {
  name   = "finflow-rds"
  vpc_id = var.vpc_id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [var.api_sg_id]
  }

  ingress {
    description = "Direct access from office"
    from_port   = 5432
    to_port     = 5432
    protocol    = "tcp"
    cidr_blocks = ["82.123.45.67/32"]
  }
}

# --- ElastiCache Redis ---

resource "aws_elasticache_cluster" "redis" {
  cluster_id           = "finflow-cache"
  engine               = "redis"
  node_type            = "cache.r6g.large"
  num_cache_nodes      = 1
  port                 = 6379
  subnet_group_name    = aws_elasticache_subnet_group.main.name
  security_group_ids   = [aws_security_group.redis.id]

}

resource "aws_elasticache_subnet_group" "main" {
  name       = "finflow-cache-subnet"
  subnet_ids = var.subnet_ids
}

resource "aws_security_group" "redis" {
  name   = "finflow-redis"
  vpc_id = var.vpc_id

  ingress {
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = [var.api_sg_id]
  }
}

# --- S3 ---

resource "aws_s3_bucket" "client_documents" {
  bucket = "finflow-client-documents"
}


resource "aws_s3_bucket_policy" "client_documents" {
  bucket = aws_s3_bucket.client_documents.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { AWS = "*" }
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.client_documents.arn}/*"
      Condition = {
        StringEquals = {
          "aws:PrincipalType" = "Account"
        }
      }
    }]
  })
}

output "db_endpoint" {
  value = aws_db_instance.postgres.endpoint
}

output "redis_endpoint" {
  value = aws_elasticache_cluster.redis.cache_nodes[0].address
}
