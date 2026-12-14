# Feuille de route

## Fait

- Segmentation du réseau, trunk Proxmox, DHCP, DNS filtrant, reverse proxy avec autorité interne.
- Pile média complète derrière un VPN, NAS Samba, gestionnaire de mots de passe, page d'accueil.
- Accès distant sans port ouvert (Tailscale, exit node).
- SSH par clés partout, TOTP sur Proxmox, PBS et le gestionnaire de mots de passe.
- Sauvegardes locales (PBS) et copies hors site chiffrées (Google Drive).

## À faire, par priorité

1. **Sauvegardes** : test de restauration depuis PBS et depuis Drive sur un autre ordinateur, prune, garbage collection et vérification dans PBS, décision pour les données du NAS.
2. **Pare-feu** : remplacer la règle temporaire Clients vers Serveurs par des flux précis, ajouter la règle d'accès distant à l'hôte Proxmox, retirer l'accès provisoire d'installation.
3. **Stabilité de Proxmox** : poursuivre le diagnostic (voir [retours d'expérience](05-retours-d-experience.md#6-problème-ouvert--instabilité-de-lhôte-proxmox)).
4. **Mots de passe forts** pour tous les comptes d'administration, rangés dans le gestionnaire.
5. **Orange Pi 5 Plus** : DNS secondaire (AdGuard synchronisé) dans un segment dédié ; cloudflared pour exposer un site en DMZ.
6. **Services supplémentaires** : fail2ban ou CrowdSec, gestion des conteneurs (Dockge ou Portainer), nettoyage de la bibliothèque (Maintainerr), puis SSO et SIEM.
7. **Point d'accès Wi-Fi** avec un SSID par segment.
8. **Portfolio** : site statique sur Cloudflare Pages, avec l'hébergement en DMZ comme évolution possible.
