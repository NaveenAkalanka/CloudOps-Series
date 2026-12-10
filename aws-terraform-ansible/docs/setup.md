# Setup

First-time setup for Project 1. You only do most of this once. Later projects reuse the same Codespace, sign-in and state bucket.

## 1. Codespace (workstation)

All work runs in a GitHub Codespace, so nothing is installed on a personal PC. The dev container at `.devcontainer/devcontainer.json` (repo root) pins every tool:

| Tool | Pin |
|---|---|
| Base image | `mcr.microsoft.com/devcontainers/python:3.13` |
| Terraform | 1.17.3 (dev container feature) |
| AWS CLI | v2 (dev container feature) |
| ansible-core | 2.22.1 (`requirements-dev.txt`, needs Python 3.13) |
| boto3 / botocore | `>=1.35,<2.0` |
| amazon.aws | 12.1.0 (`aws-terraform-ansible/ansible/requirements.yml`) |
| community.docker | 5.4.1 |

`postCreateCommand` installs the Python packages and the Ansible collections. It calls `~/.local/bin/ansible-galaxy` by full path because `~/.local/bin` isn't on `PATH` yet while the container is being created.

Check the tools:

```bash
terraform version
aws --version
ansible --version
ansible-galaxy collection list | grep -E 'amazon.aws|community.docker'
```

## 2. AWS sign-in

The account is a Free-plan "project" account. Two limits shape the sign-in:

- IAM users can't get console access or MFA on this account type.
- IAM Identity Center would create an AWS Organization, which upgrades the account to a paid plan.

So the CLI signs in with `aws login`, and a second profile turns that session into normal credentials for Terraform, Ansible and boto3.

`~/.aws/config`:

```ini
[profile signin]
region = ap-southeast-2

[profile devops]
credential_process = aws configure export-credentials --profile signin --format process
region = ap-southeast-2
```

`~/.bashrc`:

```bash
export AWS_PROFILE=devops
export ANSIBLE_CONFIG=/workspaces/CloudOps-Series/aws-terraform-ansible/ansible/ansible.cfg
```

Sign in (lasts up to 12 hours) and check:

```bash
aws login --remote --profile signin
aws sts get-caller-identity
```

The ARN shows `assumed-role/AccountFullAccessRole/...`. Rebuilding the Codespace wipes `~/.aws/config`, so add the profiles again after a rebuild.

> **Region:** the account's home region is **ap-southeast-2 (Sydney)**. Requests to other regions are denied, so every file in this project uses ap-southeast-2.

> **Why `ANSIBLE_CONFIG`:** the Codespace workspace folder is world-writable, so Ansible ignores an `ansible.cfg` found there for safety. Pointing to it with the variable makes Ansible load it.

## 3. SSH key

```bash
ssh-keygen -t ed25519 -f ~/.ssh/cloudops-series -N "" -C "cloudops-series"
```

The private key never leaves the Codespace. Terraform uploads only the `.pub` file as an EC2 key pair.

## 4. State bucket (bootstrap, once)

`bootstrap/` creates the S3 bucket that stores every later Terraform state. Its own state stays local because the bucket can't store the state that creates it.

```bash
cd aws-terraform-ansible/bootstrap
terraform init
terraform apply
terraform output state_bucket
```

It creates 7 resources: the bucket `cloudops-series-tfstate-<account-id>` plus ownership controls, a public access block, versioning, AES256 encryption, a lifecycle rule (old versions expire after 90 days) and a TLS-only bucket policy. `prevent_destroy` guards the bucket.

Back up the bootstrap state into the bucket it created:

```bash
aws s3 cp terraform.tfstate "s3://$(terraform output -raw state_bucket)/bootstrap/terraform.tfstate"
```

## 5. Backend config

The bucket name contains the account ID, so it stays out of Git:

```bash
cd ../envs
cp backend.hcl.example backend.hcl
# edit backend.hcl: bucket = "cloudops-series-tfstate-<account-id>"
git status --short   # backend.hcl must NOT appear
```

Each environment's `backend.tf` holds the non-secret parts:

| Env | State key |
|---|---|
| dev | `aws-terraform-ansible/dev/terraform.tfstate` |
| prod | `aws-terraform-ansible/prod/terraform.tfstate` |

Both use `region = "ap-southeast-2"`, `encrypt = true` and `use_lockfile = true`.

## 6. Admin IP

SSH is only open to one /32. A Codespace's public IP changes when it restarts and sometimes in between, so set the IP before each plan:

```bash
export TF_VAR_admin_cidr="$(curl -s https://checkip.amazonaws.com)/32"
terraform apply   # only the SSH rule changes
```

If Ansible gets `UNREACHABLE` or SSH times out, this is almost always the reason.

## 7. Teardown check

After `terraform destroy` in each environment, confirm nothing is left:

```bash
aws ec2 describe-instances --region ap-southeast-2 \
  --filters Name=tag:Project,Values=cloudops-series \
            Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].InstanceId'

aws ec2 describe-vpcs --region ap-southeast-2 \
  --filters Name=tag:Project,Values=cloudops-series --query 'Vpcs[].VpcId'

aws ec2 describe-addresses --region ap-southeast-2 --query 'Addresses[].PublicIp'
```

All three should print `[]`. The state bucket stays on purpose. It costs nothing at this size, and the later projects use it.

Stop the Codespace when you're done to save Codespaces hours.
