# my-bookmark — Infrastructure (`lab-infra`)

Hạ tầng AWS cho **`my-bookmark`** được quản lý bằng **Terraform** (region chính `ap-northeast-1`, `us-east-1` cho chứng chỉ ACM của CloudFront).

## Cấu trúc thư mục

```text
lab-infra/
├── modules/
│   ├── networking/   # VPC, 2 Public & 2 Private Subnets, IGW, NAT Gateway (prod), Security Groups
│   ├── bastion/      # EC2 Bastion (AL2023, t3.micro, mariadb105) + IAM Role SSM
│   ├── dns/          # ACM Certificates (ap-northeast-1 & us-east-1) + DNS Validation
│   ├── frontend/     # S3 Private Bucket, CloudFront Distribution + OAC
│   ├── ecr/          # ECR Repository + Lifecycle Policy
│   ├── rds/          # RDS MySQL 8.0 + Secrets Manager (my-bookmark/{env}/db-credentials)
│   ├── ecs/          # ALB, Target Group, ECS Cluster, Task Definition, Service
│   ├── cognito/      # Cognito User Pool + Public App Client
│   ├── monitoring/   # CloudWatch Log Group (/ecs/my-bookmark-{env}-server)
│   └── cicd-oidc/    # GitHub Actions OIDC Provider + IAM Deploy Role
└── environments/
    ├── dev/          # CIDR 10.0.0.0/16, FARGATE_SPOT, state dev/terraform.tfstate
    └── prod/         # CIDR 10.1.0.0/16, FARGATE, state prod/terraform.tfstate
```

## Khởi tạo & Triển khai

1. Tạo sẵn S3 Bucket lưu Terraform remote state (bật Versioning & Encryption): `my-bookmark-tfstate-<account_id>`.
2. Khởi tạo môi trường (ví dụ `dev`):
   ```bash
   cd environments/dev
   terraform init -backend-config="bucket=my-bookmark-tfstate-<account_id>"
   terraform plan
   terraform apply
   ```
3. Lấy các giá trị từ `terraform output` để cấu hình GitHub Environments (`dev` / `prod`) cho `lab-client` và `lab-server`.
