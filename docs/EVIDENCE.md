# Evidence: Days 1 and 2

Real screenshots from the lab, each with what it proves.

## Day 1: servers and firewalls

**Terraform created everything: 10 resources** (2 servers, 2 firewalls, 6 firewall rules).

![terraform apply complete](images/day1-01-terraform-apply-complete.png)

**SSH to the app server works through the VPN server.** The line "Last login ... from 172.31.87.107" shows the connection came from the VPN server's private address.

![SSH to the app server through the VPN server](images/day1-02-ssh-app-login-through-vpn.png)

**The app server cannot be reached directly from the internet.** SSH to its public IP times out. This is the key Day 1 proof.

![SSH to the app server's public IP times out](images/day1-03-timeout-test.png)

**The VPN server firewall** allows only SSH and the WireGuard port (UDP 51820), and both come only from my own single IP (`/32`, the digits are hidden here).

![VPN server security group inbound rules](images/day1-04-vpn-sg-inbound.png)

**The app server firewall** allows only SSH and ping, and the source is the VPN server's security group (`sg-03642...`), not an IP address.

![App server security group inbound rules](images/day1-05-app-sg-inbound.png)

**Both servers are running** (`seclab-vpn` and `seclab-app`, `t3.micro`, 3/3 status checks passed).

![EC2 instances running](images/day1-06-ec2-instances.png)

## Day 2: hardening Ubuntu (SSH)

**Starting security score: Lynis hardening index 64** (measured before any change).

![Lynis hardening index before changes](images/day2-01-lynis-before.png)

**The new SSH configuration was tested before it was applied** (`config OK`).

![sshd configuration test passed](images/day2-02-sshd-config-ok.png)

**Password login is refused.** Forcing a password gives "Permission denied (publickey)", so only keys work.

![Password login refused](images/day2-03-password-login-refused.png)

**The hardened settings are active:** `maxauthtries 3`, `permitrootlogin no`, `passwordauthentication no`, `allowtcpforwarding no`.

![Active sshd settings](images/day2-04-sshd-settings.png)

**The Ubuntu firewall (`ufw`) is active on the app server.** Everything incoming is denied by default, and the only rule allows SSH (22/tcp) from the VPN server's address.

![ufw status on the app server](images/day2-05-ufw-status.png)

**fail2ban is running and watching SSH logins.** The configuration test passed, and the `sshd` jail is active (3 failed attempts in 10 minutes means a 1-hour ban). Nothing is banned yet, which is normal.

![fail2ban sshd jail status](images/day2-06-fail2ban-status.png)

**fail2ban runs as a service** and starts automatically (active for hours, no errors).

![fail2ban service running](images/day2-06b-fail2ban-service-running.png)

**Automatic security updates are on** (`Update-Package-Lists "1"` and `Unattended-Upgrade "1"`).

![unattended-upgrades enabled](images/day2-07-auto-updates.png)

**Measured result: Lynis hardening index 64 before, 65 after** SSH hardening, the firewall, fail2ban and automatic updates. The score is a rough indicator, and the next round of fixes (Day 4, automated with Ansible) targets Lynis's own suggestions.

![Lynis hardening index after](images/day2-08-lynis-after.png)

![Lynis before and after comparison](images/day2-09-lynis-comparison.png)

## Day 3: WireGuard VPN

**The VPN tunnel is active on my laptop.** The client shows a recent handshake with the VPN server (`:51820`), the tunnel address `10.10.0.2/24`, and the allowed networks `10.10.0.0/24` and `172.31.80.0/20` (the private network where the servers live).

![WireGuard tunnel active on the laptop](images/day3-02-tunnel-connected.png)

**The server side of the tunnel.** `wg show` lists my laptop as the only peer (`10.10.0.2/32`) with a fresh handshake. IP forwarding is on (`ip_forward = 1`) and one `MASQUERADE` rule lets tunnel traffic reach the private network. My real IP address is hidden.

![wg show on the VPN server](images/day3-01-wg-show-server.png)

**The VPN server's firewall** allows only the WireGuard port (UDP 51820) from the internet. SSH is allowed only on the tunnel interface (`wg0`) and only from my laptop's tunnel address. Two forwarding rules connect the tunnel to the private network.

![VPN server ufw rules](images/day3-06-vpn-server-ufw.png)

**The tunnel carries traffic.** Ping to the VPN server's tunnel address, with no packet loss.

![Ping to the VPN server through the tunnel](images/day3-03-ping-vpn-through-tunnel.png)

**SSH to the VPN server over the tunnel.** The "Last login ... from 10.10.0.2" line shows the connection came through the tunnel.

![SSH to the VPN server over the tunnel](images/day3-03c-ssh-vpn-through-tunnel.png)

**SSH straight to the app server's private address.** Only the tunnel makes this address reachable. "Last login ... from 172.31.87.107" shows the VPN server relayed the connection.

![SSH to the app server through the tunnel](images/day3-03b-ssh-app-through-tunnel.png)

**Ping to both servers through the tunnel** (from a second machine on my laptop), 0% packet loss.

![Ping to both servers through the tunnel](images/day3-03d-ping-app-through-tunnel.png)

**Closing the public door.** Terraform removed the public SSH rule from the VPN server's firewall (1 destroyed).

![terraform apply removed the SSH rule](images/day3-04b-terraform-close-public-ssh.png)

**SSH to the VPN server's public IP now times out.** The only way in is the VPN.

![SSH to the public IP times out](images/day3-04-ssh-closed-from-internet.png)

**The VPN server's cloud firewall now has one rule:** UDP 51820 (WireGuard), only from my own IP (`/32`, digits hidden). There is no SSH rule at all.

![VPN security group with only the WireGuard rule](images/day3-05-vpn-sg-only-wireguard.png)

## Day 4: Ansible hardening role (built and tested one control at a time)

**Ansible control machine:** Ubuntu 22.04 in WSL on my laptop, Ansible 2.12, and an inventory that reaches both servers through the VPN.

![WSL Ubuntu 22.04 installed](images/day4-00-wsl-ubuntu-installed.png)

![Ansible version and tunnel ping from WSL](images/day4-00b-ansible-version.png)

![Ansible inventory and ping](images/day4-00c-ansible-inventory-and-ping.png)

I built a role called `security_hardening`. For every control I followed the same routine: **dry run (`--check`), real run, then verify with a separate command.**

**The role skeleton** (`tasks`, `handlers`, `templates`, `defaults`).

![Role skeleton](images/day4-01-role-skeleton.png)

**Control 1: install security packages.** The dry run and the real run both report `changed`, and a separate command confirms the packages are installed.

![Package task run](images/day4-02-install-packages-run.png)

![Packages verified](images/day4-03-packages-verified.png)

**Control 2: restrict core dumps.** The task changed both servers and triggered the handler that applies the kernel setting (`sysctl`). A separate command confirms `fs.suid_dumpable = 0`.

![Core dump task and handler](images/day4-04-coredump-task-run.png)

![Core dump setting verified, umask before the change](images/day4-05-suid-check-and-umask-before.png)

**Control 3: secure default umask.** Before the change, `UMASK` was `022`. After the task it is `027`, so new files are no longer readable by every user.

![umask task run](images/day4-06-umask-task-run.png)

![umask verified as 027](images/day4-07-umask-verified.png)

**Control 4: auditing.** `auditd` and the file integrity tool `aide` are installed, and `auditd` is active.

![auditd verified](images/day4-09-auditd-verified.png)

**The dry run and the first real run** of the package task.

![Dry run then first run](images/day4-08-check-then-first-run.png)

**The role is repeatable.** Running it again changes nothing on either server (`changed=0`).

![Second run with changed=0](images/day4-10-second-run-changed-0.png)

## Day 5: measuring the result

**Lynis hardening index on the app server: 73** (up from 65 and a baseline of 64). 255 tests were performed. Lynis still flags the missing malware scanner as the next gap.

![Lynis hardening index after Ansible](images/day5-01-lynis-after.png)

| Step | Lynis hardening index (app server) |
|---|---|
| Baseline, a fresh Ubuntu 22.04 server | 64 |
| After SSH hardening, `ufw`, `fail2ban`, automatic updates | 65 |
| After the Ansible role | **73** |

The score is a rough indicator, not proof of security. The proof is the list of controls above, each one tested and repeatable.

## Day 6: security checks in a pipeline

**A GitHub Actions workflow (`security-scan.yml`) scans the project on every push.** One job runs a Trivy scan of the Terraform configuration, the other runs Gitleaks to look for leaked secrets. Both pass, the run takes 15 seconds, and the Gitleaks report is saved as an artifact (`gitleaks-results.sarif`) that shows **no leaks**. The run is named "Document intentional egress exceptions for Trivy": the outbound firewall rules are flagged by Trivy and are documented as intentional, because the servers need outbound access for updates.

![Security scan workflow passing](images/day6-01-actions-green.png)

## Extra screenshots
The `images/extra/` folder keeps more captures for reference. They are not used above.
