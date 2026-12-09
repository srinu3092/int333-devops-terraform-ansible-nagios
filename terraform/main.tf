resource "docker_image" "devops_node" {
  name         = "devops-node:latest"
  keep_locally = true

  build {
    context = "${path.module}/../docker/node"
    tag     = ["devops-node:latest"]
  }

  triggers = {
    dockerfile_sha256      = filesha256("${path.module}/../docker/node/Dockerfile")
    authorized_keys_sha256 = filesha256("${path.module}/../docker/node/authorized_keys")
  }
}

resource "docker_image" "mailhog" {
  name         = var.mailhog_image
  keep_locally = true
}

resource "docker_volume" "pgdata" {
  name = "pgdata"
}

resource "docker_volume" "nagios_data" {
  name = "nagios_data"
}

module "network" {
  source = "./modules/network"

  network_name = var.network_name
  subnet       = var.network_subnet
  gateway      = var.network_gateway
}

locals {
  volumes_by_key = {
    pgdata      = docker_volume.pgdata.name
    nagios_data = docker_volume.nagios_data.name
  }
}

module "server_nodes" {
  for_each = var.nodes
  source   = "./modules/node"

  name         = each.key
  image        = docker_image.devops_node.image_id
  network_name = module.network.network_name
  ipv4_address = each.value.ipv4_address
  memory_mb    = each.value.memory_mb
  ports        = each.value.ports
  volumes = each.value.volume_key != null ? [
    {
      volume_name    = local.volumes_by_key[each.value.volume_key]
      container_path = each.value.mount_path
    }
  ] : []
}

module "mailhog" {
  source = "./modules/node"

  name         = "mailhog"
  image        = docker_image.mailhog.image_id
  network_name = module.network.network_name
  ipv4_address = var.mailhog_ip
  memory_mb    = 128
  ports = [
    { internal = 1025, external = 1025, ip = "127.0.0.1" },
    { internal = 8025, external = 8025, ip = "127.0.0.1" }
  ]
}
