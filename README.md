# Pyvot AWS Distributed Deployment

This deploys the exact assessment repository
`https://github.com/gothinkster/realworld-fork` as three tiers:

- React/Vite frontend from `apps/demo`
- Node/Express API from `apps/api`
- Prisma with PostgreSQL on private Amazon RDS

The ALB is the only public entry point. It routes `/api/*` to the backend and
all other paths to the frontend. ECS Fargate tasks and RDS use private subnets.

## Run

Prerequisites: AWS CLI, Terraform >= 1.7, Docker, Git and jq.

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
terraform -chdir=terraform init
terraform -chdir=terraform plan -out=tfplan
terraform -chdir=terraform apply tfplan
aws ecs update-service --cluster pyvot-assessment --service frontend --desired-count 1 --force-new-deployment
aws ecs update-service --cluster pyvot-assessment --service backend --desired-count 1 --force-new-deployment
terraform -chdir=terraform output -raw url
```

Run a load test and capture CloudWatch ECS task-count/CPU graphs. To remove every
billable resource:

```bash
terraform -chdir=terraform destroy
```

## Decisions

- Fargate minimizes operations in a two-day exercise. EC2/Spot is cheaper for
  predictable steady load.
- Two AZs are used for ALB and tasks. RDS is Single-AZ to control assessment
  cost; production should use Multi-AZ.
- Tasks pull images and send logs through VPC endpoints. Optional NAT is exposed
  as a variable because endpoint hourly charges can exceed one NAT gateway here.
- Secrets Manager injects DB credentials at runtime. Terraform state therefore
  remains sensitive and should use encrypted S3 state with locking in production.
- Target tracking scales 0-4 tasks at 60% CPU. A one-minute Lambda watcher uses
  ALB RequestCount to set both services to zero after the idle window and to one
  when traffic returns.

Scale-from-zero has an honest limitation: the first request can receive 503 and
must retry while ECS starts a healthy target (typically 30-120 seconds). A
production system should keep a floor of one, warm on a schedule, or use an
edge holding page/queue.

## CI design

PR: tests, Terraform format/validate, Checkov, Trivy and secret scan. Merge:
build once, push a Git-SHA image, register a task revision, deploy staging,
smoke-test, approve, then promote the same digest to production using OIDC.

## Evidence checklist

1. Working UI and API response.
2. ECS scale-out and scale-in task counts under load.
3. Lambda log showing desired count zero and later one.
4. CloudWatch alarm and log stream.
5. Terraform destroy output and empty resource checks.

AI assisted with the Terraform skeleton and design review. The author validated
the network, IAM, scaling and cost assumptions and remains responsible for every
line submitted.

## Validation completed

- Local Prisma migrations against PostgreSQL
- Local API and React application
- Production frontend and backend builds
- Separate frontend and backend Docker images
- Images pushed to private ECR
- Terraform deployment of 56 AWS resources
- One-off ECS migration task completed with exit code 0
- Frontend and backend ECS services reached 1/1 running
- ALB served the application and routed `/api/*`
- User registration and article persistence through private RDS

The submitted evidence records the observed results. A short load burst was
executed; no scale-out was observed within the test window, so this is not
claimed as successful scale-out evidence.
