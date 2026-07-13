variable "private_subnet_ids" {
  description = "List of private subnet IDs for the DB subnet group (needs at least 2 AZs)"
  type        = list(string)
}

variable "db_instance_class" {
  description = "RDS instance size"
  type        = string
  default     = "db.t3.micro"
}

variable "db_username" {
  description = "Master username for the database"
  type        = string
  default     = "admin"
}

variable "db_password" {
  description = "Master password for the database"
  type        = string
  sensitive   = true
}

variable "rds_sg_id" {
  description = "Security group ID allowing MySQL (port 3306) from EC2"
  type        = string
}