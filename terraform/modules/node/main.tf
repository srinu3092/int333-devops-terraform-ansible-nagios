resource "docker_container" "this" {
  name        = var.name
  hostname    = var.name
  image       = var.image
  restart     = var.restart_policy
  memory      = var.memory_mb
  memory_swap = var.memory_mb * 2

  networks_advanced {
    name         = var.network_name
    ipv4_address = var.ipv4_address
  }

  dynamic "ports" {
    for_each = var.ports
    content {
      internal = ports.value.internal
      external = ports.value.external
      ip       = ports.value.ip
      protocol = ports.value.protocol
    }
  }

  dynamic "volumes" {
    for_each = var.volumes
    content {
      volume_name    = volumes.value.volume_name
      container_path = volumes.value.container_path
      read_only      = volumes.value.read_only
    }
  }
}
