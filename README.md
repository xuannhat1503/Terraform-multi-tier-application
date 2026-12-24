# Multi-tier application on AWS with Terraform

A three-tier AWS infrastructure built with Terraform modules: a load balancer in public subnets, an Auto Scaling group of EC2 instances in private subnets, and an RDS PostgreSQL database in isolated database subnets.

![Architecture](docs/architecture.png)

> The CIDR ranges in the diagram are illustrative. The code uses the `10.1.0.0/16` range listed below.

## Architecture

| Tier | AWS resources | Subnets | Accepts traffic from |
|---|---|---|---|
| Load balancer | Application Load Balancer, target group, HTTP listener (port 80) | Public (`10.1.4.0/24`, `10.1.5.0/24`, `10.1.6.0/24`) | Internet |
| Application | Auto Scaling group, launch template, EC2 (Amazon Linux 2023) running nginx | Private (`10.1.1.0/24`, `10.1.2.0/24`, `10.1.3.0/24`) | Load balancer security group only |
| Database | RDS PostgreSQL (`db.t3.micro`), DB subnet group | Database (`10.1.7.0/24`, `10.1.8.0/24`, `10.1.9.0/24`) | Application security group only (port 5432) |

Networking details:

- Region `ap-southeast-1`, spread across three availability zones.
- VPC `10.1.0.0/16` with an internet gateway for the public subnets.
- A single NAT gateway (in the first public subnet) gives the private subnets outbound access.
- The database subnets have no route to the internet.
- Three security groups chain the tiers together (`lb` -> `web` -> `db`), so each tier only accepts traffic from the tier in front of it.
- The RDS master password is generated and stored by AWS in Secrets Manager (`manage_master_user_password`), so it never appears in the code or state as plain text input.

## Project structure

```
.
├── main.tf                  # Provider, shared values and module wiring
├── outputs.tf               # Root outputs
├── modules/
│   ├── networking/          # VPC, subnets, NAT, route tables, security groups
│   ├── autoscaling/         # ALB, target group, launch template, Auto Scaling group
│   └── database/            # DB subnet group and RDS PostgreSQL instance
└── docs/
    └── architecture.png
```

### Modules

| Module | Main inputs | Outputs |
|---|---|---|
| `networking` | `project`, `vpc_cidr`, `azs`, `public_subnets`, `private_subnets`, `database_subnets` | `vpc_id`, `vpc_cidr_block`, `public_subnet_ids`, `private_subnet_ids`, `database_subnet_ids`, `lb_sg_id`, `web_sg_id`, `db_sg_id` |
| `autoscaling` | `project`, `vpc_id`, `public_subnet_ids`, `private_subnet_ids`, `lb_sg_id`, `web_sg_id`; optional `instance_type` (`t3.micro`), `min_size` (1), `max_size` (3), `desired_capacity` (2) | `alb_dns_name` |
| `database` | `project`, `database_subnet_ids`, `db_sg_id`, `db_name`, `username`; optional `engine` (`postgres`), `instance_class` (`db.t3.micro`) | `db_endpoint` |

## Requirements

- [Terraform](https://developer.hashicorp.com/terraform/install) 1.5 or later
- AWS credentials with permission to create the resources above (VPC, EC2, ELB, Auto Scaling, RDS)
- AWS provider `~> 6.0` (installed by `terraform init`)

## Usage

```bash
terraform init
terraform plan
terraform apply
```

After the apply finishes (RDS takes several minutes), open the `alb_dns_name` output in a browser. The page shows `Hello from <instance hostname>`, and the hostname changes between page loads as the load balancer rotates across instances.

```bash
terraform output alb_dns_name
terraform output db_endpoint
```

To remove everything:

```bash
terraform destroy
```

## Notes

- The application instances only run nginx as a placeholder. They are allowed to reach the database, but no application code connects to it yet.
- The RDS instance is created with `skip_final_snapshot = true` so `terraform destroy` works in a lab. Do not use that setting for data you need to keep.
- Running this creates billable resources (NAT gateway, ALB, EC2 instances, RDS). Run `terraform destroy` when you are done.
- Terraform state (`terraform.tfstate`) and the `.terraform/` directory are ignored by git and are not part of the repository.
