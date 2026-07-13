variable "vpc_cidr" {
  description = "The CIDR block for the VPC."
  type        = string
  default     = "10.0.0.0/16"   
}

variable "public_subnets" {
  description = "A map of public subnets with their CIDR blocks and availability zones."
  type = map(object({
    cidr_block = string
    az         = string
  }))
  default = {
    "az1" = { cidr_block = "10.0.1.0/24", az = "us-east-1a" }
    "az2" = { cidr_block = "10.0.2.0/24", az = "us-east-1b" }
  }
}

variable "private_subnets" {
  description = "A map of private subnets with their CIDR blocks and availability zones."
  type = map(object({
    cidr_block = string
    az         = string
  }))
  default = {
    "az1" = { cidr_block = "10.0.11.0/24", az = "us-east-1a" }
    "az2" = { cidr_block = "10.0.12.0/24", az = "us-east-1b" }
  }
}

