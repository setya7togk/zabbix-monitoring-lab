# Configuration Guide

Post-installation configuration steps for the Zabbix monitoring lab.

## Adding Linux Hosts

### Via Web UI

1. **Configuration → Hosts → Create Host**
2. Fill in the **Host** tab:
   - Host name: `host-01`
   - Visible name: `Ubuntu Server 01`
   - Groups: `Linux servers`
   - Agent interface: IP `10.10.1.20`, Port `10050`
3. **Templates** tab → Search and link: `Linux by Zabbix agent`
4. Click **Add**

Wait 1-2 minutes, then check **Monitoring → Hosts** — status should show green ZBX icon.

### Verify Agent Connection

```bash
# On Zabbix server — test passive check
zabbix_get -s 10.10.1.20 -p 10050 -k agent.ping
# Expected: 1

zabbix_get -s 10.10.1.20 -p 10050 -k system.hostname
# Expected: host-01
```

## Adding SNMP Devices

### On the Network Device (Cisco IOS)

```
Router> enable
Router# configure terminal
Router(config)# snmp-server community labcommunity RO
Router(config)# snmp-server host 10.10.1.10 version 2c labcommunity
Router(config)# end
Router# write memory
```

### In Zabbix Web UI

1. **Configuration → Hosts → Create Host**
2. **Host** tab:
   - Host name: `cisco-router-01`
   - Groups: `Network devices`
   - Interface: type **SNMP**, IP `10.10.1.254`, Port `161`
3. **SNMP** interface settings:
   - SNMP version: `SNMPv2`
   - SNMP community: `labcommunity`
4. **Templates** tab → Link: `Cisco IOS by SNMP`
5. Click **Add**

### Verify SNMP

```bash
snmpget -v2c -c labcommunity 10.10.1.254 sysDescr.0
snmpwalk -v2c -c labcommunity 10.10.1.254 ifDescr
```

## Configuring Triggers

### Example: High CPU Trigger

1. **Configuration → Hosts → (host) → Triggers → Create trigger**
2. Name: `High CPU utilization on {HOST.NAME}`
3. Expression:
   ```
   avg(/host-01/system.cpu.util,5m) > 80
   ```
4. Severity: `Average`
5. Click **Add**

### Built-in Template Triggers

The `Linux by Zabbix agent` template includes triggers for:
- High CPU utilization (>85% for 5 min)
- Available memory < 20%
- Filesystem usage > 80%
- Host unreachable
- Agent not available

## Configuring Email Alerts

1. **Administration → Media Types → Email**
2. Fill in SMTP settings:
   - SMTP server: your mail server
   - SMTP helo: your domain
   - SMTP email: `zabbix@yourdomain.com`
3. **Administration → Users → Admin → Media**
4. Add email address and select severities

### Create Action

1. **Configuration → Actions → Trigger Actions → Create action**
2. Name: `Notify Admin on Failure`
3. **Conditions**: Trigger severity ≥ Average
4. **Operations**: Send message → Admin → Email
5. **Recovery operations**: Send recovery message
6. Click **Add**

## User Management

### Create Read-Only User for Monitoring

1. **Administration → User groups → Create user group**
   - Name: `Monitoring Viewers`
   - Permissions: Read on all host groups

2. **Administration → Users → Create user**
   - Username: `viewer`
   - Password: set securely
   - Groups: `Monitoring Viewers`
   - Role: `User role`

## Useful Zabbix CLI Commands

```bash
# Check server status
sudo zabbix_server -R config_cache_reload

# Test specific item on agent
zabbix_get -s 10.10.1.20 -p 10050 -k vm.memory.size[available]

# Tail server log
sudo tail -f /var/log/zabbix/zabbix_server.log

# Check agent log
sudo tail -f /var/log/zabbix/zabbix_agent2.log
```
