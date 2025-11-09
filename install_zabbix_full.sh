#!/bin/bash
# ============================================================
#  NanoSys Zabbix Auto Installer v1.0
#  Author: Mehdi Dehghan Kiadehi (NanoSys)
#  Target: Ubuntu Server 22.04 LTS
#  Purpose: Full update + Zabbix 7.0 LTS setup + firewall config
# ============================================================

DB_PASS="Bravo5030"
TIMEZONE="Asia/Tehran"

echo "=== Step 1: Updating Ubuntu system ==="
apt update -y && apt upgrade -y && apt dist-upgrade -y
apt install -y wget curl vim net-tools unzip lsb-release gnupg software-properties-common ufw

echo "=== Step 2: Adding Zabbix repository ==="
wget https://repo.zabbix.com/zabbix/7.0/ubuntu/pool/main/z/zabbix-release/zabbix-release_7.0-2+ubuntu22.04_all.deb
dpkg -i zabbix-release_7.0-2+ubuntu22.04_all.deb
apt update -y

echo "=== Step 3: Installing Zabbix, MariaDB, Apache, PHP ==="
apt install -y zabbix-server-mysql zabbix-frontend-php zabbix-sql-scripts zabbix-apache-conf zabbix-agent mariadb-server

echo "=== Step 4: Configuring MariaDB ==="
systemctl enable mariadb --now
mysql -e "CREATE DATABASE zabbix CHARACTER SET utf8mb4 COLLATE utf8mb4_bin;"
mysql -e "CREATE USER 'zabbix'@'localhost' IDENTIFIED BY '${DB_PASS}';"
mysql -e "GRANT ALL PRIVILEGES ON zabbix.* TO 'zabbix'@'localhost';"
mysql -e "FLUSH PRIVILEGES;"

echo "=== Step 5: Importing Zabbix schema ==="
zcat /usr/share/zabbix-sql-scripts/mysql/server.sql.gz | mysql -uzabbix -p${DB_PASS} zabbix

echo "=== Step 6: Configuring Zabbix server ==="
sed -i "s/^# DBPassword=.*/DBPassword=${DB_PASS}/" /etc/zabbix/zabbix_server.conf

echo "=== Step 7: Setting timezone ==="
PHP_VERSION=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')
sed -i "s~;date.timezone =.*~date.timezone = ${TIMEZONE}~" /etc/php/${PHP_VERSION}/apache2/php.ini
timedatectl set-timezone ${TIMEZONE}

echo "=== Step 8: Restarting services ==="
systemctl restart zabbix-server zabbix-agent apache2 mariadb
systemctl enable zabbix-server zabbix-agent apache2 mariadb

echo "=== Step 9: Configuring firewall ==="
ufw allow 22/tcp
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 10050/tcp
ufw allow 10051/tcp
ufw --force enable

echo "=== Step 10: Installation completed ==="
IP=$(hostname -I | awk '{print $1}')
echo "==============================================="
echo "✅ Zabbix 7.0 LTS installed successfully!"
echo "🌐 Access via:  http://${IP}/zabbix"
echo "👤 DB user: zabbix"
echo "🔑 DB pass: ${DB_PASS}"
echo "🕒 Timezone: ${TIMEZONE}"
echo "==============================================="
