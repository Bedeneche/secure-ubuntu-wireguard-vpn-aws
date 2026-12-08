variable "aws_region" {
  type        = string
  description = "AWS region"
  default     = "us-east-1"
}

variable "availability_zones" {
  type        = list(string)
  description = "AZs whose DEFAULT subnet may be used (the first one is picked)"
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

variable "allowed_cidr" {
  type        = string
  description = "YOUR public IP in CIDR form, e.g. 102.89.1.2/32 (find it: curl -4 -s ifconfig.me). Used for SSH to the VPN server."

  validation {
    condition     = can(cidrhost(var.allowed_cidr, 0)) && var.allowed_cidr != "0.0.0.0/0"
    error_message = "allowed_cidr must be a valid CIDR and must not be 0.0.0.0/0. Use your own IP, like 102.89.1.2/32."
  }
}

variable "key_name" {
  type        = string
  description = "Name of an EXISTING EC2 key pair (EC2 console -> Key Pairs). You must have its .pem file."
}

variable "instance_type" {
  type        = string
  description = "Instance type for both servers"
  default     = "t3.micro"
}

variable "public_ssh_enabled" {
  type        = bool
  description = "Day 1-2: true (SSH to the VPN server from allowed_cidr). Day 3: set to false once WireGuard works, so port 22 is closed to the internet."
  default     = true
}

variable "wireguard_port" {
  type        = number
  description = "UDP port for WireGuard (used from Day 3)"
  default     = 51820
}

variable "wireguard_allowed_cidr" {
  type        = string
  description = "Who may reach the WireGuard port. Empty = same as allowed_cidr. Use 0.0.0.0/0 only if your IP changes often (WireGuard ignores packets that are not from a known key)."
  default     = ""
}
