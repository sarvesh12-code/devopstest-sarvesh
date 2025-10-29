terraform {
  backend "s3" {
    bucket         = "devopstest-ecs-sarveshd-tfstate"
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    encrypt        = true
  }
}
