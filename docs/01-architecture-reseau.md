# Architecture réseau

## Principes

- Le FortiGate fait office de pare-feu, de routeur, de switch et de serveur DHCP. Il est placé derrière la box de l'opérateur, en DMZ host.
- **Convention d'adressage `10.X.VLANID.hôte`** (voir l'avertissement du README sur le deuxième octet). Dans chaque réseau : `.254` est la passerelle (le Forti), `.2` à `.9` l'infrastructure, `.10` à `.99` les adresses fixes, `.100` à `.199` le DHCP.
- **Tout est refusé entre les segments** par défaut ; seuls les flux listés ci-dessous sont autorisés.
- **Le NAT n'est activé que sur les règles vers Internet.** Aucune règle entre segments n'en utilise.
- Les « VLAN » sont des **segments routés** par le Forti, sans tag 802.1Q sauf sur le trunk de Proxmox (VLAN 10 et 20 tagués sur `internal10`).

## Segments

| VLAN | Nom | Réseau | DHCP | Usage |
| --- | --- | --- | --- | --- |
| 10 | Mgmt | `10.42.10.0/24` | non | Administration : hôte Proxmox, poste d'admin, point d'accès (prévu) |
| 20 | Serveurs | `10.42.20.0/24` | non | Services internes, NAS, sauvegardes |
| 30 | Clients | `10.42.30.0/24` | `.100` à `.199` | PC, Mac, smartphones |
| 40 | DMZ | `10.42.40.0/24` | non | Exposition de services (prévu) |

## Plan de ports du FortiGate 90D

| Interface | Rôle | Type |
| --- | --- | --- |
| `wan1` | Box de l'opérateur | physique |
| `internal2` à `internal4` | Postes clients (VLAN 30) | hardware switch `sw-clients` |
| `internal5` à `internal7` | Réserve (un segment dédié est prévu pour l'Orange Pi) | interfaces indépendantes |
| `internal8` | DMZ (VLAN 40) | interface seule, sans règle pour l'instant |
| `internal9` | Poste d'admin et accès de secours (VLAN 10) | software switch `sw-mgmt` |
| `internal10` | Trunk vers Proxmox : sous-interfaces `vlan10-pve` (membre de `sw-mgmt`) et `vlan20-pve` (routée seule) | trunk 802.1Q |
| `internal11` | Point d'accès Wi-Fi (prévu) | à définir |

Le VLAN 20 est une **interface routée** (`vlan20-pve`) et non un software switch : voir [retours d'expérience](05-retours-d-experience.md#1-un-software-switch-qui-ramène-le-débit-à-190-mbs).

## Plan d'adressage des hôtes

| VLAN | Hôte | Adresse | Support |
| --- | --- | --- | --- |
| 10 | FortiGate | `10.42.10.254` | matériel |
| 10 | Hôte Proxmox | `10.42.10.10` | matériel |
| 10 | Point d'accès Wi-Fi (prévu) | `10.42.10.20` | matériel |
| 10 | Poste d'admin | `10.42.10.50` | PC |
| 20 | FortiGate | `10.42.20.254` | matériel |
| 20 | AdGuard Home | `10.42.20.2` | LXC |
| 20 | Caddy | `10.42.20.3` | LXC |
| 20 | Tailscale | `10.42.20.4` | LXC |
| 20 | NAS (Samba) | `10.42.20.20` | LXC |
| 20 | VM Docker « media » | `10.42.20.30` | VM |
| 20 | Vaultwarden | `10.42.20.40` | LXC |
| 20 | Glance | `10.42.20.50` | LXC |
| 20 | Proxmox Backup Server | `10.42.20.60` | VM |
| 30 | Clients | `10.42.30.100` à `.199` | DHCP |

## Matrice de pare-feu

Légende : **en place** = règle active ; **temporaire** = règle plus large que la cible ; **prévu** = pas encore créé.

| Source | Destination | Autorisé | État |
| --- | --- | --- | --- |
| Poste d'administration (IP réservée, VLAN 30) | Mgmt (Forti, Proxmox) | 22, 443 et 8006, sans NAT | en place |
| Poste d'administration | AdGuard | 80 et 3000 (administration), sans NAT | en place |
| Clients | AdGuard | DNS (53) | en place |
| Clients | Serveurs | tout | temporaire |
| Clients | Serveurs (cible) | 443 vers Caddy, 445 vers le NAS, DNS | prévu |
| Serveurs | Internet | oui, avec NAT (mises à jour, indexeurs) | en place |
| Proxmox (hôte) | Proxmox Backup Server | TCP 8007 et ping, sans NAT | en place |
| Tailscale | Proxmox (hôte) | 8006, 22 et ping, sans NAT (accès distant à Proxmox) | prévu |
| Clients | Mgmt, DMZ | non | en place (refus par défaut) |
| DMZ | Autres segments | non | prévu |
| DMZ | Internet | oui (tunnel sortant) | prévu |

## DNS et noms internes

- **AdGuard Home** (LXC) est le DNS du réseau. Le DHCP du Forti distribue son adresse aux clients.
- Une réécriture à joker `*.lan` renvoie vers **Caddy** ; des réécritures exactes (par exemple pour le NAS, qui n'est pas du HTTP) restent prioritaires.
- **Caddy** signe les certificats avec une autorité interne (`local_certs`). Le **certificat racine public** est publié en HTTP sur `ca.lan` et installé sur mes appareils ; la clé privée de l'autorité reste sur Caddy.
- Les conteneurs utilisent AdGuard comme DNS, sauf AdGuard lui-même (il ne doit pas dépendre de lui-même) et Tailscale, qui garde un DNS de secours pour que l'accès distant survive à une panne d'AdGuard.

## Accès distant

- **Tailscale** dans un LXC du VLAN 20 : routeur de sous-réseau (annonce du réseau des serveurs) et exit node. Aucun port ouvert sur la box ni sur le Forti.
- DNS fractionné : les noms `.lan` sont résolus par AdGuard à distance.
- L'annonce du réseau d'administration est faite mais n'est utilisable qu'avec la règle Forti « Tailscale vers Proxmox » (prévue).
- Les flux de l'accès distant arrivent avec l'adresse du routeur Tailscale : c'est cette adresse qu'il faut autoriser côté Samba et pare-feu.
