variable "private_subnet_ids" {
  description = "Map or list of private subnet IDs, one mount target created per subnet"
  type        = list(string)
}

variable "efs_sg_id" {
  description = "Security group ID allowing NFS (port 2049) from EC2"
  type        = string
}