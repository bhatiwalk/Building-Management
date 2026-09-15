#!/usr/bin/env bash
# One-time server setup for Ubuntu 22.04 / 24.04.
#
#   sudo bash deploy/setup-server.sh <domain-or-ip> <admin-email>
#   e.g. sudo bash deploy/setup-server.sh sadguru.example.com owner@sadguru.in
#
# Installs .NET + Nginx, creates the service user and folders, writes the secrets
# file (with a generated Admin password), installs systemd + Nginx + nightly backup,
# then deploys the app via update.sh.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run with sudo." >&2
  exit 1
fi

DOMAIN="${1:-}"
ADMIN_EMAIL="${2:-}"
if [ -z "$DOMAIN" ] || [ -z "$ADMIN_EMAIL" ]; then
  echo "Usage: sudo bash deploy/setup-server.sh <domain-or-ip> <admin-email>" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"

echo "==> Installing packages"
apt-get update
apt-get install -y nginx sqlite3 curl unzip git openssl certbot python3-certbot-nginx
if [ -f "$ROOT/app/BuildingManagement.dll" ]; then
  apt-get install -y aspnetcore-runtime-8.0      # prebuilt ZIP: runtime is enough
else
  apt-get install -y dotnet-sdk-8.0              # GitHub route: build on the server
fi

echo "==> Service user and folders"
id building &>/dev/null || useradd --system --home-dir /var/lib/building --shell /usr/sbin/nologin building
mkdir -p /opt/building /var/www/building /var/lib/building/keys /var/backups/building /etc/building
chown -R building:building /var/lib/building /var/www/building
chmod 750 /var/lib/building

echo "==> Secrets file"
if [ ! -f /etc/building/building.env ]; then
  # 16 random letters/digits + a fixed tail that always meets the password rules.
  ADMIN_PASSWORD="$(openssl rand -base64 24 | tr -dc 'A-Za-z0-9' | cut -c1-16)Ab1@"
  cat > /etc/building/building.env <<EOF
ASPNETCORE_ENVIRONMENT=Production
ASPNETCORE_URLS=http://127.0.0.1:5000
ConnectionStrings__DefaultConnection=Data Source=/var/lib/building/buildingmanagement.db
DataProtection__KeyPath=/var/lib/building/keys
Seed__DemoData=false
Seed__AdminEmail=$ADMIN_EMAIL
Seed__AdminPassword=$ADMIN_PASSWORD
EOF
  chmod 600 /etc/building/building.env
  NEW_PASSWORD=1
else
  echo "    /etc/building/building.env already exists — left unchanged."
  NEW_PASSWORD=0
fi

echo "==> systemd service"
install -m 644 "$SCRIPT_DIR/building.service" /etc/systemd/system/building.service
systemctl daemon-reload
systemctl enable building

echo "==> Nginx"
sed "s/__DOMAIN__/$DOMAIN/g" "$SCRIPT_DIR/nginx-building.conf" > /etc/nginx/sites-available/building
ln -sf /etc/nginx/sites-available/building /etc/nginx/sites-enabled/building
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl reload nginx

echo "==> Nightly backup (02:00)"
install -m 755 "$SCRIPT_DIR/backup.sh" /opt/building/backup.sh
echo "0 2 * * * root /opt/building/backup.sh >> /var/log/building-backup.log 2>&1" > /etc/cron.d/building-backup
chmod 644 /etc/cron.d/building-backup

echo "==> Deploying the app"
bash "$SCRIPT_DIR/update.sh"

echo
echo "============================================================"
echo " Setup complete"
echo "   Site       : http://$DOMAIN"
echo "   Admin login: $ADMIN_EMAIL"
if [ "$NEW_PASSWORD" = "1" ]; then
  echo "   Password   : $ADMIN_PASSWORD"
  echo "   (also stored in /etc/building/building.env — save it now)"
fi
echo
echo " Next:"
echo "   HTTPS   : sudo certbot --nginx -d $DOMAIN"
echo "   Logs    : sudo journalctl -u building -f"
echo "   Update  : sudo bash $SCRIPT_DIR/update.sh"
echo "============================================================"
