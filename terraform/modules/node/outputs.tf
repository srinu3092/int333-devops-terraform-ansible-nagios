output "container_id" {
  description = "Docker container ID"
  value       = docker_container.this.id
}

output "container_name" {
  description = "Docker container name"
  value       = docker_container.this.name
}

output "ipv4_address" {
  description = "Static IPv4 address assigned to the container"
  value       = var.ipv4_address
}
