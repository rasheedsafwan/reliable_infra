data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_launch_template" "app" {
  name_prefix   = "reliable-infra-"
  image_id      = data.aws_ami.amazon_linux.id
  instance_type = var.instance_type

  vpc_security_group_ids = [var.ec2_sg_id]

  iam_instance_profile {
    name = var.instance_profile_name
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y amazon-efs-utils httpd

    # --- Mount shared EFS storage ---
    mkdir -p /var/www/html/shared
    mount -t efs ${var.efs_id}:/ /var/www/html/shared
    echo "${var.efs_id}:/ /var/www/html/shared efs defaults,_netdev 0 0" >> /etc/fstab
    chown -R apache:apache /var/www/html/shared

    # --- ALB health check endpoint ---
    echo "OK" > /var/www/html/health

    # --- Simple placeholder homepage ---
    echo "<h1>This Infrastructure is running on $(hostname)</h1>" > /var/www/html/index.html

    systemctl enable httpd
    systemctl start httpd
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "reliable-infra-app" }
  }
}

resource "aws_autoscaling_group" "app" {
  name                      = "reliable-infra-asg"
  desired_capacity          = 2
  min_size                  = 2
  max_size                  = 4
  vpc_zone_identifier       = var.private_subnet_ids
  target_group_arns         = [var.target_group_arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "reliable-infra-app"
    propagate_at_launch = true
  }
}