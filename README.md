# Homelab segmenté : FortiGate, Proxmox et auto-hébergement

Infrastructure personnelle construite pour apprendre la segmentation réseau, la virtualisation, l'auto-hébergement et la sécurisation d'un petit système d'information, avec des sauvegardes testées et une documentation tenue à jour.

> **Adresses volontairement modifiées.** Le plan d'adressage garde la même structure (`10.X.VLANID.hôte`) mais le deuxième octet réel a été remplacé par `42`. Aucun secret, jeton, mot de passe, clé ni export de configuration n'est publié dans ce dépôt.

## Objectifs

- Segmenter le réseau (administration, serveurs, clients, DMZ) avec un pare-feu qui refuse tout par défaut.
- Virtualiser les services sur Proxmox (VM et conteneurs LXC) et les rendre reproductibles.
- Héberger des services utiles : DNS filtrant, reverse proxy avec certificats internes, gestionnaire de mots de passe, médiathèque, NAS, page d'accueil.
- Accéder à distance sans ouvrir aucun port (Tailscale).
- Sauvegarder avec une stratégie testée : copies locales versionnées et copies hors site chiffrées.
- Documenter chaque décision, y compris les erreurs et leur correction.

## Vue d'ensemble

```mermaid
flowchart TB
    Internet((Internet)) --- Livebox["Livebox<br/>FortiGate en DMZ host"]
    Livebox --- Forti["FortiGate 90D<br/>pare-feu, routage, DHCP"]
    Forti ---|"internal2 à 4"| V30["VLAN 30 Clients<br/>10.42.30.0/24"]
    Forti ---|"internal9 + vlan10-pve"| V10["VLAN 10 Mgmt<br/>10.42.10.0/24"]
    Forti ---|"vlan20-pve (trunk internal10)"| V20["VLAN 20 Serveurs<br/>10.42.20.0/24"]
    Forti -.->|"internal8 (prévu)"| V40["VLAN 40 DMZ<br/>10.42.40.0/24"]
    V10 --- PVE["Hôte Proxmox<br/>10.42.10.10"]
    V20 --- Svc["AdGuard, Caddy, Tailscale, NAS<br/>Vaultwarden, Glance, VM media, PBS"]
```

Le schéma complet (modifiable avec [draw.io](https://app.diagrams.net)) est dans [`schema/homelab.drawio`](schema/homelab.drawio). Les éléments en pointillés sont prévus ou en pause.

## Matériel

| Élément | Rôle |
| --- | --- |
| FortiGate 90D | Pare-feu, routage inter-segments, switch, DHCP |
| Serveur Proxmox (Ryzen 5 1600, 16 Go de RAM) | Virtualisation : VM et conteneurs LXC |
| Disque SAS 12 To (carte HBA), ZFS | Données : médias, NAS |
| Livebox | Accès Internet (le Forti est placé derrière, en DMZ host) |
| Orange Pi 5 Plus | En pause : DNS secondaire prévu |

## Services

| Service | Support | Rôle |
| --- | --- | --- |
| AdGuard Home | LXC | DNS filtrant, noms internes en `.lan` |
| Caddy | LXC | Reverse proxy, certificats d'une autorité interne |
| Tailscale | LXC | Accès distant, routeur de sous-réseau et exit node |
| Jellyfin, Sonarr, Radarr, Prowlarr, Seerr, qBittorrent + VPN | VM Docker | Stack média |
| Vaultwarden | LXC | Gestionnaire de mots de passe |
| Glance | LXC | Page d'accueil et supervision simple |
| NAS (Samba) | LXC | Partages SMB, accessibles depuis Mac, PC et iPhone |
| Proxmox Backup Server | VM | Sauvegardes locales incrémentales |

## Documentation

1. [Architecture réseau](docs/01-architecture-reseau.md) : segments, plan d'adressage, plan de ports, matrice de pare-feu, DNS, accès distant.
2. [Services](docs/02-services.md) : ce qui tourne, où, et avec quel statut.
3. [Sauvegardes](docs/03-sauvegardes.md) : stratégie locale et hors site, restauration, limites.
4. [Sécurité](docs/04-securite.md) : mesures en place et choix de conception.
5. [Retours d'expérience](docs/05-retours-d-experience.md) : problèmes rencontrés, diagnostic et correction.
6. [Feuille de route](docs/06-feuille-de-route.md) : ce qui reste à faire.

Les scripts de sauvegarde (sans aucun secret) sont dans [`scripts/`](scripts/). Les configurations des services (Docker Compose, Caddyfile) sont dans [`docker/`](docker/), avec des fichiers `.env.example` à la place des vrais `.env`.

## Ce qui n'est pas dans ce dépôt

Mots de passe, clés (WireGuard, SSH, chiffrement), jetons et secrets OAuth, fichiers `.env`, `rclone.conf`, exports de configuration du FortiGate, données des applications. Le fichier [`.gitignore`](.gitignore) les exclut par défaut.

## État d'avancement

Réseau, virtualisation, services, accès distant, durcissement SSH et sauvegardes sont en place. Restent notamment : les tests de restauration complets, le durcissement des règles inter-segments, un point d'accès Wi-Fi et l'exposition d'un site en DMZ. Voir la [feuille de route](docs/06-feuille-de-route.md).
