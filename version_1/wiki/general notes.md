# aws-terraform
an attempt to deploy a simple app on aws using as much cli as possible - this is not a production project only just for fun

## initial setup

### basic utilities

installation check:
```
sudo apt update
sudo apt install -y \
  curl \
  unzip \
  git \
  jq \
  dnsutils \
  openssh-client \
  ca-certificates \
  gnupg
```

tools check:
```
# terraform -version
aws --version
docker --version
docker compose version
git --version
ssh -V
dig -v
```

### Open Tofu Installation

> https://opentofu.org/
> https://opentofu.org/docs/intro/install/deb/

prerequisite:
```
sudo apt-get update
sudo apt-get install -y apt-transport-https ca-certificates curl gnupg
```
set up the OpenTofu repository:
```
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://get.opentofu.org/opentofu.gpg | sudo tee /etc/apt/keyrings/opentofu.gpg >/dev/null
curl -fsSL https://packages.opentofu.org/opentofu/tofu/gpgkey | sudo gpg --no-tty --batch --dearmor -o /etc/apt/keyrings/opentofu-repo.gpg >/dev/null
sudo chmod a+r /etc/apt/keyrings/opentofu.gpg /etc/apt/keyrings/opentofu-repo.gpg
```
create the OpenTofu source list:
```
echo \
  "deb [signed-by=/etc/apt/keyrings/opentofu.gpg,/etc/apt/keyrings/opentofu-repo.gpg] https://packages.opentofu.org/opentofu/tofu/any/ any main
deb-src [signed-by=/etc/apt/keyrings/opentofu.gpg,/etc/apt/keyrings/opentofu-repo.gpg] https://packages.opentofu.org/opentofu/tofu/any/ any main" | \
  sudo tee /etc/apt/sources.list.d/opentofu.list > /dev/null
sudo chmod a+r /etc/apt/sources.list.d/opentofu.list
```
install open tofu:
```
sudo apt-get update
sudo apt-get install -y tofu
```

#### Features Unique to OpenTofu

> https://opentofu.org/#features-header

**Exclusion Flag**

Selectively exclude resources from operations with the -exclude flag. This provides more control during testing and rollouts, allowing you to focus on specific parts of your infrastructure.

```bash
tofu plan -exclude="aws_instance.database"
tofu apply -exclude="module.network"
```
Exclude multiple resources:
```
tofu apply \
  -exclude="aws_instance.web[0]" \
  -exclude="aws_instance.web[1]"
```

**Provider Iteration with for_each**

Dynamically generate provider configurations with for_each, eliminating repetitive code and improving maintainability. Perfect for multi-region deployments, multi-environment setups (dev/staging/prod), multi-account scenarios, and cross-cloud implementations. Provider for_each enables cleaner infrastructure patterns, simplified credential rotation, and more controlled progressive rollouts across your infrastructure landscape.

in `main.tf`
```
# Define regions for deployment
variable "regions" {
  type    = set(string)
  default = ["us-west-1", "us-east-1", "eu-west-1"]
}

variable "disabled_regions" {
  type    = set(string)
  default = []
}

# Create provider for each region
provider "aws" {
  alias    = "by_region"
  region   = each.value
  for_each = var.regions
}

# Deploy resources in each active region
module "deploy" {
  source    = "./deploy"
  providers = {
    aws = aws.by_region[each.key]
  }
  for_each = setsubtract(var.regions, var.disabled_regions)
}
```

**Early Variable/Local Evaluation**

Update all your modules programmatically with a single variable change. Never miss updating a module version by accident - keep your infrastructure consistent and secure with centralized version management.

in `main.tf`
```
# Define module version as a variable
variable "aws_module_version" {
  description = "Version of AWS modules to use"
  type        = string
  default     = "5.6.1"
}

# Use the variable for module versioning
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = var.aws_module_version

  name = "my-vpc"
  cidr = "10.0.0.0/16"

  azs             = ["us-west-2a", "us-west-2b"]
  private_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  public_subnets  = ["10.0.101.0/24", "10.0.102.0/24"]
```

**State Encryption**


in `main.tf`
```
# Configure state encryption
terraform {
  encryption {
    # Define a passphrase-based key provider
    key_provider "pbkdf2" "mykey" {
      passphrase = "correct-horse-battery-staple"
      key_length = 32
      iterations = 600000
    }

    # Configure AES-GCM encryption method
    method "aes_gcm" "default" {
      key_provider = key_provider.pbkdf2.mykey
    }

    # Enable encryption for state files
    state {
      method = method.aes_gcm.default
      enforced = true
    }
  }
}
```

### Floci installation

> https://floci.io/

on Cli with installation script:
```
curl -fsSL https://floci.io/install.sh | sh
```
start the AWS emulator and load its endpoints:
```
floci start && eval $(floci env)
```

### environment-specific configuration

→ terraform workspaces to separate the local infrastructure from the actual AWS infrastructure

in `environments/local.tfvars`
```
useFloci = true
```
in `environments/aws.tfvars`
```
useFloci = false
```

### separate terraform state

local:

- local.tfvars
- terraform.tfstate.d/local/

AWS:

- aws.tfvars
- terraform.tfstate.d/aws/

## cost estimate

> AWS pricing calculator: https://calculator.aws/

### Assumptions

| Assumption                       | Value                                      |
| -------------------------------- | ------------------------------------------ |
| Uploads per month                | 30,000                                     |
| Average size of an original      | 4 MB                                       |
| Average size of a thumbnail      | 40 KB                                      |
| Views per thumbnail              | 50                                         |
| Views per original (detail page) | 3                                          |
| Operating hours                  | 24/7                                       |
| Lambda                           | The duration and memory you measured in B4 |

### Tasks

1. Build an estimate in the AWS Pricing Calculator for us-east-1, on-demand pricing (ignoring the Free Tier). Save it and include the share link in your report.
2. Create a table with the monthly cost per component and the total. Which component is the largest cost driver? Did that surprise you?
3. S3 storage grows every month. What will the monthly bill be in month 12?
4. Idle cost: What would you pay per month if PhotoShare had no users at all?
5. Propose two concrete optimisations and estimate their savings.
6. What does your current build cost per day? How many days would your remaining credits last if you never stopped anything?

When the browser downloads an image via a pre-signed URL, the bucket owner pays for the data transfer to the internet.

### .gitignore

```
# Terraform
.terraform/
.terraform.tfstate.lock.info
terraform.tfstate.d/
*.tfstate
*.tfstate.*
*.tfplan
*.tfvars
*.tfvars.json
crash.log
crash.*.log

# Keep example configurations
!*.tfvars.example

# Generated files
gen/
bin/

# Secrets
.env
.env.*
```

### directory structure

```
# cd ~/projects
mkdir -p aws-terraform
cd aws-terraform

mkdir -p modules/sshLoginKeys
mkdir -p tpl gen bin environments

touch main.tf
touch providers.tf
touch variables.tf
touch outputs.tf
touch config.auto.tfvars
touch compose.yaml
touch .gitignore

git init
```

### floci docker container

`compose.yaml`
```
services:
  floci:
    image: floci/floci:latest
    container_name: photoshare-floci
    ports:
      - "127.0.0.1:4566:4566"
```
start container:
```
docker compose up -d
```
check start:
```
docker compose ps
docker compose logs floci
```
configure local credentials
```
aws configure set aws_access_key_id test --profile floci
aws configure set aws_secret_access_key test --profile floci
aws configure set region us-east-1 --profile floci
aws configure set output json --profile floci
```
configure the local endpoint:
```
aws configure set endpoint_url http://localhost:4566 --profile floci
```
test floci caller identity:
```
aws --profile floci --endpoint-url http://localhost:4566 sts get-caller-identity
```
test floci vm and vpc creation:
```
aws --profile floci --endpoint-url http://localhost:4566 ec2 describe-vpcs
```
test floci s3 bucket and lambdas:
```
aws --profile floci --endpoint-url http://localhost:4566 s3 ls
```

### intialize terraform


link open tofu instead of terraform:
```

```
initialize directory:
```
terraform init
```
create workspaces:
```
terraform workspace new aws
terraform workspace new local
```
check by listing the workspaces:
```
terraform workspace list
```
prevent accidental deployment in `main.tf`:
```
resource "terraform_data" "environmentGuard" {
  lifecycle {
    precondition {
      condition = (
        (terraform.workspace == "local" && var.useFloci) ||
        (terraform.workspace == "aws" && !var.useFloci)
      )

      error_message = "Workspace and provider environment do not match."
    }
  }
}
```
validate the project:
```
terraform fmt -recursive
terraform validate
```
and the local workspace:
```
terraform workspace select local
terraform plan -var-file=environments/local.tfvars
```

### create ssh-keys

```
mkdir -p ~/.ssh
chmod 700 ~/.ssh

ssh-keygen -t ed25519 -a 100 -C "aws-terraform" -f ~/.ssh/aws-terraform.id_ed25519
```
is ssh-agent running: if SSH_AUTH_SOCK is set, it contains the path to the socket
```
echo "$SSH_AUTH_SOCK"
```
fingerprints of all SSH identities currently loaded into the SSH agent
```
ssh-add -l
```
Key hinzufügen:
```
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/aws-terraform.id_ed25519
```
Agent forwarding will remain optional. Where possible, connecting directly through the Instance Connect Endpoint is preferable to forwarding the agent through another machine.
The isolated subnets will only contain an RDS database, no additional Linux VMs. RDS does not support SSH login, so SSH access will only be needed if there are vms in the isolated subnet.

### AWS Learner Lab credentials

general structure for `~/.aws/credentials`
```
[learnerlab]
aws_access_key_id = TEMPORARY_ACCESS_KEY
aws_secret_access_key = TEMPORARY_SECRET_KEY
aws_session_token = TEMPORARY_SESSION_TOKEN
```
credentials from AWS Academy → AWS Details → AWS CLI

### additional configurations

configure the region:
```
aws configure set region us-east-1 --profile learnerlab
```
verify the account:
```
aws --profile learnerlab sts get-caller-identity
```

## testing

### testing strategy

| Test                                   | Where to test          |
| -------------------------------------- | ---------------------- |
| Terraform syntax and module references | Locally                |
| Variable validation                    | Locally                |
| Resource dependencies                  | Floci, where supported |
| Resource creation and destruction      | Floci, where supported |
| Real IAM permissions                   | AWS                    |
| Actual EC2 instances and SSH           | AWS                    |
| NAT and network isolation              | AWS                    |
| ALB health checks                      | AWS                    |
| Public DNS delegation                  | AWS                    |
| Trusted Let's Encrypt certificate      | Public DNS and AWS     |
