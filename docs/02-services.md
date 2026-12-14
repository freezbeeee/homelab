# Services

| Service | Support | Adresse | Statut | Remarques |
| --- | --- | --- | --- | --- |
| AdGuard Home | LXC | `10.42.20.2` | en place | DNS du réseau, amont `1.1.1.1` |
| Caddy | LXC | `10.42.20.3` | en place | `*.lan`, autorité interne, publication du certificat racine sur `ca.lan` |
| Tailscale | LXC | `10.42.20.4` | en place | routeur de sous-réseau, exit node, DNS fractionné |
| VM Docker « media » | VM | `10.42.20.30` | en place | Jellyfin, Sonarr, Radarr, Prowlarr, Seerr, qBittorrent derrière gluetun (VPN) |
| Vaultwarden | LXC | `10.42.20.40` | en place | interne ou via VPN uniquement, inscriptions fermées, 2FA |
| Glance | LXC | `10.42.20.50` | en place | page d'accueil, état des services, statistiques AdGuard |
| NAS (Samba) | LXC | `10.42.20.20` | en place | 1,5 To sur ZFS, SMB3, accès limité au VLAN 30 et à Tailscale |
| Proxmox Backup Server | VM | `10.42.20.60` | en place | datastore de 500 Go, jeton API à privilèges séparés |
| CyberChef | LXC | `10.42.20.51` | prévu | |
| DNS secondaire | Orange Pi 5 Plus | segment dédié | en pause | AdGuard avec synchronisation de la configuration |
| cloudflared | conteneur dédié | DMZ | prévu | pour un site public ; jamais vers le Caddy interne |

## Pile média

La VM media héberge un `docker-compose.yml` unique :

- **gluetun** (VPN WireGuard) : qBittorrent partage sa pile réseau (`network_mode: service:gluetun`) pour ne jamais sortir hors du VPN. Le pare-feu intégré de gluetun doit autoriser explicitement le port de l'interface web et les adresses autorisées à y accéder (voir [retours d'expérience](05-retours-d-experience.md#2-un-conteneur-derrière-gluetun-injoignable)).
- **Arborescence des données** : `/srv/data/torrents` et `/srv/data/media` sur le même système de fichiers, pour que les imports créent des liens physiques sans doubler l'espace. Tous les conteneurs montent `/srv/data` sur `/data` avec le même PUID et PGID, sans « remote path mapping ».
- Le disque de données (8 To, ext4) est monté par UUID avec l'option `nofail`.

## NAS

Un LXC avec Samba plutôt qu'une VM OpenMediaVault : plus léger, et le disque est de toute façon partagé avec la VM media (le passthrough complet n'est pas possible). Le volume est sur ZFS et peut être agrandi avec `pct resize`. Syncthing a été écarté : avec SMB, tous les appareils accèdent aux mêmes fichiers, et une synchronisation n'est pas une sauvegarde.
