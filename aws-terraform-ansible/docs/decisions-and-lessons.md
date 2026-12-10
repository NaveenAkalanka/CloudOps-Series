# Decisions and lessons

## Decisions

### Stay on the AWS Free plan
The account is a new Free-plan "project" account with sign-up credits. Upgrading would remove the spending safety net. Everything in this series fits the Free plan, so the rule is to upgrade only if a project hits a blocked service.

### Sign in with `aws login`, not IAM users or SSO
- On this account type, IAM users can't get console access or MFA.
- IAM Identity Center needs an AWS Organization, and joining one upgrades the account to paid.

`aws login --remote` signs in as the account (role `AccountFullAccessRole`) for up to 12 hours. A `credential_process` profile (`devops`) makes that session look like normal credentials to Terraform, boto3 and Ansible. Project 2 replaces local credentials in CI with GitHub OIDC roles.

### Sydney (ap-southeast-2)
The account's home region is ap-southeast-2, and requests to other regions are denied. The original plan used us-east-1. Every file uses ap-southeast-2 instead.

### One repo for the whole series
`CloudOps-Series` holds all 7 projects, with folders named cloud-first and without numbers (`aws-terraform-ansible`, `aws-docker-cicd`, ...). Lowercase `cloudops-series` is used where AWS needs lowercase names (S3, tags).

### S3 native locking instead of DynamoDB
`use_lockfile = true` writes a `.tflock` object next to the state. That's one fewer service to create, pay for and explain.

### Public subnet, no NAT, no load balancer
A NAT gateway alone costs more than the rest of the project together. The server sits in a public subnet and is locked down by its security group: 80 from anywhere and 22 from one /32.

### Modules by layer, one file per resource
The first version had a single `compute` module and a `main.tf`. It worked, but you couldn't tell from the file list what existed. The final layout splits modules by layer (network / server role / server), keeps one resource per file, and has one file per instance in each environment. See [architecture.md](architecture.md).

### Build the image on the server
Project 1 copies `app/` to the server and builds there, which keeps the project self-contained. Project 2 builds the image in GitHub Actions, scans it with Trivy and pushes it to GHCR, and Ansible then only pulls it.

### Dynamic inventory
Ansible finds servers by tags (`Project`, `Environment`, `Role`) instead of a hand-written host list. IPs change every rebuild, and tags don't.

## Problems hit and how they were fixed

| Problem | Cause | Fix |
|---|---|---|
| `community.docker` missing after the Codespace was built | `postCreateCommand` couldn't find `ansible-galaxy` because `~/.local/bin` isn't on `PATH` during container creation | Call `~/.local/bin/ansible-galaxy` by full path, and pin collection versions in `requirements.yml` |
| ansible-core 2.22.1 wouldn't install | It needs Python 3.13, and the image had 3.12 | Switch the dev container image to `python:3.13` |
| IAM user couldn't sign in to the console | Free-plan project accounts block it | Use `aws login` plus a `credential_process` profile |
| `aws login` warned about the region | The account's home region is Sydney, and other regions are denied | Move everything to ap-southeast-2 |
| `git push` rejected (non-fast-forward) | A commit made on GitHub wasn't in the Codespace yet | `git pull --rebase origin main`, then push |
| Bootstrap output empty | `outputs.tf` hadn't been saved | Recreate it, then `terraform apply` (0 changes, outputs only) |
| Ansible printed `config file = None` | Ansible ignores `ansible.cfg` in a world-writable folder (the Codespace workspace) | `export ANSIBLE_CONFIG=...` in `~/.bashrc` |
| SSH timeouts / `UNREACHABLE` | The Codespace public IP changed, so the /32 SSH rule no longer matched | Re-export `TF_VAR_admin_cidr` and apply. Only the SSH rule changes |
| `tags` deprecation warning from the inventory | amazon.aws 12 renamed the host variable to `ec2_tags` | Use `ec2_tags.Role` in `keyed_groups`. The plugin itself still prints the warning, which is harmless |
| A plan backup (`prod.tfplan~`) was committed | `.gitignore` matched `*.tfplan` but not the `~` copy | Amend the commit, force-push with `--force-with-lease`, and add `*~` and `*.tfplan*` to `.gitignore` |

## Lessons

- **Read the plan summary before typing yes.** Each step had an expected count (7 bootstrap, 12 per env, 0 changes after a refactor). A different number means stop.
- **Use `-out` plan files.** `apply` then runs exactly what you reviewed.
- **Check `git status --short` before every commit.** It's what caught the plan file.
- **Prove idempotence.** Run the playbook twice. `changed=0` on the second run is the proof.
- **Destroy after every session.** Rebuilding takes about 5 minutes, and leaving a server on costs about $14/month.
- **Use `moved` blocks for refactors.** They rename resources in state without touching real infrastructure.
