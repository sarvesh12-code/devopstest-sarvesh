variable "name"  { type = string }
variable "cluster_arn"  { type = string }
variable "cluster_name" { type = string }
variable "desired_count" { type = number }

variable "container_port" { type = number }
variable "image"          { type = string }

variable "target_group_arn" { type = string }
variable "vpc_id"           { type = string }
variable "subnets"          { type = list(string) }
variable "ecs_service_sg_ingress_from_alb" { type = string }

variable "env" {
  type = list(object({ name = string, value = string }))
  default = []
}

resource "aws_iam_role" "task_execution" {
  name               = "${var.name}-task-exec"
  assume_role_policy = data.aws_iam_policy_document.task_trust.json
}

resource "aws_iam_role_policy_attachment" "task_exec_attach" {
  role       = aws_iam_role.task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

data "aws_iam_policy_document" "task_trust" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
     identifiers = ["ecs-tasks.amazonaws.com"]
    } 

  }
}

resource "aws_security_group" "service" {
  name   = "${var.name}-svc-sg"
  vpc_id = var.vpc_id
  ingress { 
    from_port = var.container_port 
    to_port = var.container_port 
    protocol = "tcp" 
    security_groups = [var.ecs_service_sg_ingress_from_alb] 
  }
  egress  { 
    from_port = 0 
    to_port = 0 
    protocol = "-1" 
    cidr_blocks = ["0.0.0.0/0"] 
  }
}

resource "aws_ecs_task_definition" "this" {
  family                   = "${var.name}-task"
  requires_compatibilities = ["EC2"]
  network_mode             = "awsvpc"
  cpu                      = "256"
  memory                   = "512"
  execution_role_arn       = aws_iam_role.task_execution.arn

  container_definitions = jsonencode([
    {
      name      = "app",
      image     = var.image,
      essential = true,
      portMappings = [{ containerPort = var.container_port, hostPort = var.container_port, protocol = "tcp" }],
      environment = [for e in var.env : { name = e.name, value = e.value }],
      logConfiguration = {
        logDriver = "awslogs",
        options = {
          awslogs-group         = "/ecs/${var.name}",
          awslogs-region        = data.aws_region.current.name,
          awslogs-stream-prefix = "app"
        }
      }
    }
  ])
}

resource "aws_cloudwatch_log_group" "this" {
  name              = "/ecs/${var.name}"
  retention_in_days = 7
}

data "aws_region" "current" {}

resource "aws_ecs_service" "this" {
  name            = "${var.name}-svc"
  cluster         = var.cluster_arn
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count
  launch_type     = "EC2"

  network_configuration {
    subnets         = var.subnets
    security_groups = [aws_security_group.service.id]
  }

  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "app"
    container_port   = var.container_port
  }

  depends_on = [aws_cloudwatch_log_group.this]
}

output "service_name" { value = aws_ecs_service.this.name }
