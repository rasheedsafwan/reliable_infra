resource "aws_security_group" "alb" {
    name       = "alb-sg"
    vpc_id     = var.vpc_id
    ingress {
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_blocks = ["0.0.0.0/0"]
    }
    # ingress {
    #     from_port   = 443
    #     to_port     = 443
    #     protocol    = "tcp"
    #     cidr_blocks = ["0.0.0.0/0"]
    # }
    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_security_group" "ec2" {
    name       = "ec2-sg"
    vpc_id     = var.vpc_id
    ingress {
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        security_groups = [aws_security_group.alb.id] # only the ALB can reach EC2
    }
    egress {
        from_port   = 0
        to_port     = 0
        protocol    = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_security_group" "rds" {
  name       = "rds-sg"
  vpc_id     = var.vpc_id
  ingress {
    from_port   = 3306
    to_port     = 3306
    protocol    = "tcp"
    security_groups = [aws_security_group.ec2.id] # only the EC2 can reach
}
}

resource "aws_security_group" "efs" {
    name       = "efs-sg"
    vpc_id     = var.vpc_id
    ingress {
        from_port   = 2049
        to_port     = 2049
        protocol    = "tcp"
        security_groups = [aws_security_group.ec2.id] # only the EC2 can reach
    }
  
}

# 1. Create the IAM Role for EC2
resource "aws_iam_role" "ec2_role" {
  name = "reliable-infra-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action    = "sts:AssumeRole"
        Effect    = "Allow"
        Principal = { Service = "ec2.amazonaws.com" }
      }
    ]
  })
}


# 2. Create the Instance Profile Container that the EC2 actually attaches to
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "reliable-infra-ec2-profile"
  role = aws_iam_role.ec2_role.name
}