output "instance_id" {
  value = module.compute.instance_id
}

output "public_ip" {
  value = module.compute.public_ip
}

output "app_url" {
  value = "http://${module.compute.public_dns}"
}
