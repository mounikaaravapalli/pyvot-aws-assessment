# Cost model

Illustrative us-east-1 estimate, 730 hours/month, excluding tax/free credits.
Refresh in AWS Pricing Calculator before submission. Frontend is 0.25 vCPU/0.5
GB; backend is 0.5 vCPU/1 GB; load is two tasks each.

| Service             | Assumption                                    |       Idle |   Sustained |
| ------------------- | --------------------------------------------- | ---------: | ----------: |
| Fargate frontend    | 2 x (0.25 x $0.04048 + 0.5 x $0.004445) x 730 |      $0.00 |      $18.01 |
| Fargate backend     | 2 x (0.5 x $0.04048 + 1 x $0.004445) x 730    |      $0.00 |      $36.01 |
| ALB hours           | $0.0225 x 730                                 |     $16.43 |      $16.43 |
| ALB capacity        | 0 vs 1 LCU x $0.008 x 730                     |      $0.00 |       $5.84 |
| RDS                 | db.t4g.micro, about $0.016 x 730              |     $11.68 |      $11.68 |
| RDS storage         | 20 GB gp3, about $0.115/GB                    |      $2.30 |       $2.30 |
| ECR                 | 10 GB x $0.10                                 |      $1.00 |       $1.00 |
| CloudWatch          | 1 vs 10 GB plus alarms                        |      $0.60 |       $5.50 |
| Secrets Manager     | one secret                                    |      $0.40 |       $0.40 |
| Interface endpoints | 4 x 2 AZ x $0.01 x 730                        |     $58.40 |      $58.40 |
| Transfer            | light vs 20 GB internet egress                |      $0.10 |       $1.80 |
| Lambda watcher      | expected within free tier                     |      $0.00 |       $0.00 |
| **Total**           | rounded estimate                              | **$90.91** | **$157.37** |

Keeping one task of each tier running all month costs about $27.01. If the
system is idle 12 hours/day, scaling compute to zero saves about $13.50/month.
ALB, RDS, secrets and endpoint charges remain.

Eight endpoint/AZ attachments are deliberately visible: they cost more than the
compute at idle. One NAT gateway is about $32.85/month plus processing and may
be cheaper for this demo, though it creates an AZ dependency and broader egress.
Further options are Fargate Spot for interruptible capacity, Savings Plans only
after measuring a baseline, stopping RDS between demonstrations, and a cheaper
region. Multi-AZ RDS costs more but is the correct production durability choice.
