#!/bin/bash
# Sauvegarde hors site des conteneurs LXC critiques (à lancer sur l'hôte Proxmox).
#
# 1. vzdump de chaque conteneur (snapshot, compression zstd) dans un dossier local
# 2. nettoyage des copies locales de plus de 7 jours
# 3. envoi chiffré vers Google Drive avec rclone (remote "gcrypt", de type crypt)
# 4. suppression sur le Drive des archives de plus de 45 jours
# 5. envoi du dossier d'exports de configuration du Forti, s'il existe
#
# Prérequis : rclone installé, remote "gcrypt" configuré (fichier ~/.config/rclone/rclone.conf
# en chmod 600, jamais versionné). Les identifiants ci-dessous sont des exemples.
#
# Cron (dimanche 04:00) : /etc/cron.d/backup-offsite
#   0 4 * * 0 root /usr/local/bin/backup-offsite.sh >> /var/log/backup-offsite.log 2>&1
set -euo pipefail

DUMPDIR=/var/backups/pve-offsite
CTS="202 203 204 240 250"   # identifiants des conteneurs à sauvegarder

mkdir -p "$DUMPDIR"
exec 9>/var/lock/backup-offsite.lock
flock -n 9 || { echo "déjà en cours"; exit 1; }

echo "=== $(date -Is) début ==="
vzdump $CTS --mode snapshot --compress zstd --dumpdir "$DUMPDIR" --quiet 1
find "$DUMPDIR" -type f -mtime +7 -delete

rclone copy "$DUMPDIR" gcrypt:proxmox-lxc/ --include "*.tar.zst" --transfers 2
rclone delete gcrypt:proxmox-lxc/ --min-age 45d

if [ -d /root/forti-backups ]; then
  rclone copy /root/forti-backups gcrypt:forti/
fi
echo "=== $(date -Is) fin ==="
