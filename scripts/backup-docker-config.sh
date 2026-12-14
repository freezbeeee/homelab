#!/bin/bash
# Sauvegarde de la configuration Docker de la VM media (à lancer en root sur la VM).
#
# Archive /srv/docker (fichiers compose, .env, configuration et bases des applications),
# hors cache, transcodages et journaux, puis envoie l'archive chiffrée vers Google Drive
# avec rclone (remote "gcrypt", de type crypt). Les données (médias) ne sont pas incluses.
#
# L'archive contient le fichier .env (clé du VPN) : le dossier local est en chmod 700 (umask 077)
# et l'envoi est chiffré avant de quitter la machine.
#
# Cron (tous les jours à 03:20) : /etc/cron.d/backup-docker-config
#   20 3 * * * root /usr/local/bin/backup-docker-config.sh >> /var/log/backup-docker-config.log 2>&1
set -euo pipefail
umask 077

OUT=/var/backups/docker-config
mkdir -p "$OUT"
exec 9>/var/lock/backup-docker-config.lock
flock -n 9 || exit 1

# tar renvoie 1 si un fichier change pendant la lecture (une base qui bouge) : ce n'est pas une erreur ici.
# Les sockets sont ignorés avec un simple avertissement.
tar --exclude='*/cache/*' --exclude='*/transcodes/*' \
    --exclude='*/log/*' --exclude='*/logs/*' \
    -czf "$OUT/docker-config-$(date +%F).tar.gz" -C / srv/docker || [ $? -eq 1 ]

find "$OUT" -type f -mtime +14 -delete
rclone copy "$OUT" gcrypt:media-config/ --include "docker-config-*.tar.gz"
rclone delete gcrypt:media-config/ --min-age 30d
