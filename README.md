# Secure Ubuntu Servers and a WireGuard VPN on AWS

A one-week security lab: two hardened Ubuntu servers, reachable only through a VPN, built with Terraform and
configured with Ansible. The aim is to show real, checkable proof of server and network security.

```
                    today: SSH from my IP                 later: WireGuard tunnel (UDP 51820)
   My laptop ───────────────────────────────▶  seclab-vpn  ◀───────────────────────────  My laptop
                                                   │  private network (default VPC)
                                                   ▼
                                            seclab-app
                          (no inbound from the internet; SSH only from seclab-vpn)
```

## The 7-day plan
| Day | What | Proof |
|---|---|---|
| 1 | Terraform: 2 Ubuntu servers, locked-down security groups (**this folder**) | Terraform output, security group rules, timeout test |
| 2 | Harden Ubuntu: SSH keys only, no root login, `ufw`, `fail2ban`, automatic security updates | Config files |
| 3 | WireGuard on the VPN server, close public SSH | Tunnel test, closed port scan |
| 4 | Automate the hardening with an Ansible role | Playbook, a second run that changes nothing |
| 5 | Lynis audit before and after | Score comparison |
| 6 | GitHub Actions: Trivy config scan of the Terraform + Gitleaks | Green pipeline |
| 7 | README, architecture diagram, lessons, LinkedIn post | Public repo |

## Day 1: build the servers

**Before you start:** AWS CLI configured, Terraform 1.5 or newer, and an EC2 key pair you have the `.pem` file for
(on the console, EC2 → Instances → your `jenkins` instance → **Key pair name** shows one you can use).

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars     # then edit it: your IP and your key pair name
terraform init
terraform validate
terraform plan
terraform apply                                   # type yes. Takes about 1 minute
```

Get your IP with `curl -4 -s ifconfig.me` and add `/32`. If it prints nothing, use https://ifconfig.me in a browser.

### Connect through the VPN server (the jump host)
1. Run `terraform output ssh_config_snippet`, paste it into `~/.ssh/config`, and replace `YOUR-KEY.pem` with your file name.
2. In Git Bash: `chmod 400 ~/Downloads/YOUR-KEY.pem`
3. Test:
   ```bash
   ssh seclab-vpn          # works: you are on the VPN server
   exit
   ssh seclab-app          # works: the connection goes THROUGH the VPN server
   ```

### The checks (these are your Day 1 proof)
| Check | Command or place | Healthy result |
|---|---|---|
| Servers are running | EC2 console | 2 instances, `seclab-vpn` and `seclab-app` |
| App server hides from the internet | `ssh -o ConnectTimeout=8 -i YOUR-KEY.pem ubuntu@$(terraform output -raw app_public_ip_for_testing)` | **Times out.** Take a screenshot |
| Only your IP reaches the VPN server | EC2 → Security Groups → `seclab-vpn-sg` | SSH rule shows your `/32`, never `0.0.0.0/0` |
| App server rule is not an IP | EC2 → Security Groups → `seclab-app-sg` | SSH source is the `seclab-vpn-sg` group |
| IMDSv2 and encryption | EC2 → instance → Security / Storage | IMDSv2 `required`, volume encrypted |
| Ubuntu version | `ssh seclab-app` then `lsb_release -a` | Ubuntu 22.04 |

## Warnings
- **Do not disable SSH TCP forwarding on `seclab-vpn` yet.** The jump host needs it. You can restrict it on Day 3 once the VPN works.
- **If your IP changes,** you lose SSH to the VPN server. Update `allowed_cidr` in `terraform.tfvars` and run `terraform apply` again. Terraform works through the AWS API, so it still works.
- **Cost:** two `t3.micro` servers cost only a few cents per hour, plus a small charge for each public IPv4 address. Run `terraform destroy` when you stop for the day. Never commit `terraform.tfvars` or your `.pem` file.

## Clean up
```bash
terraform destroy
```
