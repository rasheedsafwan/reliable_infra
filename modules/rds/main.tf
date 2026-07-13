resource "aws_db_subnet_group" "this" {
  name       = "reliable-infra-db-subnets"
  subnet_ids = var.private_subnet_ids
}

resource "aws_db_instance" "this" {
  identifier                = "reliable-infra-db"
  engine                    = "mysql"
  engine_version            = "8.0"
  instance_class            = var.db_instance_class # e.g. db.t3.medium
  allocated_storage         = 20
  db_name                   = "reliable_infra_db"
  username                  = var.db_username
  password                  = var.db_password # pull from a secret manager in real life, never hardcode
  multi_az                  = false           # true for production                         
  db_subnet_group_name      = aws_db_subnet_group.this.name
  vpc_security_group_ids    = [var.rds_sg_id]
  backup_retention_period   = 1
  skip_final_snapshot       = true # false for production
  final_snapshot_identifier = "reliable-infra-final-snapshot"
}