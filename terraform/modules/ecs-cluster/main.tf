variable "name"            { type = string }
variable "vpc_id"          { type = string }
variable "private_subnets" { type = list(string) }
variable "desired_capacity" { type = number }
variable "min_size"        { type = number }
variable "max_size"        { type = number }

resource "aws_ecs_cluster" "this" {
  name = var.name
}

resource "aws_security_group" "ecs_instances" {
  name        = "${var.name}-ecs-instances-sg"
  description = "ECS EC2 instances"
  vpc_id      = var.vpc_id
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
}

}

resource "aws_iam_role" "ecs_instance_role" {
  name               = "${var.name}-ecs-instance-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_trust.json
}

data "aws_iam_policy_document" "ec2_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals { 
      type = "Service" 
      identifiers = ["ec2.amazonaws.com"] 
    }
  }
}

resource "aws_iam_role_policy_attachment" "ecs_instance" {
  role       = aws_iam_role.ecs_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEC2ContainerServiceforEC2Role"
}

resource "aws_iam_instance_profile" "ecs_instance_profile" {
  name = "${var.name}-ecs-instance-profile"
  role = aws_iam_role.ecs_instance_role.name
}

data "aws_ssm_parameter" "ecs_ami" {
  name = "/aws/service/ecs/optimized-ami/amazon-linux-2/recommended/image_id"
}

resource "aws_launch_template" "this" {
  name_prefix   = "${var.name}-lt-"
  image_id      = data.aws_ssm_parameter.ecs_ami.value
  instance_type = "t3.medium"

  iam_instance_profile { name = aws_iam_instance_profile.ecs_instance_profile.name }

  user_data = base64encode(<<EOF
#!/bin/bash
echo ECS_CLUSTER=${var.name} >> /etc/ecs/ecs.config
EOF
  )

  network_interfaces {
    security_groups = [aws_security_group.ecs_instances.id]
  }
}

resource "aws_autoscaling_group" "this" {
  name                = "${var.name}-asg"
  min_size            = var.min_size
  max_size            = var.max_size
  desired_capacity    = var.desired_capacity
  vpc_zone_identifier = var.private_subnets
  health_check_type   = "EC2"
  launch_template {
    id      = aws_launch_template.this.id
    version = "$Latest"
  }
  tag { 
    key = "Name" 
    value = "${var.name}-ecs" 
    propagate_at_launch = true 
  }
}

resource "aws_ecs_capacity_provider" "this" {
  name = "${replace(var.name, "ecs-", "")}-cp"
  auto_scaling_group_provider {
    auto_scaling_group_arn = aws_autoscaling_group.this.arn
    managed_scaling { 
      status = "ENABLED" 
      target_capacity = 100 
    }
  }
}

resource "aws_ecs_cluster_capacity_providers" "this" {
  cluster_name       = aws_ecs_cluster.this.name
  capacity_providers = [aws_ecs_capacity_provider.this.name]
  default_capacity_provider_strategy { 
    capacity_provider = aws_ecs_capacity_provider.this.name 
    weight = 1 
  }
}

output "cluster_name"        { 
  value = aws_ecs_cluster.this.name 
}
output "cluster_arn"         { 
  value = aws_ecs_cluster.this.arn 
}
output "ecs_instances_sg_id" { 
  value = aws_security_group.ecs_instances.id 
}
