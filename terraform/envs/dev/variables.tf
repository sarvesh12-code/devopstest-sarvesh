variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "project" {
  type    = string
  default = "ecs-node-mongo"
}
variable "environment" {
  type    = string
  default = "dev"
}

variable "cidr" {
  type    = string
  default = "10.10.0.0/16"
}
variable "azs" {
  type    = list(string)
  default = ["ap-south-1a", "ap-south-1b"]
}

variable "docdb_username" {
  type    = string
  default = "appuser"
}
variable "docdb_password" {
  type      = string
  sensitive = true
}

variable "ecr_repo_name" {
  type    = string
  default = "ecs-node-mongo-sample"
}
variable "image_tag" {
  type    = string
  default = "v1"
}

variable "app_port" {
  type    = number
  default = 3000
}
