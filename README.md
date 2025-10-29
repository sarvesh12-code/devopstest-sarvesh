ECS (EC2) + Node.js + MongoDB (DocumentDB) Deployment Using Terraform
-------------------------------------------------------------------------

Before you start:
--------------------
Terraform should be installed (version 1.5 or above)

AWS CLI should be configured with your AWS access keys

Docker should be installed to build container image

Step 1. Build the Docker Image and Push to ECR
----------------------------------------------------------------------
Go to your project folder where build_and_push.sh is located and run:

chmod +x scripts/build_and_push.sh
AWS_REGION=<region> ECR_REPO_NAME=<ecr repo name > IMAGE_TAG=<tag> ./scripts/build_and_push.sh

This will:

Build the Node.js app Docker image

Login to AWS ECR

Push the image to your ECR repository

Step 2. Create Terraform Backend (Do this only the first time)
---------------------------------------------------------------

cd terraform/backend-bootstrap
terraform init
terraform apply -auto-approve -var region=<region> -var bucket_name=<s3 bucket>-tfstate -var dynamodb_table=<table name>-tflock

This creates:

S3 bucket to store Terraform state

DynamoDB table for state locking

Step 3. Deploy the AWS Infrastructure
----------------------------------------
cd ../envs/dev
Update the variables.tf file if needed. For example, if you want to create resources in a specific region, change the region value. You can also adjust other values as required.
Whenyou run terraform plan -out tf.plan, it will ask you to enter the value. So make sure to provide the required value during the plan command or export TF_VAR_docdb_password='pass@123'  
terraform init
terraform plan -out tf.plan
terraform apply tf.plan

This will create:

ECS Cluster

ECS Service and Task Definition

EC2 Auto Scaling Group for ECS

Application Load Balancer

DocumentDB Cluster (MongoDB compatible)

Step 4. Get URL to Access the Application
-------------------------------------------
terraform output alb_dns_name

Copy the DNS value and open it in a browser:
http://ALB_DNS_NAME/

Example endpoint:
http://ALB_DNS_NAME/books

Outputs:
alb_dns_name = URL of the Load Balancer
ecs_cluster_name = Name of the ECS Cluster
ecs_service_name = Name of the ECS Service
