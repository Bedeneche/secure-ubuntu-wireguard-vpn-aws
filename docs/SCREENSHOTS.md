# Evidence checklist: Secure Ubuntu + WireGuard VPN lab

Save every screenshot in `docs/images/`. Hide your AWS account ID and your home IP before the repo goes public.


## Day 1: servers and firewalls

- [x] `day1-01-terraform-apply-complete.png`: terraform apply, 10 resources
- [x] `day1-02-ssh-app-login-through-vpn.png`: ssh seclab-app through the VPN server
- [x] `day1-03-timeout-test.png`: SSH to the app server's public IP times out
- [x] `day1-04-vpn-sg-inbound.png`: VPN security group inbound rules
- [x] `day1-05-app-sg-inbound.png`: app security group inbound rules
- [x] `day1-06-ec2-instances.png`: EC2 console with both servers running

## Day 2: harden Ubuntu

- [x] `day2-01-lynis-before.png`: Lynis before (64)
- [x] `day2-02-sshd-config-ok.png`: sshd config test OK
- [x] `day2-03-password-login-refused.png`: password login refused
- [x] `day2-04-sshd-settings.png`: active sshd settings
- [x] `day2-05-ufw-status.png`: ufw status
- [x] `day2-06-fail2ban-status.png`: fail2ban sshd jail
- [x] `day2-07-auto-updates.png`: automatic updates on
- [x] `day2-08-lynis-after.png`: Lynis after SSH/ufw/fail2ban (65)
- [x] `day2-09-lynis-comparison.png`: 64 to 65 comparison

## Day 3: WireGuard VPN

- [x] `day3-01-wg-show-server.png`: wg show on the VPN server
- [x] `day3-02-tunnel-connected.png`: WireGuard client connected
- [x] `day3-03-ping-vpn-through-tunnel.png`: ping the VPN server through the tunnel
- [x] `day3-03b-ssh-app-through-tunnel.png`: SSH to the app server through the tunnel
- [x] `day3-03c-ssh-vpn-through-tunnel.png`: SSH to the VPN server over the tunnel
- [x] `day3-03d-ping-app-through-tunnel.png`: ping both servers through the tunnel
- [x] `day3-04-ssh-closed-from-internet.png`: SSH to the VPN public IP times out
- [x] `day3-04b-terraform-close-public-ssh.png`: terraform apply removing the SSH rule
- [x] `day3-05-vpn-sg-only-wireguard.png`: VPN security group: only UDP 51820
- [x] `day3-06-vpn-server-ufw.png`: VPN server ufw rules

## Day 4: Ansible role

- [x] `day4-00-wsl-ubuntu-installed.png`: WSL Ubuntu installed
- [x] `day4-00b-ansible-version.png`: Ansible version and tunnel ping
- [x] `day4-00c-ansible-inventory-and-ping.png`: inventory and ping
- [x] `day4-01-role-skeleton.png`: role skeleton
- [x] `day4-02-install-packages-run.png`: package task run
- [x] `day4-03-packages-verified.png`: packages verified
- [x] `day4-04-coredump-task-run.png`: core dump task and handler
- [x] `day4-05-suid-check-and-umask-before.png`: suid_dumpable check, umask before
- [x] `day4-06-umask-task-run.png`: umask task run
- [x] `day4-07-umask-verified.png`: umask 027 verified
- [x] `day4-08-check-then-first-run.png`: dry run then first run
- [x] `day4-09-auditd-verified.png`: auditd verified
- [x] `day4-10-second-run-changed-0.png`: second run changed=0

## Day 5: measure

- [x] `day5-01-lynis-after.png`: Lynis after the Ansible role (73)
- [ ] `day5-02-vpn-server-lynis.png`: Lynis score on the VPN server too

## Day 6: pipeline security

- [x] `day6-01-actions-green.png`: GitHub Actions run, green (shows both the Trivy and Gitleaks jobs)
- [ ] `day6-02-trivy-config-scan.png`: Trivy config scan step
- [ ] `day6-03-gitleaks.png`: Gitleaks step

## Day 7: finish

- [ ] `day7-01-readme-on-github.png`: the finished README on GitHub
- [ ] `day7-02-terraform-destroy.png`: terraform destroy complete
