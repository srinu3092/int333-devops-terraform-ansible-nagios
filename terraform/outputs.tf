output "network_name" {
  description = "Provisioned Docker network name"
  value       = module.network.network_name
}

output "network_subnet" {
  description = "Subnet CIDR of the Docker network"
  value       = var.network_subnet
}

output "volumes" {
  description = "Persistent Docker volume names"
  value = {
    pgdata      = docker_volume.pgdata.name
    nagios_data = docker_volume.nagios_data.name
  }
}

output "server_nodes" {
  description = "Details of provisioned Linux server containers"
  value = {
    for k, node in module.server_nodes : k => {
      container_id = node.container_id
      name         = node.container_name
      ip_address   = node.ipv4_address
    }
  }
}

output "mailhog" {
  description = "Details of provisioned MailHog container"
  value = {
    container_id = module.mailhog.container_id
    name         = module.mailhog.container_name
    ip_address   = module.mailhog.ipv4_address
    smtp_port    = 1025
    web_ui       = "http://127.0.0.1:8025"
  }
}

output "endpoints" {
  description = "Local service endpoints"
  value = {
    flask_via_nginx = "http://127.0.0.1:8080"
    nagios_ui       = "http://127.0.0.1:8081/nagios4"
    mailhog_ui      = "http://127.0.0.1:8025"
  }
}
