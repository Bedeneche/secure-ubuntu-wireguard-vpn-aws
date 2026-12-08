output "vpn_public_ip" {
  description = "Public IP of the VPN server (changes if you stop and start it)"
  value       = aws_instance.vpn.public_ip
}

output "vpn_private_ip" {
  value = aws_instance.vpn.private_ip
}

output "app_private_ip" {
  description = "The app server is reached through the VPN server"
  value       = aws_instance.app.private_ip
}

output "app_public_ip_for_testing" {
  description = "TEST ONLY: SSH to this address must TIME OUT. That proves the app server is not exposed."
  value       = aws_instance.app.public_ip
}

output "ssh_config_snippet" {
  description = "Paste into ~/.ssh/config (replace YOUR-KEY.pem), then use: ssh seclab-vpn  and  ssh seclab-app"
  value       = <<-EOT
    Host seclab-vpn
      HostName ${aws_instance.vpn.public_ip}
      User ubuntu
      IdentityFile ~/Downloads/YOUR-KEY.pem

    Host seclab-app
      HostName ${aws_instance.app.private_ip}
      User ubuntu
      IdentityFile ~/Downloads/YOUR-KEY.pem
      ProxyJump seclab-vpn
  EOT
}
