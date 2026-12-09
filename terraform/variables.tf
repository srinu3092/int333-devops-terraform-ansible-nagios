variable "docker_host" {
  description = "Optional Docker daemon URI (defaults to DOCKER_HOST env var or local socket)"
  type        = string
  default     = null
}

variable "network_name" {
  description = "Name of the private Docker network"
  type        = string
  default     = "devops_net"
}

variable "network_subnet" {
  description = "Subnet CIDR for devops_net"
  type        = string
  default     = "172.28.0.0/16"
}

variable "network_gateway" {
  description = "Gateway IP for devops_net"
  type        = string
  default     = "172.28.0.1"
}

variable "mailhog_image" {
  description = "MailHog Docker image tag"
  type        = string
  default     = "mailhog/mailhog:v1.0.1"
}

variable "mailhog_ip" {
  description = "Static IP address for MailHog container"
  type        = string
  default     = "172.28.0.15"
}

variable "nodes" {
  description = "Map of managed Linux server nodes to provision"
  type = map(object({
    ipv4_address = string
    memory_mb    = number
    ports = list(object({
      internal = number
      external = number
      ip       = optional(string, "127.0.0.1")
      protocol = optional(string, "tcp")
    }))
    volume_key = optional(string, null)
    mount_path = optional(string, null)
  }))
  default = {
    web1 = {
      ipv4_address = "172.28.0.11"
      memory_mb    = 512
      ports = [
        { internal = 22, external = 2211, ip = "127.0.0.1" }
      ]
    }
    db1 = {
      ipv4_address = "172.28.0.12"
      memory_mb    = 512
      ports = [
        { internal = 22, external = 2212, ip = "127.0.0.1" }
      ]
      volume_key = "pgdata"
      mount_path = "/var/lib/postgresql"
    }
    proxy1 = {
      ipv4_address = "172.28.0.13"
      memory_mb    = 256
      ports = [
        { internal = 22, external = 2213, ip = "127.0.0.1" },
        { internal = 80, external = 8080, ip = "127.0.0.1" }
      ]
    }
    nagios1 = {
      ipv4_address = "172.28.0.14"
      memory_mb    = 512
      ports = [
        { internal = 22, external = 2214, ip = "127.0.0.1" },
        { internal = 80, external = 8081, ip = "127.0.0.1" }
      ]
      volume_key = "nagios_data"
      mount_path = "/var/lib/nagios4"
    }
  }
}
