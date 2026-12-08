# ===========================================================================
# Secure Ubuntu + WireGuard VPN lab: Day 1
# Two Ubuntu 22.04 servers in your DEFAULT VPC (no custom VPC, NAT gateway or Elastic IP: keeps cost low)
#   - seclab-vpn: the only server reachable from the internet (SSH from YOUR IP today, WireGuard UDP from Day 3)
#   - seclab-app: NO inbound from the internet. SSH only from the VPN server.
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
  subnet_id = sort(data.aws_subnets.default.ids)[0]                          # one stable default subnet
  wg_cidr   = var.wireguard_allowed_cidr != "" ? var.wireguard_allowed_cidr : var.allowed_cidr
}

# ---------- Latest Ubuntu 22.04 LTS from Canonical ----------
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]                                             # Canonical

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
# Firewalls (security groups). Default rule: everything denied unless listed.
# ===========================================================================

# ---------- VPN server firewall ----------
resource "aws_security_group" "vpn" {
  name        = "seclab-vpn-sg"
  description = "VPN server: SSH from my IP (until Day 3) and WireGuard"
  vpc_id      = data.aws_vpc.default.id
  tags        = { Name = "seclab-vpn-sg" }
}

# SSH from YOUR IP only. Remove on Day 3 with public_ssh_enabled = false.
resource "aws_vpc_security_group_ingress_rule" "vpn_ssh" {
  count             = var.public_ssh_enabled ? 1 : 0
  security_group_id = aws_security_group.vpn.id
  description       = "SSH from my IP only"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.allowed_cidr
}

# WireGuard (UDP). Nothing listens yet on Day 1; you install it on Day 3.
resource "aws_vpc_security_group_ingress_rule" "vpn_wireguard" {
  security_group_id = aws_security_group.vpn.id
  description       = "WireGuard VPN"
  ip_protocol       = "udp"
  from_port         = var.wireguard_port
  to_port           = var.wireguard_port
  cidr_ipv4         = local.wg_cidr
}

# Outbound: allow everything (package updates, forwarding VPN traffic)
resource "aws_vpc_security_group_egress_rule" "vpn_all" {
  security_group_id = aws_security_group.vpn.id
  description       = "All outbound"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

# ---------- App server firewall ----------
resource "aws_security_group" "app" {
  name        = "seclab-app-sg"
  description = "App server: reachable ONLY from the VPN server"
  vpc_id      = data.aws_vpc.default.id
  tags        = { Name = "seclab-app-sg" }
}

# SSH only from members of the VPN server's security group (not from any IP address)
resource "aws_vpc_security_group_ingress_rule" "app_ssh_from_vpn" {
  security_group_id            = aws_security_group.app.id
  description                  = "SSH from the VPN server only"
  ip_protocol                  = "tcp"
  from_port                    = 22
  to_port                      = 22
  referenced_security_group_id = aws_security_group.vpn.id
}

# Ping from the VPN server (handy for testing the tunnel)
resource "aws_vpc_security_group_ingress_rule" "app_ping_from_vpn" {
  security_group_id            = aws_security_group.app.id
  description                  = "ICMP (ping) from the VPN server only"
  ip_protocol                  = "icmp"
  from_port                    = -1
  to_port                      = -1
  referenced_security_group_id = aws_security_group.vpn.id
}

# Outbound allowed so the server can download updates and packages.
# (There is no NAT gateway in the default VPC, so the server keeps a public IP for OUTBOUND traffic only.
#  With no inbound rule from the internet it cannot be reached from outside: you will prove this in the checks.)
resource "aws_vpc_security_group_egress_rule" "app_all" {
  security_group_id = aws_security_group.app.id
  description       = "All outbound"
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
  associate_public_ip_address = true                                         # the VPN server must be reachable

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"                                               # IMDSv2 only
  }

  root_block_device {
    volume_size = 10
    volume_type = "gp3"
    encrypted   = true                                                       # encrypted disk
  }

  tags = { Name = "seclab-vpn", Role = "vpn" }
}

resource "aws_instance" "app" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = var.instance_type
  subnet_id                   = local.subnet_id
  key_name                    = var.key_name
  vpc_security_group_ids      = [aws_security_group.app.id]
  associate_public_ip_address = true                                         # outbound only (see comment on app_all)

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size = 10
    volume_type = "gp3"
    encrypted   = true
  }

  tags = { Name = "seclab-app", Role = "app" }
}
