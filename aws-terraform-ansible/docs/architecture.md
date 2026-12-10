# Architecture

## The four layers

AWS splits what a Proxmox host gives you in one place (a bridge, a firewall, a VM) into many small resources. This project groups them into four layers, from "built once" to "built per server":

| Layer | Proxmox equivalent | AWS resources | Lives in |
|---|---|---|---|
| **Account** | The cluster itself | S3 state bucket (and later: budgets, IAM, OIDC) | `bootstrap/` |
| **Env network** | A bridge/VLAN per environment | VPC, internet gateway, public subnet, route table, route table association, default security group | `modules/network` |
| **Server role** | A firewall group + SSH key shared by similar VMs | Key pair, security group, one rule per file (HTTP in, SSH in, all out) | `modules/server-role` |
| **Server** | One VM | EC2 instance (AMI looked up from SSM) | `modules/server` |

Resource count per environment:

```
6 (network) + 5 x number of roles + 1 x number of servers
6 + 5x1 + 1x1 = 12   # this project
```

Adding a second web server only adds 1 resource. A second role, for example `db`, adds 5.

## One file per resource

Each module keeps one resource per file, named after the resource:

```
modules/network/
  vpc.tf  internet_gateway.tf  subnet_public.tf
  route_table_public.tf  route_table_association_public.tf
  default_security_group.tf
  data.tf  locals.tf  variables.tf  outputs.tf  versions.tf

modules/server-role/
  key_pair.tf  security_group.tf
  sg_rule_ingress_http.tf  sg_rule_ingress_ssh.tf  sg_rule_egress_all.tf
  locals.tf  variables.tf  outputs.tf  versions.tf

modules/server/
  instance.tf  data.tf  locals.tf  variables.tf  outputs.tf  versions.tf
```

Environment folders have **no `main.tf`**. Each module call gets its own file, named after what it builds:

```
envs/dev/
  network_main.tf    # module "network"      -> the env network
  role_web.tf        # module "role_web"     -> web role (SG + key)
  server_web_1.tf    # module "server_web_1" -> first web server
  locals.tf  variables.tf  terraform.tfvars  outputs.tf  versions.tf  backend.tf
  moves.tf           # dev only: refactor history (see below)
```

To add a server, copy `server_web_1.tf` to `server_web_2.tf`, change the name, and point it at the existing network and role outputs. Large teams use the same idea at a bigger scale: small files and many small root configs, never one huge `main.tf`.

## Environments

| | dev | prod |
|---|---|---|
| VPC | 10.10.0.0/16 | 10.20.0.0/16 |
| Public subnet | 10.10.1.0/24 | 10.20.1.0/24 |
| Instance | t3.micro | t3.micro |
| State key | `aws-terraform-ansible/dev/terraform.tfstate` | `aws-terraform-ansible/prod/terraform.tfstate` |
| Names | `cloudops-series-dev-*` | `cloudops-series-prod-*` |
| Ansible inventory | `inventories/dev/aws_ec2.yml` | `inventories/prod/aws_ec2.yml` |

The two folders hold identical `.tf` files. Only `terraform.tfvars` differs. Separate state files mean a mistake in dev can never touch prod.

## Tags

The provider's `default_tags` puts these on every resource:

| Tag | Example |
|---|---|
| Project | `cloudops-series` |
| Environment | `dev` / `prod` |
| ManagedBy | `terraform` |
| Owner | `naveen` |
| Repo | `CloudOps-Series/aws-terraform-ansible` |
| CostCenter | `learning` |

Each module adds its own through `local.module_tags`:

| Tag | Example |
|---|---|
| Module | `network`, `server-role`, `server` |
| Component | what the resource is inside its module (VPC, subnet, instance, ...) |
| Role | `web` (servers only) |
| Name | `cloudops-series-dev-web-1` |

The root disk gets tags too, so even volumes show who owns them. To list everything the project built, search **Tag Editor** for `Project = cloudops-series`.

## Security

| Control | Where |
|---|---|
| SSH only from one /32. A variable validation rejects `0.0.0.0/0` | `server-role/variables.tf`, `sg_rule_ingress_ssh.tf` |
| HTTP 80 open, everything else closed | `sg_rule_ingress_http.tf` |
| Default security group stripped of all rules | `network/default_security_group.tf` |
| IMDSv2 required (blocks SSRF token theft). Tested: IMDSv1 returns 401 | `server/instance.tf` |
| Encrypted gp3 root disk | `server/instance.tf` |
| `cpu_credits = "standard"`, so no surprise burst charges | `server/instance.tf` |
| Instance type validated (`t3.micro` or `t3.small` only) | `server/variables.tf` |
| State bucket: versioning, encryption, public access block, TLS-only policy, `prevent_destroy` | `bootstrap/` |
| Container runs as non-root (uid 10001), with memory limit 256m and a health check | `app/Dockerfile`, `roles/app` |
| Docker log rotation, so logs can't fill the disk | `roles/docker` (`daemon.json`) |
| No secrets in Git: state, `backend.hcl`, keys, `.env`, plan files ignored | `.gitignore` |

## Ansible flow

```
site.yml  (hosts: role_web, become: true)
├── docker role
│   ├── prerequisites   apt packages Docker and Ansible need
│   ├── repository      keyrings dir, Docker GPG key, deb822 apt source
│   ├── install         Docker Engine packages
│   ├── configure       /etc/docker/daemon.json (log rotation) -> handler: restart docker
│   └── service         docker started + enabled
└── app role
    ├── source          copy app/ to /opt/pulse
    ├── image           build pulse image (rebuild only if source changed)
    ├── container       run pulse: host 80 -> 8000, APP_ENV, APP_VERSION, restart unless-stopped
    └── healthcheck     GET /healthz, up to 10 retries
```

**Inventory:** `amazon.aws.aws_ec2` asks AWS for running instances tagged `Project=cloudops-series` and `Environment=<env>`, then groups them by their `Role` tag (`role_web`). No IP addresses are written down anywhere. A new server tagged `Role=web` is picked up on the next run.

**Idempotence:** every task describes a desired state, not an action. The first run on a fresh server makes 8 changes. The second run makes 0, and the container keeps running (its uptime proves it wasn't restarted).

## Refactor with `moved` blocks

Dev was first built with a single `compute` module. Splitting it into `server-role` and `server` would normally make Terraform destroy and recreate the server. `envs/dev/moves.tf` holds 6 `moved` blocks that map the old addresses to the new ones, so the plan showed `0 to add, 11 to change, 0 to destroy` (the 11 changes were the new tags). Prod never had the old module, so it has no `moves.tf`.
