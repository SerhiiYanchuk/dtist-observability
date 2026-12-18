variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "app_name" {
  description = "Project name: used in resource names and tags"
  type        = string
  default     = "dtist-observability"
}

variable "instance_type" {
  description = "EC2 instance type. Elasticsearch + Kibana + Grafana + Prometheus + API need ~4-5 GB RAM: m7i-flex.large (2 vCPU, 8 GB, Free Tier eligible)"
  type        = string
  default     = "m7i-flex.large"
}

variable "volume_size" {
  description = "Root disk size, GB (Docker images of Elasticsearch, Kibana and .NET SDK take ~5 GB)"
  type        = number
  default     = 30
}

variable "ubuntu_version" {
  description = "Ubuntu LTS version for the AMI lookup"
  type        = string
  default     = "26.04"
}

variable "key_name" {
  description = "Name of an existing EC2 key pair (from Lab 2), for manual SSH"
  type        = string
  default     = "dtist-cicd-web"
}

variable "git_repo_url" {
  description = "Public Git repository the server clones and keeps up to date"
  type        = string
  default     = "https://github.com/SerhiiYanchuk/dtist-observability.git"
}

variable "git_branch" {
  description = "Branch to deploy"
  type        = string
  default     = "main"
}

variable "allowed_cidrs" {
  description = "CIDRs allowed to reach SSH and the web UIs (Kibana, Grafana, ...), e.g. [\"203.0.113.10/32\"]"
  type        = list(string)

  validation {
    condition     = length(var.allowed_cidrs) > 0 && alltrue([for c in var.allowed_cidrs : can(cidrhost(c, 0))])
    error_message = "allowed_cidrs must contain valid CIDR blocks, e.g. [\"203.0.113.10/32\"]."
  }
}
