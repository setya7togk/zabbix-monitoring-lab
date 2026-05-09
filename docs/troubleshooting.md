# Troubleshooting Guide

Common issues encountered during lab setup and how to resolve them.

## Zabbix Server

### Server fails to start

```bash
sudo systemctl status zabbix-server
sudo tail -50 /var/log/zabbix/zabbix_server.log
```

**Common causes:**

| Error in log | Cause | Fix |
|---|---|---|
| `Cannot connect to database` | Wrong DB credentials | Check `DBPassword` in `zabbix_server.conf` |
| `Access denied for user 'zabbix'` | MySQL user not granted | Re-run `GRANT ALL PRIVILEGES` |
| `Address already in use` | Port 10051 conflict | `sudo ss -tlnp | grep 10051` |
| `cannot open log file` | Wrong log path/permission | `sudo chown zabbix:zabbix /var/log/zabbix` |

---

### Frontend shows "Cannot connect to the database"

Check PHP-FPM is running:

```bash
sudo systemctl status php8.1-fpm
sudo systemctl restart php8.1-fpm
```

Verify DB credentials match in Zabbix UI setup (or `zabbix.conf.php`):

```bash
cat /etc/zabbix/web/zabbix.conf.php | grep DB
```

---

### Nginx returns 502 Bad Gateway

PHP-FPM socket mismatch. Check:

```bash
# What socket PHP-FPM uses
grep "listen" /etc/php/8.1/fpm/pool.d/www.conf

# What Nginx expects
grep "fastcgi_pass" /etc/zabbix/nginx.conf
```

Both should point to the same socket path (usually `/run/php/php8.1-fpm.sock`).

---

## Zabbix Agent

### Host shows red ZBX icon (agent unreachable)

```bash
# On monitored host — check agent status
sudo systemctl status zabbix-agent2

# Check if port is listening
sudo ss -tlnp | grep 10050

# Test from Zabbix server
zabbix_get -s 10.10.1.20 -p 10050 -k agent.ping
```

**Firewall check on monitored host:**

```bash
sudo ufw allow from 10.10.1.10 to any port 10050
sudo ufw allow from 10.10.1.10 to any port 10051
```

**Verify agent config:**

```bash
grep "^Server" /etc/zabbix/zabbix_agent2.conf
grep "^Hostname" /etc/zabbix/zabbix_agent2.conf
```

`Hostname` must exactly match the **Host name** set in Zabbix Web UI.

---

### Active checks not working

Active checks (agent initiates connection) require:

1. `ServerActive=10.10.1.10` in agent config
2. Port `10051` open on the Zabbix server
3. `Hostname` in agent config matches Zabbix UI

```bash
# Check port 10051 on server
sudo ufw allow 10051/tcp
sudo ss -tlnp | grep 10051
```

---

## SNMP Monitoring

### SNMP host shows "No data" or items unsupported

```bash
# Test from Zabbix server
snmpget -v2c -c labcommunity 10.10.1.254 sysDescr.0
```

- **Timeout/no response:** Check Cisco SNMP config and firewall (UDP 161)
- **Wrong community:** Community string must match exactly (case-sensitive)
- **SNMP version mismatch:** Ensure SNMPv2c is set both on device and Zabbix host

**On Cisco device, verify:**

```
show snmp
show running-config | include snmp
```

---

### snmpwalk not installed

```bash
sudo apt install -y snmp snmp-mibs-downloader
sudo download-mibs
```

---

## MySQL / Database

### MySQL won't start

```bash
sudo systemctl status mysql
sudo journalctl -u mysql -n 50
```

Common fix — disk full or InnoDB corruption:

```bash
df -h    # check disk space
sudo mysqlcheck --all-databases -u root -p
```

### Slow Zabbix queries

Ensure `log_bin_trust_function_creators` is disabled post-import:

```sql
SET GLOBAL log_bin_trust_function_creators = 0;
```

Add MySQL slow query log for diagnosis:

```sql
SET GLOBAL slow_query_log = 'ON';
SET GLOBAL long_query_time = 2;
SET GLOBAL slow_query_log_file = '/var/log/mysql/slow.log';
```

---

## Docker Deployment

### Containers exit immediately

```bash
docker compose logs zabbix-server
docker compose logs zabbix-db
```

Most common cause: DB not ready when server starts. Add health check or increase restart delay.

### Cannot access web UI on port 8080

```bash
docker compose ps
docker inspect zabbix-web | grep -i port
```

Ensure port 8080 is not in use by another service: `sudo ss -tlnp | grep 8080`
