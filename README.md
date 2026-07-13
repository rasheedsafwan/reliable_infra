# Resilient AWS Infrastructure  with Terraform

**Multi-AZ, Self-healing, CI-driven** 

The application was originally a single-server deployment with no fault tolerance: any EC2 or database failure meant downtime and loss of access to data. This project rebuilds it following the **Reliability Pillar of the AWS Well-Architected Framework** — auto-healing EC2 instances across two Availability Zones, a Multi-AZ database with automatic failover, shared storage, and DNS-level health checks — with every change reviewed and applied through CI, and state safely locked so no two applies can collide.

<img width="691" height="671" alt="reliable-infra drawio" src="https://github.com/user-attachments/assets/61a71117-2017-4848-ad3d-0f0fec7356fe" />

## Architecture overview

The infrastructure is spread across **two Availability Zones** so the app keeps running even if an entire data center goes down.

|                | **AZ-1 (us-east-1a)** | **AZ-2 (us-east-1b)** |
|----------------|------------------------|------------------------|
| Public subnet  | ALB node, NAT Gateway  | ALB node               |
| Private subnet | EC2 app instance, EFS mount target, RDS **primary** | EC2 app instance, EFS mount target, RDS **standby** |

**Traffic flow:** `User → Route 53 → ALB (both AZs) → EC2 (ASG) → EFS (shared) / RDS (Multi-AZ)`

**If either AZ fails:**
- The ALB stops routing to the unhealthy instance; the Auto Scaling Group launches a replacement automatically
- RDS promotes its standby to primary — no manual failover needed
- The surviving instance keeps serving 100% of traffic in the meantime
- Route 53 health checks can fail traffic over to a static maintenance page if the whole ALB path goes down

---

## Security model

Each layer only accepts traffic from the layer directly in front of it:

```
Internet → ALB (80 only)
ALB → EC2 (80 only, from ALB's security group)
EC2 → RDS (3306 only, from EC2's security group)
EC2 → EFS (2049 only, from EC2's security group)
```

- **EC2 and RDS live in private subnets** — no public IPs, unreachable directly from the internet
- **RDS is Multi-AZ** with automated backups and encrypted storage
- **EFS is encrypted at rest**, mounted only from within the VPC
- Secrets (DB password, `.tfvars` with real values, `.tfstate`) are excluded from version control via `.gitignore`; `db_password` is passed at runtime via `TF_VAR_db_password`, never committed
- **GitHub Actions authenticates via OIDC** — no long-lived AWS access keys stored anywhere; a scoped IAM role trusts only this exact repo

---

## Project structure

```
medicare-hub-infra/
├── bootstrap/                # one-time: S3 state bucket, DynamoDB lock table, GitHub OIDC + IAM role
├── envs/
│   └── prod/
│       ├── backend.tf         # remote state config (S3 + DynamoDB lock)
│       ├── main.tf            # wires all modules together
│       ├── variables.tf
│       ├── outputs.tf
│       └── terraform.tfvars
├── modules/
│   ├── network/                # VPC, public/private subnets across 2 AZs, IGW, NAT
│   ├── security/                # security groups (ALB, EC2, RDS, EFS)
│   ├── alb/                      # Application Load Balancer + target group + listener
│   ├── asg/                       # Launch template + Auto Scaling Group
│   ├── rds/                        # Multi-AZ MySQL database
│   ├── efs/                         # Shared file system + mount targets
│   └── dns/                          # Route 53 private hosted zone + health check + S3 failover page
├── .github/
│   └── workflows/
│       └── terraform.yml              # CI: fmt, validate, plan (PRs), apply (main)
└── .gitignore
```

## Tech stack

- **Terraform** ≥ 1.6 with the `hashicorp/aws` provider (~> 5.0)
- **AWS**: VPC, EC2, Auto Scaling, ALB, RDS (MySQL 8.0, Multi-AZ), EFS, Route 53, S3, DynamoDB, IAM (OIDC)
- **CI/CD**: GitHub Actions, authenticated via OIDC (no static credentials)

---

## Troubleshooting log

Real issues hit while building this, kept here for reference:

1. **`for_each` with unknown values (EFS mount targets)**
   - **Issue:** Using `for_each = toset(var.private_subnet_ids)` failed because subnet IDs aren't known until after the subnets are created — Terraform can't use apply-time values as `for_each` keys.
   - **Fix:** Switched to `count = length(var.private_subnet_ids)`, which only needs to know the list's length ahead of time.

2. **Object attribute name mismatch**
   - **Issue:** `each.value.cidr` failed because the subnet variable's object type actually defined the field as `cidr_block`, not `cidr`.
   - **Fix:** Matched every reference to the exact field names declared in the variable's type definition.

3. **GitHub Pipeline: Failing to Acquire State Lock**
   - **Issue:** The pipeline hangs or crashes instantly with an error reading: Error acquiring the state lock: ConditionalCheckFailedException. A previous pipeline execution was manually canceled, timed out, or crashed mid-run without completing its teardown routines. This leaves a dangling item inside the DynamoDB state locking table.
   - **Fix:** Open the failed GitHub Actions log and locate the unique Lock ID string, used force-unlock. 

4. **Pipeline IAM Block: AccessDenied on Role Creation**
   - **Issue:** The OpenID Connect (OIDC) AWS role assumed by the GitHub Actions runner does not have broad enough administrative permissions to instantiate cross-account IAM profiles or security roles required by modules like EC2.
   - **Fix:** Log into the AWS Console ➔ Navigate to IAM Roles ➔ Locate the reliable-infra-github-actions role, and attach the missing managed policy (e.g., IAMFullAccess or a tailored inline policy covering iam:*).

5. **Infrastructure Teardown: S3 Bucket**
   - **Issue:** The state bucket has S3 object versioning enabled. Terraform cannot delete an S3 bucket that contains historical state copies or lingering delete markers.
   - **Fix:** Force-empty all hidden object layers using the AWS CLI before executing the destroy plan.
---


## Infrastructure Verification
### 1. Pipeline Requiring Approval
<img width="1414" height="688" alt="Screenshot 2026-07-13 at 6 39 33 PM" src="https://github.com/user-attachments/assets/53d38d49-cdfa-4840-89b2-840fc0c3bed3" />


### 2. Successful Pipeline Run
<img width="1417" height="681" alt="Screenshot 2026-07-13 at 7 14 13 PM" src="https://github.com/user-attachments/assets/3b5d54a3-48a9-4209-8367-7de9695decb4" />


### 3. Multi AZ Load Balancing
<img width="775" height="155" alt="load_balancing" src="https://github.com/user-attachments/assets/7c2309d3-1c60-4246-bbad-d7e216eb5aa9" />


### 4. Healthy Auto-Scaling Group
<img width="1211" height="538" alt="Screenshot 2026-07-13 at 5 48 29 PM" src="https://github.com/user-attachments/assets/721a390f-56c7-4cc5-99fe-ccb7a248a633" />


### 5. Infrastructure Recovery After Disruption
<img width="1203" height="582" alt="Screenshot 2026-07-13 at 5 49 49 PM" src="https://github.com/user-attachments/assets/e39d2140-d858-4c39-af86-1dd7734d946a" />

<img width="1193" height="336" alt="Screenshot 2026-07-13 at 5 50 36 PM" src="https://github.com/user-attachments/assets/db279ed4-d116-4258-8a4e-75093362f209" />

<img width="1205" height="274" alt="Screenshot 2026-07-13 at 5 52 03 PM" src="https://github.com/user-attachments/assets/69924e67-7dd7-4095-aee3-6519aa527568" />

<img width="1210" height="578" alt="Screenshot 2026-07-13 at 5 52 46 PM" src="https://github.com/user-attachments/assets/4ee30636-76dd-40fe-abe6-b5eb5c0fe326" />

<img width="968" height="258" alt="Screenshot 2026-07-13 at 5 53 09 PM" src="https://github.com/user-attachments/assets/993ccb7d-505b-4928-8ad7-fce9f5fb1236" />


### 6. Multi Zone EFS
<img width="1194" height="704" alt="Screenshot 2026-07-13 at 5 56 56 PM" src="https://github.com/user-attachments/assets/736ed646-d5f3-403d-937b-0a9da2c23d7c" />


### 7. Lock State in Action
<img width="854" height="603" alt="Screenshot 2026-07-13 at 6 22 27 PM" src="https://github.com/user-attachments/assets/5f0cee84-b5e4-44cc-85c2-f12cc3aaa415" />


---

## Getting started

### Prerequisites

- [Terraform CLI](https://developer.hashicorp.com/terraform/install) installed
- An AWS account with programmatic access configured (`aws configure`)
- A GitHub repository with Actions enabled (for the CI pipeline)

### 1. Bootstrap the remote state backend (one-time, local)

```bash
cd bootstrap
terraform init
terraform apply
```
This creates the S3 state bucket, the DynamoDB lock table, the GitHub OIDC provider, and the IAM role GitHub Actions will assume. Note the `github_actions_role_arn` output.

### 2. Wire up the backend and set your variables

Update `envs/prod/backend.tf` with the bucket/table names from step 1, and create `envs/prod/terraform.tfvars`:

```hcl
region                 = "us-east-1"
```

Set the database password as an environment variable — never commit it:
```bash
export TF_VAR_db_password='YourStrongPassword'
```

### 3. Deploy

```bash
cd envs/prod
terraform init        # connects to the remote backend
terraform validate    # check for syntax errors
terraform plan         # preview what will be created — read this carefully!
terraform apply         # build the infrastructure (~10–15 minutes, RDS Multi-AZ is the slowest part)
```

### 4. Get your outputs

```bash
terraform output
```
Open `http://<alb_dns_name>` in a browser to confirm the app is live.

### 5. Set up CI

- Add the `github_actions_role_arn` output as a GitHub secret named `AWS_ROLE_ARN and also add DB_Password`
- Push this repo to GitHub — PRs into `main` trigger `terraform plan`; merges to `main` trigger `terraform apply`
- State locking via DynamoDB means CI and local runs can never corrupt each other's changes

### 6. Tear it down

```bash
terraform destroy   # deletes envs/prod resources; bootstrap/ can stay for reuse
```

---

## Terraform command reference

| Command | Description |
|---|---|
| `terraform init` | Download providers and connect to remote backend |
| `terraform validate` | Check for syntax errors |
| `terraform plan` | Preview changes — no cost, no risk |
| `terraform apply` | Build the infrastructure in AWS |
| `terraform output` | Show outputs after deploy |
| `terraform fmt` | Auto-format all `.tf` files |
| `terraform destroy` | Delete all infrastructure |

---



## License

MIT — use this as a learning reference or a starting point for your own infrastructure.
