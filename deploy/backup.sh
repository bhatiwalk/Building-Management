#!/usr/bin/env bash
# Daily SQLite backup. Installed to cron by setup-server.sh (02:00 every night).
# Uses sqlite3 ".backup" so the copy is consistent even while the app is writing.
set -euo pipefail

DB=/var/lib/building/buildingmanagement.db
DEST=/var/backups/building
KEEP_DAYS=30

mkdir -p "$DEST"

if [ ! -f "$DB" ]; then
  echo "No database at $DB yet — nothing to back up."
  exit 0
fi

STAMP=$(date +%F-%H%M)
sqlite3 "$DB" ".backup '$DEST/bm-$STAMP.db'"
gzip -f "$DEST/bm-$STAMP.db"

# Keep the last KEEP_DAYS days of backups.
find "$DEST" -name 'bm-*.db.gz' -mtime +"$KEEP_DAYS" -delete

echo "Backup written: $DEST/bm-$STAMP.db.gz"
