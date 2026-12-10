resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = false # public IPs are requested per server

  tags = merge(local.module_tags, {
    Name      = "${var.name}-public-a"
    Component = "subnet-public"
    Tier      = "public"
  })
}
