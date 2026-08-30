# Architecture

```mermaid
flowchart TB
  U[Internet] --> A[Public ALB]
  subgraph V[VPC across two AZs]
    A -->|all other paths| F[ECS frontend 0-4]
    A -->|/api/*| B[ECS backend 0-4]
    B --> D[(Private RDS PostgreSQL)]
    W[Idle watcher Lambda] -->|desired count| F
    W -->|desired count| B
  end
  E[ECR endpoints] --> F
  E --> B
  S[Secrets Manager] --> B
  C[CloudWatch] --> W
```

Only the ALB accepts internet traffic. Frontend and backend security groups
accept their container ports only from the ALB. RDS accepts port 5432 only from
the backend. The execution role can pull only these ECR repositories, write the
named log group, and read the named secret. Application task roles have no AWS
permissions by default.

ALB and ECS span two AZs. RDS is encrypted with seven-day backups. For a real
production deployment add HTTPS/ACM, WAF, RDS Multi-AZ, deletion protection,
blue/green deployment, RDS Proxy, synthetic checks and paging integrations.
