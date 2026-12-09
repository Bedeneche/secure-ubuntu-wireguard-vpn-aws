# Secure Ubuntu Servers behind a WireGuard VPN on AWS

A hands-on DevSecOps lab. Two hardened Ubuntu servers that can only be reached through a VPN, built with **Terraform**,
hardened with **Ansible**, and checked by a **GitHub Actions** security pipeline (Trivy and Gitleaks).

> This is a learning project, not production work. Every claim below has a screenshot in [docs/EVIDENCE.md](docs/EVIDENCE.md).

## Result at a glance
| Goal | Result | Proof |
|---|---|---|
| The app server is hidden from the internet | SSH to its public IP times out | `day1-03` |
| The VPN server exposes one thing only | UDP 51820 (WireGuard) from one IP. No SSH rule | `day3-05` |
| Admin access only through the VPN | SSH works on the tunnel address, times out on the public IP | `day3-03c`, `day3-04` |
| Server hardening is measurable | Lynis hardening index (app server): **64 → 65 → 73** | `day5-01` |
| Hardening is repeatable | Second Ansible run: `changed=0` on both servers | `day4-10` |
| Security is checked automatically | Trivy (Terraform scan) and Gitleaks pass, no leaks found | `day6-01` |

## Architecture
```
 My laptop (WireGuard client 10.10.0.2)
      │  UDP 51820, encrypted tunnel
      ▼
 seclab-vpn  (tunnel address 10.10.0.1)  ← the only server reachable from the internet
      │  private network (default VPC)
      ▼
 seclab-app  ← no inbound from the internet; SSH only from the VPN server
```
Cloud firewall (security groups) and the server firewall (`ufw`) both enforce this, so the design has two layers.

## What I built
| Layer | Tool | What it does |
|---|---|---|
| Infrastructure | Terraform | 2 Ubuntu 22.04 servers, security groups, encrypted disks, IMDSv2 in the default VPC (no NAT gateway, no Elastic IP) |
| Private access | WireGuard | One tunnel from my laptop; the VPN server forwards tunnel traffic to the private network |
| Server hardening | Ansible role `security_hardening` | Repeatable controls, each tested with `--check`, a real run, and a separate verification |
| Server firewall | ufw | Default deny; VPN server allows only WireGuard and SSH on the tunnel interface |
| Brute-force protection | fail2ban | Bans repeated failed SSH logins (the connecting address is on the ignore list) |
| Patching | unattended-upgrades | Automatic security updates |
| Measuring | Lynis | Before and after hardening index |
| Pipeline | GitHub Actions, Trivy, Gitleaks | Scans the Terraform and looks for leaked secrets on every push |

## Security controls
**Cloud:** SSH variable refuses `0.0.0.0/0`; the app server's firewall accepts SSH only from the VPN server's security group (not from an IP); IMDSv2 required; encrypted root volumes.

**Network:** WireGuard is the only way in. IP forwarding is on and a `MASQUERADE` rule lets tunnel traffic (`10.10.0.0/24`) reach the private network (`172.31.80.0/20`).

**Server (SSH):** key-only login, no root login, `MaxAuthTries 3`, short login grace time, no X11/agent/TCP forwarding.

**Server (Ansible role):** security packages (`auditd`, `aide`, `debsums`, `libpam-tmpdir`, `apt-show-versions`, `apt-listchanges`), core dump restriction (`fs.suid_dumpable = 0` applied through a handler), secure default `umask 027`, `auditd` enabled and running.

**Pipeline:** Trivy scans the Terraform; the outbound (egress) rules it flags are documented as intentional exceptions. Gitleaks scans for secrets and saves a SARIF report as an artifact.

## Evidence
Full list with explanations: [docs/EVIDENCE.md](docs/EVIDENCE.md). The key shots:

![SSH to the app server's public IP times out](docs/images/day1-03-timeout-test.png)

![VPN security group: only the WireGuard rule](docs/images/day3-05-vpn-sg-only-wireguard.png)

![SSH to the app server through the tunnel](docs/images/day3-03b-ssh-app-through-tunnel.png)

![Lynis hardening index 73](docs/images/day5-01-lynis-after.png)

![Second Ansible run, changed=0](docs/images/day4-10-second-run-changed-0.png)

![Security scan pipeline passing](docs/images/day6-01-actions-green.png)

## How to run it
1. **Infrastructure** (`terraform/`): copy `terraform.tfvars.example` to `terraform.tfvars`, set `allowed_cidr` (your IP with `/32`) and `key_name`, then `terraform init`, `terraform validate`, `terraform plan`, `terraform apply`.
2. **Connect** through the VPN server with the generated `ssh_config_snippet`.
3. **WireGuard:** configure `wg0` on the VPN server (`10.10.0.1/24`) with the laptop as the single peer (`10.10.0.2/32`), enable IP forwarding and the `MASQUERADE` rule, and allow UDP 51820 in `ufw`. Then set `public_ssh_enabled = false` and run `terraform apply` to close public SSH.
4. **Ansible** (from WSL): `export ANSIBLE_CONFIG=$PWD/ansible/ansible.cfg`, then run the playbook with `--check`, then for real, then again (expect `changed=0`).
5. **Pipeline:** push to GitHub; the `Security Scans` workflow runs Trivy and Gitleaks.

## Problems I hit and fixed
| Problem | Cause and fix |
|---|---|
| `terraform` could not start | Commands must run inside the folder with the `.tf` files, after `init` |
| `fail2ban` reported "Failed to access socket" | A start/restart race. Waiting fixed it; `backend = systemd` reads logins from the journal |
| SSH session dropped with "Connection reset by peer" | An idle connection on my network; reconnecting fixed it |
| Ansible ignored `ansible.cfg` in WSL | `/mnt/c` is world-writable. Fixed with `ANSIBLE_CONFIG` |
| Lynis score only rose from 64 to 65 | SSH, firewall and `fail2ban` earn few points alone. The Ansible role raised it to 73 |
| Trivy flagged outbound firewall rules | The servers need outbound access for updates. Documented as intentional exceptions |

## Limits and next steps
- The 73 score is the **app server**; measure the VPN server too.
- `aide` is installed; its database still needs initialising to be useful.
- Lynis still reports no malware scanner (for example `rkhunter`).
- WireGuard is configured by hand; automate it with Ansible and keep keys in a secrets store.
- Only one VPN client (my laptop). A real setup needs per-user keys and logging to a central place.

## Clean up
```bash
terraform destroy
```
Run it when you finish: the servers and their public IP addresses cost money every hour.
