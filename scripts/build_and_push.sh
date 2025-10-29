#!/usr/bin/env bash
set -euo pipefail

AWS_REGION=${AWS_REGION:-"ap-south-1"}
ECR_REPO_NAME=${ECR_REPO_NAME:-"ecs-node-mongo-sample"}
IMAGE_TAG=${IMAGE_TAG:-"v1"}
APP_DIR=${APP_DIR:-"./app"}

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REPO_URI="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPO_NAME}"

aws ecr get-login-password --region "$AWS_REGION" | \
  docker login --username AWS --password-stdin "${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

aws ecr describe-repositories --repository-names "$ECR_REPO_NAME" --region "$AWS_REGION" >/dev/null 2>&1 || \
  aws ecr create-repository --repository-name "$ECR_REPO_NAME" --region "$AWS_REGION"

docker build -t "${ECR_REPO_NAME}:${IMAGE_TAG}" "$APP_DIR"
docker tag "${ECR_REPO_NAME}:${IMAGE_TAG}" "${REPO_URI}:${IMAGE_TAG}"
docker push "${REPO_URI}:${IMAGE_TAG}"

echo "Pushed image: ${REPO_URI}:${IMAGE_TAG}"
