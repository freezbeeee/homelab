#!/bin/bash
# Sauvegarde chiffrée de Vaultwarden (à lancer en root dans le LXC Vaultwarden).
#
# - copie COHÉRENTE de la base SQLite avec `sqlite3 .backup` (jamais un simple cp pendant l'écriture)
# - ajoute les clés, la configuration, les pièces jointes et les Sends
# - archive, puis envoi chiffré vers Google Drive (remote rclone "gcrypt", de type crypt)
# - rétention : 14 jours en local, 30 jours sur le Drive
#
# Prérequis : paquet sqlite3, rclone configuré (rclone.conf en chmod 600, jamais versionné).
# Cron (tous les jours à 03:30) : /etc/cron.d/vaultwarden-backup
#   30 3 * * * root /usr/local/bin/backup-vaultwarden.sh >> /var/log/vaultwarden-backup.log 2>&1
set -euo pipefail
SRC=/srv/vaultwarden/data
OUT=/var/backups/vaultwarden
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
mkdir -p "$OUT"

sqlite3 "$SRC/db.sqlite3" ".backup '$STAGE/db.sqlite3'"
for f in rsa_key.pem rsa_key.pub.pem config.json attachments sends; do
  [ -e "$SRC/$f" ] && cp -a "$SRC/$f" "$STAGE/"
done

FILE="$OUT/vaultwarden-$(date +%F).tar.gz"
tar -czf "$FILE" -C "$STAGE" .
rclone copy "$FILE" gcrypt:vaultwarden/

find "$OUT" -name 'vaultwarden-*.tar.gz' -mtime +14 -delete
rclone delete gcrypt:vaultwarden/ --min-age 30d
