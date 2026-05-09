# Zabbix Templates

This directory contains exported Zabbix templates in XML format.

## How to Import

1. Log in to Zabbix Web UI
2. Go to **Configuration → Templates**
3. Click **Import** (top right)
4. Select the `.xml` file
5. Review the import preview and confirm

## Templates in This Lab

| File | Description |
|---|---|
| `linux-server-template.xml` | Custom Linux host template with CPU, memory, disk, and network checks |
| `cisco-snmp-template.xml` | SNMP v2c template for Cisco IOS routers and switches |

## Notes

- Built-in Zabbix templates (`Linux by Zabbix agent`, `Cisco IOS by SNMP`) are used by default.
- Custom templates here extend those with lab-specific items and triggers.
- Export your own templates from: **Configuration → Templates → (select) → Export**
