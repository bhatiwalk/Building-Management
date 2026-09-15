#!/usr/bin/env bash
# Builds (or unpacks) the app and swaps it in. Safe to run again for every update.
#
#   GitHub route :  sudo bash deploy/update.sh        (run inside the git clone)
#   ZIP route    :  sudo bash deploy/update.sh        (run inside the unzipped package, next to app/)
#
# The database, auth keys and secrets are NOT in /var/www/building, so they survive.
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
  echo "Run with sudo." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"
APP_DIR=/var/www/building
STAGE=/opt/building/publish-new

rm -rf "$STAGE"
mkdir -p "$STAGE"

if [ -f "$ROOT/app/BuildingManagement.dll" ]; then
  echo "==> Using prebuilt package from $ROOT/app"
  cp -a "$ROOT/app/." "$STAGE/"
elif [ -d "$ROOT/.git" ]; then
  echo "==> Pulling latest code"
  git -C "$ROOT" fetch --all --prune
  BRANCH=$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)
  git -C "$ROOT" reset --hard "origin/$BRANCH"
  echo "==> Building (Release)"
  dotnet publish "$ROOT/BuildingManagement.csproj" -c Release -o "$STAGE" --nologo
else
  echo "Neither $ROOT/app (ZIP package) nor a git clone found at $ROOT." >&2
  exit 1
fi

# Never ship a database or dev settings into production.
rm -f "$STAGE"/*.db "$STAGE"/*.db-shm "$STAGE"/*.db-wal "$STAGE"/appsettings.Development.json
rm -rf "$STAGE/keys"

echo "==> Backing up database before switching"
bash "$SCRIPT_DIR/backup.sh" || true

echo "==> Switching to the new version"
systemctl stop building || true
mkdir -p "$APP_DIR"
find "$APP_DIR" -mindepth 1 -delete
cp -a "$STAGE/." "$APP_DIR/"
chown -R building:building "$APP_DIR"
systemctl start building

echo "==> Waiting for the app to answer"
for i in $(seq 1 30); do
  if curl -fsS -o /dev/null http://127.0.0.1:5000/Account/Login; then
    echo "App is up ✔"
    exit 0
  fi
  sleep 2
done

echo "App did not answer in 60s. Check:  sudo journalctl -u building -n 100 --no-pager" >&2
exit 1
