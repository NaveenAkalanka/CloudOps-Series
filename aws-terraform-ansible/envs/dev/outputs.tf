output "instance_id" {
  value = module.server_web_1.instance_id
}

output "public_ip" {
  value = module.server_web_1.public_ip
}

output "app_url" {
  value = "http://${module.server_web_1.public_dns}"
}
