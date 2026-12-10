resource "aws_key_pair" "this" {
  key_name   = var.key_name
  public_key = var.ssh_public_key

  tags = merge(local.module_tags, {
    Name      = var.key_name
    Component = "key-pair"
  })
}
