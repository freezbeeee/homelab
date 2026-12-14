# Sauvegardes

## Stratégie

Deux niveaux complémentaires :

1. **Local : Proxmox Backup Server (PBS)**, en VM sur le même serveur. Sauvegardes incrémentales, dédupliquées et versionnées de toutes les VM et de tous les conteneurs (hors la VM PBS elle-même).
2. **Hors site : Google Drive chiffré côté client**, pour les seules données critiques. Le Drive est une copie secondaire : le compte peut être suspendu un jour, il ne doit jamais être la seule copie.

Un seul serveur héberge à la fois les services et PBS : le niveau 2 existe pour survivre à la perte complète du serveur.

## Niveau 1 : PBS

- VM dédiée avec un disque système de 32 Go et un disque de données de 500 Go (datastore `backups`).
- Job quotidien dans Proxmox : mode snapshot, compression ZSTD, invités sélectionnés (pas la VM PBS).
- **VM media** : seul le disque système est sauvegardé. L'option *Backup* est désactivée sur le disque de médias de 8 To (la bibliothèque se retélécharge ; sa sauvegarde n'aurait pas sa place dans un datastore de 500 Go).
- La première sauvegarde complète de tous les invités occupe **32 Go** dans le datastore : PBS lit le disque entier la première fois, mais ne stocke que les blocs non vides et dédupliqués. Les suivantes ne traitent que les blocs modifiés tant que la VM reste allumée.
- Politique de rétention prévue : `keep-last 3`, `keep-daily 7`, `keep-weekly 4`, `keep-monthly 3`, avec garbage collection et vérification hebdomadaires.
- Permissions : un utilisateur et un **jeton API à privilèges séparés** ; l'utilisateur et le jeton ont chacun besoin du rôle `DatastoreBackup` sur le datastore.

## Niveau 2 : copies chiffrées vers Google Drive

Les copies passent par **rclone** avec un remote de type `crypt` par-dessus le Drive : les noms de fichiers, les noms de dossiers et les contenus sont chiffrés **avant** l'envoi. Les mots de passe de chiffrement ne sont dans aucune copie en ligne.

| Quoi | Où est lancé le script | Fréquence | Rétention sur Drive |
| --- | --- | --- | --- |
| Base et fichiers de Vaultwarden (copie cohérente SQLite) | LXC Vaultwarden | quotidienne | 30 jours |
| Archives `vzdump` des cinq conteneurs | hôte Proxmox | hebdomadaire | 45 jours |
| Configuration Docker de la VM media (`/srv/docker`, hors cache et journaux) | VM media | quotidienne | 30 jours |
| Export chiffré de la configuration du FortiGate | à la main | après chaque gros changement | tout conserver |

Les scripts de ce dépôt (`scripts/`) sont sans secret : ils référencent un remote rclone nommé `gcrypt` dont la configuration reste sur chaque machine, en `chmod 600`.

## Ce qui n'est pas sauvegardé

- Les médias du disque de 8 To (retéléchargeables).
- Les données du NAS : la décision (quels dossiers, où) reste à prendre, car le volume ne rentre pas dans le datastore PBS.

## Restauration

Principe : une sauvegarde qui n'a jamais été restaurée n'est pas une sauvegarde.

- **Depuis PBS** : restauration d'un conteneur sous un autre identifiant, sans le démarrer, avec le réseau déconnecté pour éviter un conflit d'adresse.
- **Depuis Drive, sur un autre ordinateur** : réinstaller rclone, recréer les deux remotes `gdrive` et `gcrypt` avec les mêmes réglages et les mêmes mots de passe (ou copier le fichier de configuration), récupérer les archives avec `rclone copy`, vérifier leur intégrité (`zstd -t`, `tar -tzf`), puis restaurer (`pct restore` pour les conteneurs).
- **Ordre en cas de perte totale** : Proxmox, configuration du Forti, DNS et reverse proxy (AdGuard, Caddy), VM media et sa configuration, Vaultwarden en dernier.

Ce qu'il faut conserver **hors du homelab** (papier, clé USB chiffrée) : les deux mots de passe du chiffrement rclone, l'accès au compte Google, le client OAuth, le mot de passe maître du gestionnaire de mots de passe et celui de l'export du Forti.
