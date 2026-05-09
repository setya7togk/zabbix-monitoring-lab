# Zabbix Monitoring Lab

![Zabbix](https://img.shields.io/badge/Zabbix-6.4_LTS-CC0000?style=flat-square&logo=zabbix&logoColor=white)
![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04_LTS-E95420?style=flat-square&logo=ubuntu&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=flat-square&logo=mysql&logoColor=white)
![Nginx](https://img.shields.io/badge/Nginx-1.18-009639?style=flat-square&logo=nginx&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=flat-square&logo=docker&logoColor=white)
![Status](https://img.shields.io/badge/Status-Active-brightgreen?style=flat-square)

A hands-on infrastructure monitoring lab built on Zabbix 6.4 LTS. This repository documents the full setup of a centralized monitoring system covering Linux servers, SNMP-enabled network devices, and custom alerting — deployed on a self-managed virtualization environment using Proxmox VE.

---

## Table of Contents

- [Overview](#overview)
- [Objectives](#objectives)
- [Technologies Used](#technologies-used)
- [Lab Topology](#lab-topology)
- [Prerequisites](#prerequisites)
- [Deployment Steps](#deployment-steps)
- [Configuration](#configuration)
- [Troubleshooting Notes](#troubleshooting-notes)
- [Screenshots](#screenshots)
- [Future Improvements](#future-improvements)

---

## Overview

This lab simulates a basic enterprise monitoring environment where a central Zabbix server collects metrics from multiple monitored hosts. It covers:

- Host and service availability monitoring
- SNMP polling from simulated network devices (Cisco IOS via PNETLab)
- Active and passive Zabbix agent deployment
- Custom trigger thresholds and alert rules
- Email notification configuration

The environment runs entirely on Proxmox VE with Ubuntu 22.04 LTS virtual machines.

---

## Objectives

- Deploy a production-grade Zabbix server with MySQL backend and Nginx frontend
- Monitor Linux VMs using Zabbix active and passive agents
- Integrate SNMP v2c monitoring for Cisco router and switch simulation
- Configure meaningful alert triggers (CPU, disk, memory, interface status)
- Understand the full data flow: agent → server → database → frontend
- Document the process for reproducibility

---

## Technologies Used

| Component      | Version   | Purpose                              |
| -------------- | --------- | ------------------------------------ |
| Zabbix Server  | 6.4 LTS   | Central monitoring server            |
| Zabbix Agent 2 | 6.4 LTS   | Host-level metrics collection        |
| Ubuntu Server  | 22.04 LTS | OS for all VMs                       |
| MySQL          | 8.0       | Zabbix backend database              |
| Nginx          | 1.18      | Web frontend proxy                   |
| PHP            | 8.1       | Zabbix UI runtime                    |
| Proxmox VE     | 8.x       | Hypervisor for all VMs               |
| PNETLab        | Latest    | Network device simulation            |
| Docker Compose | v2        | Alternative containerized deployment |
| SNMP           | v2c       | Network device polling               |

---

## Lab Topology

```
+--------------------------------------------------+
|                  Proxmox VE Host                 |
|                                                  |
|  +------------------+   +--------------------+  |
|  |   Zabbix Server  |   |   Monitored Host   |  |
|  |  Ubuntu 22.04    |   |   Ubuntu 22.04     |  |
|  |  IP: 10.10.1.10  |   |   IP: 10.10.1.20   |  |
|  |                  |   |  [Zabbix Agent 2]  |  |
|  |  - Zabbix 6.4    |   +--------------------+  |
|  |  - MySQL 8.0     |                           |
|  |  - Nginx         |   +--------------------+  |
|  |  - PHP 8.1       |   |   Monitored Host   |  |
|  +--------+---------+   |   Ubuntu 22.04     |  |
|           |             |   IP: 10.10.1.21   |  |
|           |             |  [Zabbix Agent 2]  |  |
|    [Management LAN]     +--------------------+  |
|       10.10.1.0/24                              |
|                                                  |
+---------------------------+----------------------+
                            |
                    +-------+--------+
                    |   PNETLab VM   |
                    |  Cisco IOS     |
                    |  (SNMP v2c)    |
                    |  10.10.1.254   |
                    +----------------+

Access:
  Zabbix Web UI  → http://10.10.1.10/zabbix
  Default login  → Admin / zabbix (change immediately)
```

**Network:**

- Management LAN: `10.10.1.0/24`
- All VMs on VMbr0 (Proxmox bridge)
- SNMP community string: `labcommunity` (change in production)

---

## Prerequisites

Before starting, ensure the following:

- Proxmox VE 8.x installed and accessible
- At least 4 GB RAM and 2 vCPUs available for Zabbix Server VM
- Ubuntu 22.04 LTS ISO downloaded
- Internet access from VMs (for package installation)
- Basic knowledge of Linux CLI and networking concepts

**VM Specifications:**

| VM            | CPU    | RAM  | Disk  | IP         |
| ------------- | ------ | ---- | ----- | ---------- |
| zabbix-server | 2 vCPU | 2 GB | 20 GB | 10.10.1.10 |
| host-01       | 1 vCPU | 1 GB | 10 GB | 10.10.1.20 |
| host-02       | 1 vCPU | 1 GB | 10 GB | 10.10.1.21 |

---

## Deployment Steps

### Step 1 — Prepare the VMs

Create Ubuntu 22.04 VMs in Proxmox. After first boot, set static IPs:

```bash
# /etc/netplan/00-installer-config.yaml
network:
  version: 2
  ethernets:
    ens18:
      addresses: [10.10.1.10/24]
      gateway4: 10.10.1.1
      nameservers:
        addresses: [8.8.8.8, 1.1.1.1]
```

```bash
sudo netplan apply
```

### Step 2 — Install Zabbix Server

Run the automated install script:

```bash
chmod +x scripts/install-zabbix-server.sh
sudo ./scripts/install-zabbix-server.sh
```

This script handles:

- Adding the official Zabbix 6.4 repository
- Installing `zabbix-server-mysql`, `zabbix-frontend-php`, `zabbix-nginx-conf`, `zabbix-agent2`
- Creating and importing the Zabbix MySQL database schema
- Enabling and starting all required services

### Step 3 — Access the Web Frontend

```
URL:       http://10.10.1.10/zabbix
Username:  Admin
Password:  zabbix
```

> **Change the default password immediately after first login.**
> Go to: User Settings → Profile → Change Password

### Step 4 — Install Zabbix Agent on Monitored Hosts

On each monitored VM (`host-01`, `host-02`):

```bash
chmod +x scripts/install-zabbix-agent.sh
sudo ./scripts/install-zabbix-agent.sh
```

The agent will connect back to `10.10.1.10` (Zabbix Server).

### Step 5 — Add Hosts in Zabbix Web UI

1. Navigate to: **Configuration → Hosts → Create Host**
2. Fill in:
   - **Host name:** `host-01`
   - **Visible name:** `Ubuntu Server 01`
   - **Groups:** Linux servers
   - **Agent interface:** IP `10.10.1.20`, Port `10050`
3. Under **Templates**, link: `Linux by Zabbix agent`
4. Click **Add**

Repeat for `host-02`.

### Step 6 — Configure SNMP Monitoring

Enable SNMP on the Cisco device (via PNETLab):

```
Router(config)# snmp-server community labcommunity RO
Router(config)# snmp-server host 10.10.1.10 labcommunity
```

Then add the device in Zabbix:

1. **Configuration → Hosts → Create Host**
2. Set interface type to **SNMP**
3. Link template: `Cisco IOS by SNMP`
4. Set SNMP community: `labcommunity`

### Step 7 — Configure Alerts

1. Go to: **Configuration → Actions → Trigger Actions**
2. Create a new action with:
   - **Condition:** Trigger severity ≥ Average
   - **Operation:** Send message to Admin (email)
3. Configure media type under: **Administration → Media Types → Email**

---

## Configuration

Key configuration files used in this lab are in the `configs/` directory:

| File                                  | Purpose                                 |
| ------------------------------------- | --------------------------------------- |
| `configs/zabbix/zabbix_server.conf` | Server-side settings (DB, log, cache)   |
| `configs/zabbix/zabbix_agentd.conf` | Agent configuration for monitored hosts |
| `configs/nginx/zabbix.conf`         | Nginx server block for Zabbix frontend  |
| `configs/zabbix/templates/`         | Exported Zabbix templates in XML format |

### Alternative: Docker Compose Deployment

For a quick lab environment without full VM setup:

```bash
cd docker/
docker compose up -d
```

Access: `http://localhost:8080` — credentials: `Admin` / `zabbix`

> Note: Docker deployment is for testing only. Not recommended for production or full SNMP lab scenarios.

---

## Troubleshooting Notes

### Zabbix server not starting

```bash
# Check service status
sudo systemctl status zabbix-server

# Check logs
sudo tail -f /var/log/zabbix/zabbix_server.log
```

Common cause: MySQL credentials mismatch in `/etc/zabbix/zabbix_server.conf`.

---

### Host showing "ZBX" icon as red (unreachable)

```bash
# On the monitored host, verify agent is running
sudo systemctl status zabbix-agent2

# Check agent can reach the server
telnet 10.10.1.10 10051

# On the server, check firewall
sudo ufw status
sudo ufw allow 10050/tcp
sudo ufw allow 10051/tcp
```

---

### SNMP host shows "No data"

```bash
# Test SNMP connectivity from Zabbix server
snmpwalk -v2c -c labcommunity 10.10.1.254

# If not installed
sudo apt install snmp snmp-mibs-downloader -y
```

Verify community string matches exactly on both the device and Zabbix host config.

---

### Frontend shows blank page or PHP error

```bash
# Check PHP-FPM
sudo systemctl status php8.1-fpm

# Check Nginx error log
sudo tail -f /var/log/nginx/error.log

# Verify timezone is set in PHP config
grep date.timezone /etc/zabbix/php-fpm.conf
```

---

### Database import fails during setup

```bash
# Check MySQL is running
sudo systemctl status mysql

# Manual import
zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | \
  mysql --default-character-set=utf8mb4 -uzabbix -p zabbix
```

---

## Screenshots

> Screenshots are taken after full deployment. Add your own under `screenshots/`.

| Screenshot                          | Description                              |
| ----------------------------------- | ---------------------------------------- |
| `screenshots/01-dashboard.png`    | Zabbix main dashboard with host overview |
| `screenshots/02-host-list.png`    | All monitored hosts and their status     |
| `screenshots/03-triggers.png`     | Active trigger list with severity levels |
| `screenshots/04-snmp-host.png`    | SNMP-monitored Cisco device graphs       |
| `screenshots/05-alert-email.png`  | Sample email alert notification          |
| `screenshots/06-linux-graphs.png` | CPU, memory, disk graphs for host-01     |

---

## Future Improvements

- [ ] Add Grafana integration for custom dashboards (Zabbix as datasource)
- [ ] Deploy Zabbix Proxy for distributed monitoring simulation
- [ ] Implement SNMP Trap receiver for event-based alerting
- [ ] Add Windows agent monitoring (Active Directory / SMB shares)
- [ ] Configure auto-registration rules for dynamic host discovery
- [ ] Integrate with Slack or Telegram for alert notifications
- [ ] Add Ansible playbook for fully automated multi-host deployment
- [ ] Export all templates and import scripts for reproducibility

---

## Author

**Yoga Prasetya**
Infrastructure & Network Engineering Enthusiast
[GitHub](https://github.com/setya7togk) · [LinkedIn](https://www.linkedin.com/in/yoga-prasetya7731/) · [tkjlab.com](https://tkjlab.com)

---

> This lab is built for learning purposes and reflects real-world infrastructure monitoring patterns.
> Configuration values (IPs, community strings, passwords) are for lab use only — always harden before any production deployment.
