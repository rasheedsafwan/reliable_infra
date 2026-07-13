variable "vpc_id" {
  description = "VPC to associate the private hosted zone with"
  type        = string
}

variable "alb_dns_name" {
  type = string
}

variable "alb_zone_id" {
  type = string
}

variable "unique_suffix" {
  description = "Random suffix to keep the S3 bucket name globally unique"
  type        = string
}