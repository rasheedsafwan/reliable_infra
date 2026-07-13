variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "ec2_sg_id" {
  type = string
}

variable "instance_profile_name" {
  description = "IAM instance profile granting EFS mount + Secrets Manager read permissions"
  type        = string
}

variable "efs_id" {
  description = "EFS filesystem ID to mount in user-data"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs the ASG should launch instances into (both AZs)"
  type        = list(string)
}

variable "target_group_arn" {
  description = "ALB target group ARN to attach instances to"
  type        = string
}