variable "network_name" {
  description = "Name of the Docker bridge network"
  type        = string
}

variable "subnet" {
  description = "CIDR subnet for the Docker bridge network"
  type        = string
}

variable "gateway" {
  description = "Gateway IP address for the Docker bridge network"
  type        = string
  default     = null
}
