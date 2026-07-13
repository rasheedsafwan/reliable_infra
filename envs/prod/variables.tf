variable "region" {
  type    = string
  default = "us-east-1"
}

variable "db_username" {
  type    = string
  default = "admin"
}

variable "db_password" {
  type      = string
  sensitive = true
}

# variable "hosted_zone_id" {
#   type = string
# }

# variable "domain_name" {
#   type    = string
#   default = "app.reliable-infra.com"
# }



variable "unique_suffix" {
  description = "Unique string appended to globally-unique resource names (e.g. S3 buckets)"
  type        = string
}