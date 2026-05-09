#!/bin/bash
# SNMP Tools Setup Script for Zabbix Server
# Installs snmpwalk, snmpget for testing SNMP connectivity
# Usage: sudo ./snmp-setup.sh

set -e

SNMP_COMMUNITY="${1:-labcommunity}"
DEVICE_IP="${2:-10.10.1.254}"

echo "======================================"
echo " SNMP Tools Setup"
echo "======================================"

# 1. Install SNMP utilities
echo "[1/3] Installing SNMP tools..."
apt update -qq
apt install -y snmp snmp-mibs-downloader

# 2. Enable MIBs
echo "[2/3] Enabling SNMP MIBs..."
sed -i 's/^mibs :$/# mibs :/' /etc/snmp/snmp.conf
download-mibs 2>/dev/null || echo "  Warning: Some MIBs could not be downloaded (may require vendor packages)"

# 3. Test connectivity
echo "[3/3] Testing SNMP connectivity to ${DEVICE_IP}..."
echo ""

if snmpget -v2c -c "${SNMP_COMMUNITY}" "${DEVICE_IP}" sysDescr.0 2>/dev/null; then
  echo ""
  echo "[OK] SNMP connectivity confirmed."
  echo "     Device:    ${DEVICE_IP}"
  echo "     Community: ${SNMP_COMMUNITY}"
else
  echo ""
  echo "[WARN] Could not reach ${DEVICE_IP} via SNMP."
  echo "       Verify:"
  echo "       1. Device IP is correct"
  echo "       2. Community string matches"
  echo "       3. SNMP is enabled on the device"
  echo "       4. No firewall blocking UDP/161"
fi

echo ""
echo "======================================"
echo " Useful SNMP commands:"
echo ""
echo "  # Walk all OIDs on a device"
echo "  snmpwalk -v2c -c ${SNMP_COMMUNITY} ${DEVICE_IP}"
echo ""
echo "  # Get system description"
echo "  snmpget -v2c -c ${SNMP_COMMUNITY} ${DEVICE_IP} sysDescr.0"
echo ""
echo "  # Walk interface table"
echo "  snmpwalk -v2c -c ${SNMP_COMMUNITY} ${DEVICE_IP} ifDescr"
echo "======================================"
