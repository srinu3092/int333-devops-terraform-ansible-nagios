variable "name" {
  description = "Container name and hostname"
  type        = string
}

variable "image" {
  description = "Docker image ID or name:tag"
  type        = string
}

variable "network_name" {
  description = "Docker network name to attach the container to"
  type        = string
}

variable "ipv4_address" {
  description = "Static IPv4 address within the Docker network"
  type        = string
}

variable "memory_mb" {
  description = "Memory limit in megabytes for resource optimization"
  type        = number
  default     = 512
}

variable "ports" {
  description = "List of port mappings for the container"
  type = list(object({
    internal = number
    external = number
    ip       = optional(string, "127.0.0.1")
    protocol = optional(string, "tcp")
  }))
  default = []
}

variable "volumes" {
  description = "List of persistent volume mounts for the container"
  type = list(object({
    volume_name    = string
    container_path = string
    read_only      = optional(bool, false)
  }))
  default = []
}

variable "restart_policy" {
  description = "Docker container restart policy"
  type        = string
  default     = "unless-stopped"
}
