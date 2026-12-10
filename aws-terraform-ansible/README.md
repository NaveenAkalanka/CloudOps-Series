# Project 1: Terraform + Ansible on AWS EC2

Part of the **CloudOps-Series**: 7 small, production-style DevOps projects built around one sample app (`pulse`).

Terraform builds an isolated network and a hardened EC2 server in AWS. Ansible installs Docker on it and deploys the app. The same code builds two separate environments, **dev** and **prod**, each with its own network and its own remote state.

## Architecture

```mermaid
flowchart LR
    user([Browser]) -- "HTTP :80" --> igw

    subgraph cs["GitHub Codespace"]
        tf["Terraform 1.17.3"]
        ans["Ansible core 2.22.1"]
    end

    subgraph aws["AWS account, ap-southeast-2 (Sydney)"]
        s3[("S3 state bucket<br/>versioned, encrypted<br/>native lock file")]
        subgraph vpc["VPC per env (dev 10.10.0.0/16, prod 10.20.0.0/16)"]
            igw["Internet gateway"]
            subgraph subnet["Public subnet"]
                ec2["EC2 t3.micro, Ubuntu 24.04<br/>Docker: pulse container<br/>host :80 to container :8000"]
            end
        end
    end

    tf -- "plan / apply" --> vpc
    tf -- "state + lock" --> s3
    ans -- "SSH :22, admin IP only" --> ec2
    igw --> ec2
```

## Tech stack

| Area | Tool | Version |
|---|---|---|
| Infrastructure as code | Terraform, AWS provider | 1.17.3, 6.75.0 |
| Configuration management | ansible-core, amazon.aws, community.docker | 2.22.1, 12.1.0, 5.4.1 |
| Runtime | Docker Engine (official apt repo) | latest stable |
| App | Python 3.13, Flask, gunicorn | 3.1.3, 27.0.1 |
| Workstation | GitHub Codespaces (dev container) | Python 3.13 image |
| Cloud | AWS EC2, VPC, S3 | ap-southeast-2 |

## What it shows

- **Reusable modules** split by layer: `network`, `server-role`, `server`
- **One file per resource** in modules, and one file per instance in each environment, so the folder listing is the inventory
- **Remote state** in S3 with native locking (`use_lockfile`), with a separate state file per environment
- **dev and prod** from the same code. Only `terraform.tfvars` differs
- **Tags on everything**: Project, Environment, ManagedBy, Owner, Repo, CostCenter, Module, Component
- **Security defaults**: SSH only from one /32, IMDSv2 required, encrypted disks, default security group emptied, non-root container
- **Idempotent Ansible**: dynamic AWS inventory by tags. A second run reports `changed=0`
- **No secrets in Git**: state, backend config, keys and plan files are ignored
- **Refactor without downtime**: `moved` blocks renamed 6 resources with zero replacements

## Folder layout

```
aws-terraform-ansible/
├── bootstrap/                 # one-time: S3 bucket for remote state
├── modules/
│   ├── network/               # VPC, IGW, subnet, route table, association, default SG
│   ├── server-role/           # key pair, security group, one file per SG rule
│   └── server/                # EC2 instance + AMI lookup
├── envs/
│   ├── backend.hcl.example    # copy to backend.hcl (git-ignored)
│   ├── dev/                   # network_main.tf, role_web.tf, server_web_1.tf, ...
│   └── prod/                  # same files, different terraform.tfvars
├── ansible/
│   ├── ansible.cfg
│   ├── site.yml
│   ├── inventories/{dev,prod}/aws_ec2.yml
│   └── roles/{docker,app}/
└── docs/                      # setup, architecture, decisions
```

The app lives at the repo root in `app/` because all 7 projects share it.

## Quick start

Full first-time setup (Codespace, AWS login, state bucket) is in [docs/setup.md](docs/setup.md). After setup:

```bash
# 1. Sign in (session lasts up to 12h)
aws login --remote --profile signin

# 2. Build dev
cd aws-terraform-ansible/envs/dev
export TF_VAR_admin_cidr="$(curl -s https://checkip.amazonaws.com)/32"
terraform init -backend-config=../backend.hcl
terraform plan -out=dev.tfplan
terraform apply dev.tfplan

# 3. Deploy (wait about a minute for the server to boot)
cd ../../ansible
ansible-playbook site.yml                                  # dev is the default inventory
ansible-playbook -i inventories/prod/aws_ec2.yml site.yml  # prod

# 4. Test
curl "$(terraform -chdir=../envs/dev output -raw app_url)/healthz"

# 5. Tear down
cd ../envs/dev && terraform destroy
```

## Results

```text
# Terraform, per environment
Apply complete! Resources: 12 added, 0 changed, 0 destroyed.

# Ansible, first run
3.27.59.160 : ok=13  changed=8  unreachable=0  failed=0

# Ansible, second run (idempotent)
3.27.59.160 : ok=12  changed=0  unreachable=0  failed=0

# App
$ curl http://<dev-host>/
{"app":"pulse","environment":"dev","host":"25391d81779e","version":"0.1.0"}
$ curl http://<prod-host>/
{"app":"pulse","environment":"prod","host":"46b6d95551c6","version":"0.1.0"}
```

## Cost

One server, on-demand prices in ap-southeast-2 (December 2026).

| Item | Rate | If left on 24/7 (730 h) |
|---|---|---|
| EC2 t3.micro | $0.0132 / hour | $9.64 / month |
| Public IPv4 address | $0.005 / hour | $3.65 / month |
| 8 GB gp3 root disk | about $0.096 / GB-month | about $0.77 / month |
| S3 state bucket (a few KB) | about $0.025 / GB-month | $0.00 |
| **Total** | **about $0.019 / hour** | **about $14 / month** |

**Actual cost of this project: well under $1.** Each environment ran for a few hours and was then destroyed. The account is on the AWS Free plan, so usage comes out of the sign-up credits and nothing is billed.

What keeps it cheap:
- No NAT gateway (over $40/month on its own) or load balancer. The server sits in a public subnet behind a tight security group.
- t3.micro with `cpu_credits = "standard"`, so it can never run up burst charges.
- No Elastic IP and no DynamoDB lock table.
- Destroy after every session. Rebuilding takes about 5 minutes.

## Key decisions

| Decision | Why |
|---|---|
| Sydney (ap-southeast-2) | The account's home region. Other regions are blocked on this account type. |
| `aws login` instead of IAM users or SSO | Free-plan project accounts block IAM user console access, and SSO would create an Organization and force a paid upgrade. |
| S3 native locking, no DynamoDB | Generally available since Terraform 1.11. One fewer resource to pay for and manage. |
| Public subnet, no NAT | NAT costs more than the whole project. SSH is limited to one /32 instead. |
| Image built on the server | Keeps Project 1 self-contained. Project 2 moves the build to CI and pulls from GHCR. |
| One file per resource | The file list shows exactly what exists, and adding a server is one new small file. |

More detail in [docs/decisions-and-lessons.md](docs/decisions-and-lessons.md).

## Docs

- [docs/setup.md](docs/setup.md): Codespace, AWS sign-in, SSH key, state bucket, backend
- [docs/architecture.md](docs/architecture.md): layers, file layout, tags, security, Ansible flow
- [docs/decisions-and-lessons.md](docs/decisions-and-lessons.md): every decision and every problem hit along the way

## Next

**Project 2 (`aws-docker-cicd`)**: build the image in GitHub Actions, scan it with Trivy, push it to GHCR, and run Terraform plan/apply from pull requests with OIDC instead of local credentials.
