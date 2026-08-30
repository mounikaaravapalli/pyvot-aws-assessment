# Fast deployment commands

Run these commands from this directory with the AWS profile configured.

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

The first apply creates services at desired count zero so empty ECR repositories
do not block provisioning. Build/tag/push the already validated local images:

```bash
export AWS_PROFILE=pyvot-assessment
export AWS_DEFAULT_REGION=us-east-1
FE_REPO=$(terraform output -raw frontend_repository_url)
BE_REPO=$(terraform output -raw backend_repository_url)
REGISTRY="${FE_REPO%%/*}"
aws ecr get-login-password | docker login --username AWS --password-stdin "$REGISTRY"
docker tag realworld-frontend:v1 "$FE_REPO:assessment"
docker tag realworld-backend:v1 "$BE_REPO:assessment"
docker push "$FE_REPO:assessment"
docker push "$BE_REPO:assessment"
aws ecs update-service --cluster pyvot-assessment --service frontend --desired-count 1 --force-new-deployment
aws ecs update-service --cluster pyvot-assessment --service backend --desired-count 1 --force-new-deployment
terraform output -raw url
```

Run Prisma migrations as a one-off ECS task before functional testing. Capture
the ALB URL, healthy target groups, ECS task counts, CloudWatch logs, scaling
activity and idle-watcher logs. After evidence is saved:

```bash
terraform destroy
```
