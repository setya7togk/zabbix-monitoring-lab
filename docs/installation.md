# Installation Guide

Full step-by-step installation of Zabbix 6.4 LTS on Ubuntu 22.04.

## System Preparation

```bash
# Update system
sudo apt update && sudo apt upgrade -y

# Set hostname (on Zabbix server VM)
sudo hostnamectl set-hostname zabbix-server

# Set static IP via netplan
sudo nano /etc/netplan/00-installer-config.yaml
```

```yaml
network:
  version: 2
  ethernets:
    ens18:
      addresses: [10.10.1.10/24]
      gateway4: 10.10.1.1
      nameservers:
        addresses: [8.8.8.8]
```

```bash
sudo netplan apply
```

## Manual Installation (without script)

### 1. Add Zabbix Repository

```bash
wget https://repo.zabbix.com/zabbix/6.4/ubuntu/pool/main/z/zabbix-release/zabbix-release_6.4-1+ubuntu22.04_all.deb
sudo dpkg -i zabbix-release_6.4-1+ubuntu22.04_all.deb
sudo apt update
```

### 2. Install Packages

```bash
sudo apt install -y \
  zabbix-server-mysql \
  zabbix-frontend-php \
  zabbix-nginx-conf \
  zabbix-sql-scripts \
  zabbix-agent2 \
  mysql-server \
  nginx \
  php8.1-fpm
```

### 3. Configure MySQL

```bash
sudo mysql -uroot
```

```sql
CREATE DATABASE zabbix CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;
CREATE USER 'zabbix'@'localhost' IDENTIFIED BY 'your_secure_password';
GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';
SET GLOBAL log_bin_trust_function_creators = 1;
FLUSH PRIVILEGES;
QUIT;
```

### 4. Import Schema

```bash
zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | \
  mysql --default-character-set=utf8mb4 -uzabbix -p zabbix

# Disable the trust setting after import
sudo mysql -uroot -e "SET GLOBAL log_bin_trust_function_creators = 0;"
```

### 5. Configure Zabbix Server

Edit `/etc/zabbix/zabbix_server.conf`:

```
DBPassword=your_secure_password
```

### 6. Configure Nginx and PHP

Edit `/etc/zabbix/nginx.conf`:
```
listen 80;
server_name _;
```

Edit `/etc/zabbix/php-fpm.conf`:
```
php_value[date.timezone] = Asia/Jakarta
```

### 7. Start Services

```bash
sudo systemctl enable --now zabbix-server zabbix-agent2 nginx php8.1-fpm mysql
```

### 8. Complete Frontend Setup

Open browser → `http://10.10.1.10/zabbix`

Follow the web installer:
1. Check prerequisites (all green)
2. Configure DB connection (host: localhost, db: zabbix, user: zabbix)
3. Set server details and timezone
4. Review and finish

Login: **Admin** / **zabbix** — change password immediately.
