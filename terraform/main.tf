
# ===========================================================================
# Secure Ubuntu + WireGuard VPN lab: Day 1
# Two Ubuntu 22.04 servers in your DEFAULT VPC.
# No custom VPC, NAT gateway or Elastic IP.
#
# seclab-vpn: VPN gateway and SSH jump host.
# seclab-app: Private application server, accessible through the VPN.
# ===========================================================================

# ---------- Network lookups (default VPC) ----------
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name   = "default-for-az"
    values = ["true"]
  }

  filter {
    name   = "availability-zone"
    values = var.availability_zones
  }
}

locals {
  subnet_id = sort(data.aws_subnets.default.ids)[0]
  wg_cidr   = var.wireguard_allowed_cidr != "" ? var.wireguard_allowed_cidr : var.allowed_cidr
}

# ---------- Latest Ubuntu 22.04 LTS from Canonical ----------
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ===========================================================================
# Firewalls (security groups)
# ===========================================================================

# ---------- VPN server firewall ----------
resource "aws_security_group" "vpn" {
  name        = "seclab-vpn-sg"
  description = "VPN server: SSH from my IP and WireGuard"
  vpc_id      = data.aws_vpc.default.id
  tags        = { Name = "seclab-vpn-sg" }
}

# SSH from your IP only. Removed after Day 3.
resource "aws_vpc_security_group_ingress_rule" "vpn_ssh" {
  count             = var.public_ssh_enabled ? 1 : 0
  security_group_id = aws_security_group.vpn.id
  description       = "SSH from my IP only"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.allowed_cidr
}

# WireGuard UDP ingress.
resource "aws_vpc_security_group_ingress_rule" "vpn_wireguard" {
  security_group_id = aws_security_group.vpn.id
  description       = "WireGuard VPN"
  ip_protocol       = "udp"
  from_port         = var.wireguard_port
  to_port           = var.wireguard_port
  cidr_ipv4         = local.wg_cidr
}

# Intentional lab exception:
# The VPN gateway needs outbound access for package updates and VPN forwarding.
# Review and restrict this rule before using the configuration in production.
#trivy:ignore:AWS-0104
resource "aws_vpc_security_group_egress_rule" "vpn_all" {
  security_group_id = aws_security_group.vpn.id
  description       = "Intentional lab outbound access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# ---------- App server firewall ----------
resource "aws_security_group" "app" {
  name        = "seclab-app-sg"
  description = "App server: reachable only from the VPN server"
  vpc_id      = data.aws_vpc.default.id
  tags        = { Name = "seclab-app-sg" }
}

# SSH only from the VPN server security group.
resource "aws_vpc_security_group_ingress_rule" "app_ssh_from_vpn" {
  security_group_id            = aws_security_group.app.id
  description                  = "SSH from the VPN server only"
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  referenced_security_group_id = aws_security_group.vpn.id
}

# Ping from the VPN server.
resource "aws_vpc_security_group_ingress_rule" "app_ping_from_vpn" {
  security_group_id            = aws_security_group.app.id
  description                  = "ICMP ping from the VPN server only"
  ip_protocol                  = "icmp"
  from_port                    = -1
  to_port                      = -1
  referenced_security_group_id = aws_security_group.vpn.id
}

# Intentional lab exception:
# The app server needs outbound access to download Ubuntu updates and packages.
# Review and restrict this rule before using the configuration in production.
#trivy:ignore:AWS-0104
resource "aws_vpc_security_group_egress_rule" "app_all" {
  security_group_id = aws_security_group.app.id
  description       = "Intentional lab outbound access"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# ===========================================================================
# Servers
# ===========================================================================

resource "aws_instance" "vpn" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = local.subnet_id
  key_name                    = var.key_name
  vpc_security_group_ids      = [aws_security_group.vpn.id]
  associate_public_ip_address = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size = 10
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "seclab-vpn"
    Role = "vpn"
  }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = local.subnet_id
  key_name                    = var.key_name
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size = 10
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = "seclab-app"
    Role = "app"
  }
}

