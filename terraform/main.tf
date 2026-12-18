provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.app_name
      ManagedBy = "terraform"
    }
  }
}

locals {
  # Ports opened in the Security Group (only for allowed_cidrs).
  # Elasticsearch (9200) and Fluentd (8080) stay closed: only the API on the server uses them.
  ports = {
    ssh        = 22
    api        = 5080
    metrics    = 9091
    prometheus = 9090
    grafana    = 3000
    kibana     = 5601
  }
}

# Latest official Ubuntu LTS image from Canonical
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-*-${var.ubuntu_version}-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Firewall: SSH, API, metrics, Prometheus, Grafana, Kibana only from allowed_cidrs
resource "aws_security_group" "server" {
  name        = "${var.app_name}-sg"
  description = "SSH and observability UIs from the developer only"

  dynamic "ingress" {
    for_each = local.ports
    content {
      description = ingress.key
      from_port   = ingress.value
      to_port     = ingress.value
      protocol    = "tcp"
      cidr_blocks = var.allowed_cidrs
    }
  }

  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.app_name}-sg"
  }
}

# Server: on first boot user_data installs Docker, clones the repo, starts everything
# and enables a timer that pulls new commits every minute (pull model, like watchtower in Lab 2)
resource "aws_instance" "server" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.server.id]

  root_block_device {
    volume_size = var.volume_size
    volume_type = "gp3"
  }

  user_data = templatefile("${path.module}/user-data.sh.tftpl", {
    repo_url   = var.git_repo_url
    branch     = var.git_branch
    deploy_dir = "/opt/${var.app_name}"
  })
  # user_data runs only on first boot, so recreate the instance when it changes
  user_data_replace_on_change = true

  tags = {
    Name = var.app_name
  }
}
