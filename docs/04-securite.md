# Sécurité

## Segmentation et pare-feu

- Quatre segments (administration, serveurs, clients, DMZ), **refus par défaut** entre eux.
- Administration du Forti, de Proxmox et de SSH limitée au VLAN 10 et à **un seul poste autorisé** du VLAN 30 (règle sans NAT, *Trusted Hosts* sur le compte admin).
- NAT uniquement vers Internet.
- La DMZ ne doit jamais atteindre les autres segments (règle prévue avec l'exposition d'un site).

## Accès aux machines

- **SSH par clés uniquement** (ed25519) sur l'hôte Proxmox, les conteneurs et les VM. Authentification par mot de passe désactivée, `root` autorisé avec clé seulement.

  ```text
  # /etc/ssh/sshd_config.d/10-hardening.conf
  PasswordAuthentication no
  KbdInteractiveAuthentication no
  PermitRootLogin prohibit-password
  ```

  Méthode : déposer la clé, **tester la connexion par clé avant de durcir**, durcir depuis une console indépendante de SSH, puis vérifier que le mot de passe est refusé (`ssh -o PubkeyAuthentication=no`).
- **Double authentification (TOTP)** sur l'interface Proxmox, sur PBS et sur le gestionnaire de mots de passe, avec codes de récupération sur papier.
- Clés protégées par une phrase de passe, chargées dans l'agent SSH du Mac (trousseau macOS).
- Mots de passe longs et générés, stockés dans le gestionnaire de mots de passe (en cours de généralisation).

## Secrets

- Aucun secret dans un dépôt : fichiers `.env` en `chmod 600`, exclus de Git ; la clé WireGuard du VPN vit uniquement dans le `.env` de la VM media.
- Sauvegardes hors site chiffrées côté client (rclone `crypt`) avant l'envoi.
- Jeton API PBS à privilèges séparés, limité au datastore.

## Réseau et services

- **Aucun port ouvert** sur la box ni sur le Forti : l'accès distant passe par Tailscale.
- Gestionnaire de mots de passe : accessible depuis le LAN ou le VPN seulement, inscriptions fermées.
- qBittorrent n'existe qu'à l'intérieur du conteneur VPN, avec un pare-feu qui n'autorise l'interface web que pour des adresses précises (des `/32`).
- NAS : SMB3 minimum, chiffrement si le client le supporte, aucun accès invité, accès limité au VLAN des clients et au routeur Tailscale.
- Certificat racine de l'autorité interne installé uniquement sur mes appareils.

## Points à renforcer

- Remplacer la règle temporaire Clients vers Serveurs par des flux précis (443 vers Caddy, 445 vers le NAS, DNS).
- Retirer l'accès provisoire d'installation du Forti.
- Restreindre avec les ACL Tailscale l'accès de toute personne invitée à un laboratoire.
- Ajouter fail2ban ou CrowdSec avant d'exposer un service en DMZ.
- Mises à jour régulières des paquets des conteneurs et des VM.
