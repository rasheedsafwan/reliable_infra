output "alb_sg_id" { value = aws_security_group.alb.id }
output "ec2_sg_id" { value = aws_security_group.ec2.id }
output "rds_sg_id" { value = aws_security_group.rds.id }
output "efs_sg_id" { value = aws_security_group.efs.id }
output "instance_profile_name" {
  value       = aws_iam_instance_profile.ec2_profile.name
  description = "The dynamic name of the IAM Instance Profile"
}