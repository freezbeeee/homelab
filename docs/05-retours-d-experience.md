# Retours d'expérience

Problèmes rencontrés, démarche de diagnostic et correction.

## 1. Un software switch qui ramène le débit à 190 Mb/s

**Symptôme.** Entre le Mac et la VM media, `iperf3` mesure 172 à 190 Mb/s, alors que le bridge interne de Proxmox atteint environ 20 Gb/s. Le processeur du FortiGate monte à 98 ou 99 % pendant le test.

**Diagnostic.** Les sessions des clients vers les serveurs sont marquées `no_ofld_reason: non-npu-intf` : elles ne sont pas accélérées par le matériel. La cause est un software switch (`sw-serveurs`) qui mélangeait des ports physiques et la sous-interface VLAN du trunk Proxmox. Les sessions des clients vers Internet, elles, étaient accélérées.

**Correction.** Suppression du software switch ; l'adresse de la passerelle est portée directement par la sous-interface `vlan20-pve` (interface routée), puis recréation des règles. Résultat : 1 Gb/s en `iperf3`.

**À retenir.** Sur ce FortiGate, un software switch dont un membre est une sous-interface VLAN passe par le processeur. Préférer une interface routée ou un hardware switch. Commandes utiles : `diagnose sys session list` (champs `npu_state` et `no_ofld_reason`) et `diagnose sys top` pendant un test de débit. Le `grep` du Forti n'accepte que quelques options (`-i -n -v -f -c -A -B -C`, pas `-E`).

## 2. Un conteneur derrière gluetun injoignable

**Symptôme.** L'interface web de qBittorrent ne répond plus depuis le LAN, alors que le VPN est sain.

**Cause.** Les variables `FIREWALL_INPUT_PORTS` et `FIREWALL_OUTBOUND_SUBNETS` étaient vides dans gluetun après la recréation des conteneurs. Le pare-feu intégré de gluetun bloque tout ce qui n'est pas explicitement autorisé : publier un port ne suffit pas.

**Correction.** Autoriser le port en entrée et limiter les adresses autorisées à des `/32` précis, plutôt que tout le réseau, puis recréer gluetun et qBittorrent.

**À retenir.** La cause exacte de la perte des variables n'est pas prouvée (recréation ou changement de l'image `latest`) : épingler la version de l'image est plus sûr.

## 3. Des conteneurs qui ne peuvent plus se mettre à jour

**Symptôme.** `apt` échoue avec `Temporary failure resolving` dans plusieurs conteneurs.

**Cause.** Trois conteneurs utilisaient un résolveur public devenu injoignable depuis mon réseau, et un « domaine de recherche » contenait une adresse IP par erreur de saisie à la création.

**Correction.** DNS des conteneurs réglé sur AdGuard (`pct set --nameserver`), redémarrage des conteneurs (le `resolv.conf` d'un conteneur en marche ne se met à jour qu'au redémarrage), correction de la configuration réseau de la VM media. AdGuard utilise un DNS amont direct, pour ne pas dépendre de lui-même, et le conteneur Tailscale garde un DNS de secours.

**À retenir.** `pct set --delete` sur un champ non défini fait échouer toute la commande. Le DNS doit être vérifié partout (conteneurs, VM, hôte), pas seulement sur le serveur DNS.

## 4. Permissions PBS avec un jeton à privilèges séparés

**Symptôme.** L'ajout du stockage PBS dans Proxmox échoue avec `Cannot find datastore`, alors que le datastore existe.

**Cause.** Avec un jeton à privilèges séparés, l'utilisateur **et** le jeton ont chacun besoin du rôle sur le datastore. Les changements de permissions peuvent aussi mettre un court instant à s'appliquer.

## 5. rclone et le client OAuth partagé

**Symptôme.** Erreur Google `rate_limit_exceeded` lors de la connexion de rclone au Drive.

**Cause.** Le client OAuth partagé de rclone est limité par Google.

**Correction.** Création d'un client OAuth personnel (application de bureau, périmètre `drive.file`), publié en production pour éviter l'expiration des jetons au bout de sept jours. Autre piège : le chiffrement des noms de fichiers du remote `crypt` doit être réglé sur `standard` ; la lettre `g` ne sert qu'à générer les mots de passe.

## 6. Problème ouvert : instabilité de l'hôte Proxmox

Extinctions et pertes de réseau aléatoires sur le serveur. Pistes : carte Realtek (pilote `r8169`, désactivation des offloads), gestion de l'énergie PCIe, pilote `r8168-dkms`, journal persistant pour diagnostiquer. Suivi en cours ; les sauvegardes protègent les données en attendant.
