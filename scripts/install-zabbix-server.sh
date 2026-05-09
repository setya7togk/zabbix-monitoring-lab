#!/bin/bash
# Zabbix 6.4 LTS Server Installation Script
# Target OS: Ubuntu 22.04 LTS
# Usage: sudo ./install-zabbix-server.sh

set -e

ZABBIX_VERSION="6.4"
DB_NAME="zabbix"
DB_USER="zabbix"
DB_PASS="zabbix_lab_pass"   # Change before use
ZABBIX_WEB_PASS="ZabbixAdmin@123"

echo "======================================"
echo " Zabbix ${ZABBIX_VERSION} Server Setup"
echo "======================================"

# 1. Install Zabbix repository
echo "[1/8] Adding Zabbix repository..."
wget -q https://repo.zabbix.com/zabbix/${ZABBIX_VERSION}/ubuntu/pool/main/z/zabbix-release/zabbix-release_${ZABBIX_VERSION}-2+ubuntu22.04_all.deb
dpkg -i zabbix-release_${ZABBIX_VERSION}-2+ubuntu22.04_all.deb
apt update -qq

# 2. Install packages
echo "[2/8] Installing Zabbix server, frontend, and agent..."
apt install -y \
  zabbix-server-mysql \
  zabbix-frontend-php \
  zabbix-nginx-conf \
  zabbix-sql-scripts \
  zabbix-agent2 \
  mysql-server \
  nginx \
  php8.1-fpm

# 3. Configure MySQL
echo "[3/8] Configuring MySQL database..."
mysql -uroot <<EOF
CREATE DATABASE IF NOT EXISTS ${DB_NAME} CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER IF NOT EXISTS '${DB_USER}'@'localhost' IDENTIFIED BY '${DB_PASS}';
GRANT ALL PRIVILEGES ON ${DB_NAME}.* TO '${DB_USER}'@'localhost';
SET GLOBAL log_bin_trust_function_creators = 1;
FLUSH PRIVILEGES;
EOF

# 4. Import Zabbix schema
echo "[4/8] Importing database schema (this may take a minute)..."
zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | \
  mysql --default-character-set=utf8mb4 -u${DB_USER} -p${DB_PASS} ${DB_NAME}

mysql -uroot -e "SET GLOBAL log_bin_trust_function_creators = 0;"

# 5. Configure Zabbix server
echo "[5/8] Configuring Zabbix server..."
sed -i "s/# DBPassword=/DBPassword=${DB_PASS}/" /etc/zabbix/zabbix_server.conf
sed -i "s/DBName=zabbix/DBName=${DB_NAME}/" /etc/zabbix/zabbix_server.conf
sed -i "s/DBUser=zabbix/DBUser=${DB_USER}/" /etc/zabbix/zabbix_server.conf

# Copy custom server config if present
if [ -f "../configs/zabbix/zabbix_server.conf" ]; then
  echo "  -> Applying custom zabbix_server.conf overrides..."
  # Only apply non-default settings
fi

# 6. Configure Nginx
echo "[6/8] Configuring Nginx..."
sed -i 's/#        listen          8080;/        listen          80;/' /etc/zabbix/nginx.conf
sed -i 's/#        server_name     example.com;/        server_name     _;/' /etc/zabbix/nginx.conf

if [ -f "../configs/nginx/zabbix.conf" ]; then
  cp ../configs/nginx/zabbix.conf /etc/zabbix/nginx.conf
fi

# Remove default Nginx site
rm -f /etc/nginx/sites-enabled/default

# 7. Configure PHP timezone
echo "[7/8] Setting PHP timezone..."
sed -i 's/# php_value\[date.timezone\].*/php_value[date.timezone] = Asia\/Jakarta/' \
  /etc/zabbix/php-fpm.conf

# 8. Enable and start services
echo "[8/8] Enabling and starting services..."
systemctl enable --now zabbix-server zabbix-agent2 nginx php8.1-fpm mysql
systemctl restart zabbix-server zabbix-agent2 nginx php8.1-fpm

echo ""
echo "======================================"
echo " Installation complete!"
echo "======================================"
echo " Web UI:    http://$(hostname -I | awk '{print $1}')/zabbix"
echo " Username:  Admin"
echo " Password:  zabbix (change immediately)"
echo ""
echo " IMPORTANT: Change default credentials before use!"
echo "======================================"
