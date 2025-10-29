variable "name"            { type = string }
variable "vpc_id"          { type = string }
variable "private_subnets" { type = list(string) }
variable "username"        { type = string }
variable "allowed_sg_ids"  { type = list(string) }
variable "password" {
  type      = string
  sensitive = true
}
resource "aws_security_group" "docdb" {
  name   = "${var.name}-docdb-sg"
  vpc_id = var.vpc_id
  ingress {
    from_port       = 27017
    to_port         = 27017
    protocol        = "tcp"
    security_groups = var.allowed_sg_ids
  }
  egress { 
    from_port = 0 
    to_port = 0 
    protocol = "-1" 
    cidr_blocks = ["0.0.0.0/0"] 
  }
}

resource "aws_docdb_subnet_group" "this" {
  name       = "${var.name}-docdb-sng"
  subnet_ids = var.private_subnets
}

resource "aws_docdb_cluster" "this" {
  cluster_identifier = "${var.name}-docdb"
  master_username    = var.username
  master_password    = var.password
  engine             = "docdb"
  port               = 27017
  db_subnet_group_name   = aws_docdb_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.docdb.id]
}

resource "aws_docdb_cluster_instance" "this" {
  identifier         = "${var.name}-docdb-1"
  cluster_identifier = aws_docdb_cluster.this.id
  instance_class     = "db.t3.medium"
}

locals {
  mongodb_uri = "mongodb://${var.username}:${var.password}@${aws_docdb_cluster.this.endpoint}:${aws_docdb_cluster.this.port}/?tls=true&retryWrites=false"
}

output "mongodb_uri" { 
  value = local.mongodb_uri 
  sensitive = true 
}
