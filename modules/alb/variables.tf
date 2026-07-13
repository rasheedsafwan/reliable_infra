variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  description = "List of public subnet IDs for the ALB itself"
  type        = list(string)
}

variable "alb_sg_id" {
  type = string
}