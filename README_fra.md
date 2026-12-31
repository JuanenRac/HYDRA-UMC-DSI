<!-- =============================================================================
HYDRA-UMC-DSI - Native touch UI for the CM5 DSI screen
Copyright (C) JuanenRac (Electro Hobby 3D) <electrohobby3d@gmail.com>
GPL-3.0-or-later - see LICENSE
============================================================================= -->

<p align="center">
  <img src="images/HYDRA_UMC_BANNER.svg" alt="HYDRA-UMC-DSI banner" width="100%">
</p>

# 🖥️ HYDRA-UMC-DSI

<p align="center"><a href="README.md">🇺🇸 English</a> | <a href="README_spa.md">🇪🇸 Español</a> | 🇫🇷 <b>Français</b> | <a href="README_ita.md">🇮🇹 Italiano</a> | <a href="README_deu.md">🇩🇪 Deutsch</a> | <a href="README_zho.md">🇨🇳 简体中文</a> | <a href="README_jpn.md">🇯🇵 日本語</a> | <a href="README_por.md">🇵🇹 Português</a></p>

### Une interface tactile native pour l'écran DSI du Compute Module 5

<p align="center">
  <img src="https://img.shields.io/badge/License-GPL%203.0--or--later-blue.svg" alt="GPL 3.0 or later">
  <img src="https://img.shields.io/badge/Framework-Flutter%203.x-02569B.svg" alt="Framework">
  <img src="https://img.shields.io/badge/Language-Dart-0175C2.svg" alt="Language">
  <img src="https://img.shields.io/badge/Platform-Linux%20%7C%20CM5-E34F26.svg" alt="Platform">
  <img src="https://img.shields.io/badge/Tests-526%20passing-2ea44f.svg" alt="Tests">
  <img src="https://img.shields.io/badge/Version-0.4.5-0f6cbd.svg" alt="Version">
  <img src="https://img.shields.io/badge/Maturity-functional-0F6CBD.svg" alt="Maturity">
</p>

---

Une interface tactile native en Flutter (Dart, avec une vraie cible desktop Linux) pour l'écran tactile DSI 5"/7" propre à HYDRA-UMC sur le Compute Module 5 - les deux tailles physiques de l'écran partagent exactement la même résolution de 1280x720 pixels, donc cette application utilise une mise en page unique et fixe, non responsive, plutôt que de s'adapter à deux tailles. Elle parle exactement le même contrat [`REMOTE_API.md`](https://github.com/JuanenRac/HYDRA-UMC-SERVER/blob/main/docs/REMOTE_API.md) qu'utilisent [HYDRA-UMC SUITE](https://github.com/JuanenRac/HYDRA-UMC-SUITE), [HYDRA-UMC-ANDROID-CONTROL](https://github.com/JuanenRac/HYDRA-UMC-ANDROID-CONTROL) et [HYDRA-UMC-IOS-CONTROL](https://github.com/JuanenRac/HYDRA-UMC-IOS-CONTROL) - découverte, connexion, commandes atomiques par robot et synchronisation en direct par WebSocket avec un serveur [HYDRA-UMC-SERVER](https://github.com/JuanenRac/HYDRA-UMC-SERVER) en cours d'exécution, lancée directement sur la carte elle-même plutôt que dans un onglet de navigateur. Voir [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) pour la conception complète, y compris pourquoi Flutter (et non Kivy) et pourquoi l'écran 3D n'utilise pas de WebView.

**Cette application est l'une des deux voies de contrôle coexistant sur la même carte** - le CM5 pilote également une sortie HDMI pour un moniteur externe complet exécutant l'interface web. Cette application DSI complète cette voie avec une console tactile directe et toujours disponible sur la carte elle-même ; elle ne remplace pas l'interface web.

---

**Vérification d'honnêteté - ce qui fonctionne réellement aujourd'hui :** la couche réseau (`lib/network/hydra_api_client.dart`, `hydra_websocket.dart`, `discovery.dart`, `auth_prefs.dart`) et la couche d'état (`lib/state/robot_view_model.dart`, `hydra_error.dart`) sont réelles et testées (526 tests passants dans `test/*.dart`, incluant un aller-retour réel de connexion/reconnexion/rejet d'authentification WebSocket contre un vrai serveur local, pas un mock), et `flutter analyze` ne signale aucun problème. Les 6 écrans du catalogue sont une UI réelle et câblée, pas des placeholders. Ce qui n'est réellement pas construit : l'écran **3D View** est un petit indicateur isométrique natif X/Y/Z, pas un vrai moteur de rendu 3D - il n'intègre pas la scène Three.js de STUDIO (aucune implémentation Linux de `webview_flutter` n'existe). Ce qui est réel mais non vérifié sur le matériel cible : `flutter build linux --release` a été exécuté et produit un binaire confirmé au démarrage, mais uniquement sous Ubuntu 24.04 WSL2 (x86_64) - jamais sur le véritable aarch64 Raspberry Pi OS du CM5 - et l'unité de démarrage automatique `systemd/hydra-umc-dsi.service` n'a jamais tourné sur une vraie machine Linux. Voir "Known Follow-ups" ci-dessous et `CHANGELOG.md` pour ce qui a été livré exactement jusqu'à présent.

> **État de la sûreté et de la cybersécurité :** cet écosystème n'est pas un système de sécurité certifié. Il n'existe pas encore de chaîne d'E-STOP matérielle, ni de limites ou de verrouillages imposés par le firmware; des commandes de mouvement n'ont déplacé de vraies machines que sur une imprimante 3D et une machine de placement (pick and place), pas sur une CNC ni un laser, et aucun arrêt ici n'est une fonction de sécurité ; les images de firmware sont contrôlées par CRC-32 et une signature Ed25519, et une compilation de version refuse les clés de développement publiées (les chargeurs d'URTC derrière le relais n'utilisent plus de clé partagée : la carte principale vérifie un enregistrement Ed25519 contre une table de clés publiques, et une carte d'extension n'installe une image que si la carte principale lui a confirmé cette image exacte) ; TLS et TLS mutuel sont optionnels et désactivés par défaut ; aucune carte propre n'a encore été assemblée ni testée. Lisez la [base de sécurité](https://github.com/JuanenRac/HYDRA-UMC-DOCS/blob/main/docs/SECURITY_BASELINE.md) et le [modèle de menaces](https://github.com/JuanenRac/HYDRA-UMC-DOCS/blob/main/docs/THREAT_MODEL.md) avant de vous fier à une affirmation d'ici pour la sécurité d'une personne.

---

## 📋 En un coup d'œil

| | |
|---|---|
| Version | `0.4.5` |
| Maturité | Fonctionnel |
| Tests | 526 (`flutter test`) |
| Technologie | Flutter 3.x / Dart |
| Cible | Le Raspberry Pi CM5 d'une cellule HYDRA-UMC |
| Sur matériel réel | Simulé seulement : testé avec des émulateurs, des doubles de test ou des simulateurs ; aucune exécution sur du matériel réel n'est consignée pour cette version |

**Aller à :** [Présentation](#-présentation) · [Architecture](#-architecture) · [Démarrage rapide](#-démarrage-rapide) · [Tests](#-tests) · [Structure du dépôt](#-structure-du-dépôt) · [Projets liés](#-projets-liés)

## 🚦 État du projet

Chaque ligne est une partie de ce dépôt et le feu dit où elle en est aujourd'hui. Elle est écrite d'après ce que le dépôt peut montrer (tests, compilations, exécutions), pas d'après ce qui est prévu.

🟢 Fait et vérifié · 🟡 Fonctionne, avec des limites connues · 🟠 À moitié fait ou pas encore vérifié · 🔴 Pas fait ou ne fonctionne pas

| Domaine | État | Ce que cela veut dire ici |
|---|---|---|
| Logiciel | 🟡 | Fonctionne pour son usage principal ; la vérification d'honnêteté de ce README liste ce qui manque encore |
| Tests | 🟢 | 526 tests automatiques, exécutés à chaque modification |
| Matériel réel | 🟠 | Simulé seulement : testé avec des émulateurs, des doubles de test ou des simulateurs ; aucune exécution sur du matériel réel n'est consignée pour cette version |
| Interface et protocoles | 🟡 | Les routes ou les messages proposés sont documentés et testés avec un client ; tous les clients ne les ont pas encore utilisés |
| Intégration | 🟠 | Ses messages et ses routes sont vérifiés par rapport aux contrats partagés du SDK ; il n'a pas fonctionné avec l'équipement réel |
| Sécurité | 🟡 | Le contrôle d'accès, les limites d'entrée ou les signatures sont implémentés et testés sur un ordinateur ; personne hors du projet ne les a relus |
| Déploiement | 🟠 | Publié comme release ; l'installation sur une machine propre est documentée mais non consignée |
| Arrêt et sécurité | 🟠 | Le chemin d'arrêt et ses limites sont implémentés et testés avec des simulateurs ; ils n'ont jamais fonctionné sur une vraie machine, et ce n'est pas un système de sécurité certifié |
| Langues et accessibilité | 🟡 | L'interface et son aide sont en huit langues ; l'usage au clavier et avec un lecteur d'écran n'a pas été testé |
| Documentation | 🟢 | README en huit langues, vérifié par rapport au manifeste à chaque modification |

## 🎯 Présentation

- **Connexion** (`lib/ui/login_screen.dart`, `lib/state/robot_view_model.dart`) - champs IP/port du serveur pré-remplis avec une valeur LAN raisonnable, champs nom d'utilisateur/mot de passe dimensionnés pour le tactile et laissés vides par défaut (aucun identifiant n'est pré-rempli - le pré-remplissage initial `admin`/`admin` a été supprimé lorsque chaque serveur a cessé de créer ce compte par défaut lors d'un premier démarrage de production réel), `POST /api/login` avec le compte saisi par l'opérateur ; des comptes supplémentaires à privilège réduit "operator" peuvent être créés depuis Config > Users dans l'interface web. Le jeton de session est gardé dans le stockage sécurisé de la plateforme (libsecret sous Linux, qui exige un service de trousseau actif : sur un panneau sans lui, la session dure jusqu'au redémarrage de l'application et la connexion est redemandée). Une boîte de dialogue "Scan local network" (`lib/network/discovery.dart`) trouve les serveurs sans avoir besoin de connaître déjà l'IP - doublement utile ici, puisque le CM5 sur lequel tourne cette application est souvent le contrôleur même auquel elle doit se connecter.
- **Découverte réseau** (`lib/network/discovery.dart`) - deux voies en parallèle depuis la même boîte de dialogue « Scan local network » : mDNS/Bonjour réel (`discoverMdns()`, interrogeant le service `_hydra._tcp` publié par `server.ts` via le paquet `multicast_dns`) et un balayage concurrent par force brute de `GET /api/hydra-info` sur les sous-réseaux locaux réels de cet appareil (`scanSubnets()`), dédupliqué par host:port - porté depuis HYDRA-UMC-IOS-CONTROL, le premier client de l'écosystème à ajouter du vrai mDNS.
- **Synchronisation atomique des commandes** (`lib/state/robot_view_model.dart`, son propre `_sendAtomicCommand()`) - chaque écriture (play/pause/stop/jog/valve/pump/speed/vision) utilise le vrai point de terminaison `POST /api/robot/:id/command`, avec la propagation correcte vers les robots combinés (`combinedWith`) et un retour à l'état précédent si la requête échoue - particulièrement important pour un pendentif de jog/E-STOP situé à quelques mètres des robots réels.
- **Synchronisation en direct par WebSocket** (`lib/network/hydra_websocket.dart`) - envoie le jeton comme sous-protocole `hydra.bearer` et jamais dans l'adresse, gère les types de diffusion `"settings"` et `"delta"`, se reconnecte automatiquement en cas de coupure.
- **Navigation tactile horizontale** (`lib/ui/main_screen.dart`) - une barre supérieure persistante de 6 grands onglets icône+libellé (Dashboard/Control/Caméra/Vue 3D/Métriques/Réglages) sur toute la largeur fixe de 1280px, dans l'esprit de KlipperScreen plutôt qu'une barre de navigation inférieure façon téléphone - suivant le catalogue demandé par le propriétaire du projet, réorganisé pour un large panneau tactile plutôt qu'une mise en page verticale de téléphone.
- **Dashboard** (`lib/ui/dashboard_screen.dart`) - cartes par robot, réactives en temps réel via `Provider`, convention de LED (vert clignotant = actif, rouge fixe = inactif), affichage des robots combinés et puces de modules (CAM/XY/ATC/PNP/CNC/LSR/BED/VAC/RCK) - le même langage visuel que tous les autres clients de cet écosystème.
- **Contrôle Manuel** (`lib/ui/control_screen.dart`, `lib/ui/widgets/joystick_pad.dart`) - mise en page côte à côte (pavé de jog à gauche, télémétrie/vitesse/E-S à droite) dimensionnée pour le cadre 1280x720 plutôt qu'une colonne unique défilante, le **STOP** global (`lib/ui/widgets/stop_all.dart`) dans la barre supérieure de chaque onglet, aussi dans l'onglet Contrôle et dans la superposition de nettoyage d'écran : un seul appui, sans appui long ni confirmation, il arrête tous les robots (`POST /api/stop-all`), affiche le résultat robot par robot (avertissement si un robot a échoué ou si l'arrêt n'a pas été enregistré, robots réservés par un autre compte signalés), réessaie une fois après une erreur réseau, se rabat sur l'arrêt par robot en cas de 429 ou de serveur plus ancien, et garde un bandeau permanent « STOP non confirmé » jusqu'à ce qu'un STOP ultérieur reçoive une réponse (le bouton rond d'arrêt par robot garde sa protection par appui long), curseurs de vitesse/accélération, interrupteurs de vannes/pompes.
- **Réservations et limites de sécurité** (`lib/ui/widgets/access_panel.dart`, `lib/models/access.dart`, `lib/network/hydra_api_client.dart`, `lib/state/robot_view_model.dart`) - L’écran Control montre qui tient le robot sélectionné (personne, cet appareil, le même compte sur un autre appareil ou un autre compte) et propose **Réserver** et **Libérer**, ainsi que la liste de toutes les réservations du serveur (`GET /api/claims`). L’appareil garde un identifiant de contrôleur par installation et l’envoie avec chaque réservation, libération, armement du jog et commande (corps et en-tête `X-Controller-Id`) : la réservation appartient donc au compte et à cet appareil, pas à tout le compte. Les refus du serveur sont distingués : réservé par un autre compte, par votre compte sur un autre appareil ou une autre fenêtre, identifiant de contrôleur requis et jog non armé. Les limites du modèle du robot sont lues sur `GET /api/safety-limits` : un pas de jog au-dessus de la limite n’est pas envoyé et les avertissements du serveur sont affichés. Quand l’administrateur l’exige, il faut appuyer sur **Armer le jog** (avec compte à rebours) avant que le joystick déplace le robot ; l’armement se termine tout seul, avec STOP ou à la libération. Les réservations sont facultatives : un robot que personne n’a réservé se commande comme avant. Pour un **administrateur** seulement, un bouton **Prendre le contrôle** apparaît sur un robot détenu par quelqu'un d'autre ; il demande confirmation puis réserve le robot avec `force: true` (le serveur ne l'accepte que des administrateurs et revérifie le rôle). Les écritures sont conditionnelles : chacune porte la révision du robot que cette app a vue en dernier (`If-Match`, `lib/models/contract_v2.dart`) ; si quelqu'un d'autre a modifié le robot entre-temps, le serveur répond 412, rien n'est appliqué, le robot est relu et le message le dit (Standard vérifie les réservations, la table et les commandes ponctuelles ; Strict vérifie tout sauf STOP ; Désactivé ne vérifie rien ; le choix se trouve dans la liste des réservations ; STOP n'est jamais vérifié). Le jog de la table XY est une seule commande atomique `table` (un serveur plus ancien reçoit les jogs qu'il comprend), le serveur pousse les réservations par le WebSocket pour que l'écran Control cesse d'interroger tant qu'elles arrivent, et les administrateurs lisent le journal d'audit (`lib/ui/widgets/audit_dialog.dart`) avec sa chaîne SHA-256 vérifiée deux fois, par le serveur et sur l'ordinateur, et peuvent copier ses lignes en `.jsonl`.
- **Demander avant PLAY** - activé par défaut, désactivable dans les Réglages : avant de lancer une trajectoire, l'app affiche le robot, ses points enregistrés, la vitesse et qui l'a réservé (un robot réservé par quelqu'un d'autre signale que le serveur refusera la commande). Un robot déjà en lecture n'est pas redemandé. Le choix est conservé.
- **Caméra** (`lib/ui/camera_screen.dart`, `lib/ui/widgets/mjpeg_view.dart`) - le même analyseur MJPEG écrit à la main et sans dépendance qu'utilise HYDRA-UMC-IOS-CONTROL (pas de WebView, pas de code spécifique à la plateforme - fonctionne sur le bureau Linux sans modification), un état clair "Caméra Désactivée" et un interrupteur pour activer/désactiver la vision d'un robot directement depuis le serveur.
- **Vue 3D** (`lib/ui/three_d_screen.dart`) - **ce n'est pas** une WebView intégrant la vraie scène Three.js de STUDIO, contrairement aux applications iOS/Android - `webview_flutter` n'a aucune implémentation pour le bureau Linux, et un moteur de navigateur complet représente une charge d'exécution plus lourde que ce qu'il faut à ce panneau embarqué à faible consommation. À la place : un petit indicateur natif isométrique de position X/Y/Z (`CustomPainter`, sans moteur 3D), avec une note à l'écran renvoyant vers la vraie scène 3D sur le moniteur connecté en HDMI à cette même carte. Voir la section 4 de `docs/ARCHITECTURE.md` pour le raisonnement complet.
- **Métriques Système** (`lib/ui/metrics_screen.dart`) - son propre onglet dédié (pas intégré au Dashboard comme le font iOS/Android) avec des tuiles CPU/mémoire/température/temps de fonctionnement depuis `GET /api/system/metrics`, plus le nom d'hôte/nombre de contrôleurs/nombre de robots/version de l'application depuis `GET /api/hydra-info`.
- **Réglages** (`lib/ui/settings_screen.dart`) - informations de connexion, identité du serveur, déconnexion et la propre version de cette application (voir [Versionnement](#versionnement) ci-dessous).
- **Fichier de configuration, mode appliance et clavier à l'écran** (`lib/util/panel_config.dart`, `lib/ui/widgets/virtual_keyboard.dart`, `kiosk/dsi.conf.example`) - Tout ce qui se règle sur le panneau vit dans un seul fichier de configuration, `/etc/hydra-umc-dsi/dsi.conf` (ou le chemin de `HYDRA_DSI_CONFIG`), et chaque clé est désactivée par défaut. Avec `appliance = on`, le panneau est un écran de son propre Compute Module : l'adresse est `127.0.0.1`, il n'y a pas de scan réseau et la session enregistrée est utilisée au démarrage. Avec `virtual_keyboard = on`, l'écran de connexion reçoit un clavier à l'écran qui écrit dans le dernier champ touché (Flutter sous Linux et le compositeur du kiosque n'en fournissent aucun). Avec `device_token_file` pointant vers un fichier qui contient le jeton signé qu'un administrateur du serveur a délivré pour cet écran, le panneau se connecte seul au démarrage et chaque fois que sa session ne peut pas être renouvelée ; sans lui, on se connecte une fois et la session est conservée.
- **Verrouillage par inactivité, PIN opérateur, atténuation et économiseur d'écran** (`lib/ui/widgets/idle_gate.dart`, `lib/services/operator_pin.dart`, `lib/util/idle_policy.dart`) - Après le délai configuré sans toucher, le panneau s'atténue, affiche un économiseur d'écran (écran sombre avec une petite horloge qui se déplace) et se verrouille jusqu'à ce que l'opérateur saisisse le PIN. Le PIN est défini par un administrateur dans les Réglages, n'est conservé que sous forme d'empreinte salée dans le stockage sécurisé, les essais sont comptés (les erreurs bloquent le pavé pendant une durée qui double à chaque tour) et il est facultatif : sans PIN, le panneau ne se verrouille jamais. L'arrêt global STOP reste sur l'économiseur et sur l'écran de verrouillage, le toucher qui réveille le panneau ne compte pas aussi comme un appui, et l'atténuation et l'économiseur attendent tant qu'un robot joue une trajectoire ou qu'un STOP n'est pas confirmé. Tous les délais sont dans le fichier de configuration et désactivés par défaut.
- **Onglet Système** (`lib/ui/system_screen.dart`, `lib/state/system_model.dart`, `lib/network/safety_zones_client.dart`) - N'apparaît que si le fichier de configuration en active une partie. Le **panneau de sécurité** lit le verdict de `HYDRA-UMC-SAFETY-ZONES` (`GET /state`, lecture seule) : seul un READY à jour est dessiné en vert, un verdict périmé, absent ou illisible se lit « non confirmé », et un bouclier dans la barre du haut le montre de même sur chaque onglet. Sous le verdict, le panneau liste les zones que le service signale comme franchies (danger en rouge, avertissement en ambre, avec l'objet et combien d'autres il y a) et combien de demandes d'arrêt il a faites. La **vue écosystème** liste les services de `GET /api/ecosystem/status` et laisse un administrateur démarrer, arrêter ou redémarrer l'un d'eux après confirmation (`POST /api/ecosystem/service/:unit/:action` ; le serveur revérifie). La **vue des outils armés** (désactivée par défaut, `tool_arms_panel`) liste quels outils URTC sont armés avec `GET /api/tool-arms` (lecture seule) : un rapport ancien n'est jamais présenté comme sûr (un outil armé avec un rapport ancien est un avertissement, un outil désarmé est inconnu), et une réponse absente, refusée ou illisible indique « non disponible », jamais une liste vide. Les **boutons de redémarrage** (opérateurs et administrateurs, chacun après une confirmation, chacun inscrit dans une piste d'audit et dans le journal) redémarrent cet écran (l'application se ferme et le superviseur du service la relance) ou le serveur HYDRA-UMC (`POST /api/admin/restart`, administrateurs) ; le Compute Module entier n'est redémarré (`POST /api/system/reboot`, uniquement depuis le panneau qui tourne dessus, avec deux confirmations) que si le fichier de configuration l'a choisi exprès. Le serveur les inscrit dans son propre journal d'audit (`power-reboot`, `power-shutdown`, `server-restart`).
- **HOME/RESET et le pas de jog du serveur** (`lib/util/home_reset.dart`, `lib/models/robot_command_contract.dart`) - Comme dans les apps Android et iOS et à partir du même contrat (`docs/robot_command_contract.json`) : le pas de jog est celui que le serveur garde pour le robot, de sorte que chaque client affiche le même ; HOME/RESET amène le robot sélectionné à sa position zéro par la commande `reset`, est désactivé jusqu'à ce qu'on l'active dans les Réglages, demande deux confirmations et est refusé par une phrase claire tant que le robot est hors ligne, en mode sûr, en train de jouer une trajectoire ou non armé pour le jog.
- **Appairage par lien** (`lib/util/pairing_link.dart`, `lib/ui/widgets/pairing_widgets.dart`) - Comme dans l'application iOS, avec le même paquet partagé : la page d'administration du serveur affiche un code QR avec son adresse et l'empreinte de son certificat ; sur le panneau, le lien se saisit ou se colle sur l'écran de connexion (le clavier à l'écran écrit dans la zone). Le panneau montre ce qu'il a lu et demande avant d'enregistrer quoi que ce soit ; accepter exige TLS et épingle ce certificat. Désactivé tant que l'interrupteur de l'écran de connexion n'est pas activé, et rien n'est lu tant qu'il est désactivé. *(Non essayé sur un vrai panneau.)*
- **Démarrage automatique kiosque** (`systemd/hydra-umc-dsi.service`, `kiosk/install_kiosk.sh`) - unité systemd lançant l'app en plein écran sur `tty1` via `cage`, avec `Restart=always`. Voir « Exécution sur le CM5 réel » ci-dessous. Un seul écran local à la fois : l'installateur n'installe l'app que lorsque le réglage `HYDRA_LOCAL_SCREEN` vaut `dsi` (`sudo kiosk/install_kiosk.sh --screen dsi` l'enregistre dans `/etc/hydra-umc/local-screen.conf`) ; la valeur par défaut est `hdmi`, le kiosque HDMI de HYDRA-UMC-OS, et `none` ne laisse `tty1` à personne, si bien que les deux kiosques ne réclament jamais `tty1` en même temps. Pas encore exécuté sur un CM5 réel. L'application ne tourne pas en root : l'installateur crée le compte `hydra-dsi` (groupes `video`, `render`, `input`), l'unité est durcie (pas de nouveaux privilèges, aucune capacité, `/tmp` privé, système en lecture seule, familles d'adresses restreintes), le fichier de configuration `/etc/hydra-umc-dsi/dsi.conf` est créé une fois à partir de `kiosk/dsi.conf.example`, et une règle udev laisse le groupe `video` régler le rétroéclairage. Jamais exécuté sur une vraie CM5.
- **Interface en 8 langues** (`lib/l10n/`, pipeline standard `flutter gen-l10n`) - anglais, espagnol, français, allemand, italien, japonais, chinois et portugais, comme le reste des clients de cet écosystème. Un réglage persistant dans `Réglages > Langue` utilise par défaut la langue du système ; `RobotViewModel.lastError` est un `HydraError` typé plutôt qu'un texte anglais déjà formaté, donc les messages d'erreur de la logique métier sont eux aussi correctement traduits, pas seulement le texte statique des écrans.

**État : scaffold + les 6 écrans du catalogue implémentés et connectés au vrai contrat REMOTE_API.md.** `flutter analyze` sans avertissement, `flutter build windows` et `flutter build linux` (via WSL2) produisent tous deux un binaire fonctionnel, `flutter test` passe - voir « Compilation » ci-dessous pour ce qui a été vérifié et ce qui ne l'a pas encore été, y compris l'écart restant entre cette vérification WSL2 et le vrai matériel de la CM5.

**Un seul écran local à la fois, qui se connecte et les options d'accès du serveur.** L'installateur du kiosque n'installe l'application que si le réglage `HYDRA_LOCAL_SCREEN` vaut `dsi` (`sudo kiosk/install_kiosk.sh --screen dsi` l'enregistre dans `/etc/hydra-umc/local-screen.conf`) ; la valeur par défaut est `hdmi`, le kiosque HDMI de HYDRA-UMC-OS, et `none` laisse la console à personne, de sorte que les deux kiosques ne réclament jamais `tty1` ensemble (`tools/verify_kiosk_screen.py` le teste avec des simulations ; non exécuté sur un CM5). Un bouton Connexions du panneau d'accès ouvre une liste simple des applications que le serveur a vues et des dernières connexions, connexions refusées, déconnexions et sessions terminées (un administrateur voit toutes les entrées, tout autre compte seulement les siennes ; ni mot de passe ni jeton, et une adresse seulement si le serveur la conserve). Pour les administrateurs, un second bouton ouvre dix interrupteurs lus dans la configuration du serveur (la route de santé sans connexion, l'annonce de l'arrêt global, la conservation des adresses des clients, les images de caméra sans ticket, un jeton dans l'adresse du WebSocket, le masquage des secrets dans le journal, la signature d'une confirmation vocale, le mot de passe d'une caméra IP par l'environnement de son processus, le TLS d'une nouvelle installation, le flashage avec un manifeste de mise à jour signé, désactivé par défaut) ; chacun montre d'où vient sa valeur, seul ce qui a changé est envoyé et un changement qui abaisse la protection demande d'abord confirmation. Textes dans les huit langues.

## 🧩 Rôle dans HYDRA-UMC

**HYDRA-UMC-DSI** est l'écran tactile de la CM5 elle-même : une application Flutter native pour la dalle DSI 5"/7" qui parle à `HYDRA-UMC-SERVER` par son interface REST et WebSocket, à côté de l'interface navigateur de `HYDRA-UMC-STUDIO`. Elle n'a aucune logique de robot propre ; le serveur décide de ce qui est permis. Elle tourne aujourd'hui sur l'écran tactile du banc pilote CM5. Dans la conception visée, l'écran DSI est branché au STM32H757, qui doit exécuter l'interface complète à l'écran, afin que le H757 et l'écran continuent de fonctionner (arrêt, état, commande) même si le Jetson se bloque, tandis que le Jetson héberge la vision, l'IA et le serveur. Cette conception n'est ni construite ni testée, et cette application Flutter reste celle du banc pilote CM5.

## 🏛️ Architecture

<p align="center">
  <img src="images/architecture.svg" alt="HYDRA-UMC-DSI architecture" width="100%">
</p>

## 🖼️ Captures d'écran

Capturées sur un banc d'essai avec des données d'exemple fictives et sans installation réelle derrière.

<p align="center">
  <img src="images/screenshots/screens.png" alt="Écrans du panneau" width="100%">
</p>

<p align="center"><em>Tableau de bord, contrôle, vue 3D et réglages, dessinés avec des données inventées (sans panneau, robot ni serveur).</em></p>

## 🚀 Démarrage rapide

Nécessite le SDK Flutter stable (3.x) avec la prise en charge du bureau Linux.

```bash
flutter pub get
./run_dev.sh      # desktop simulation, no hardware (run_dev.bat on Windows)
./build_linux.sh  # on a Linux machine or the CM5: the real target
```

## 🧪 Tests

526 tests automatiques s'exécutent avec `flutter test`. Ils n'ont besoin ni de matériel ni de rien en dehors de cette machine.

La CI exécute `HYDRA_UMC_CI=1 python tools/ci_validate.py`, qui vérifie le manifeste, les documents, les huit README et les images.

## 🏗️ Compilation et publication

Nécessite le [SDK Flutter](https://docs.flutter.dev/get-started/install) (canal stable). Ce dépôt est compilé/vérifié avec Flutter 3.47.0. Seuls `linux/` et `windows/` sont configurés comme plateformes dans ce dépôt (pas de dossiers `android/`, `ios/`, `web/` ni `macos/`) - Linux est la vraie cible (le système d'exploitation même du CM5) ; Windows existe uniquement pour pouvoir compiler, exécuter et tester la logique de cette application sur une machine sans chaîne d'outils Linux.

### Scripts de compilation

```bash
./build.sh          # Git Bash / WSL, ou build.bat pour cmd/PowerShell - flutter pub get + flutter build windows (vérification sur machine de développement)
./build_linux.sh    # Doit s'exécuter SUR une vraie machine Linux (ou le CM5 lui-même) - flutter pub get + flutter build linux (la vraie cible de déploiement)
./run_dev.sh         # Git Bash / WSL, ou run_dev.bat pour cmd/PowerShell - mode simulation bureau (flutter run), sans besoin du matériel
```

Les 3 scripts de compilation (`build.sh`/`build.bat`/`build_linux.sh`) ne changent pas la version de l'application - voir [Versionnement](#versionnement) ci-dessous. `run_dev.sh`/`run_dev.bat` ne le font pas - un `flutter run` de boucle de développement n'est pas une « vraie compilation » au sens de cette politique.

### Compilation manuelle

```bash
flutter pub get
flutter analyze                  # analyse statique - aucun compilateur nécessaire
flutter test                     # tests de widgets
dart run tool/bump_version.dart  # incrémente la version, comme le font build.sh/build.bat/build_linux.sh
flutter build windows            # test de fumée sur machine de développement - produit build/windows/x64/runner/Release/hydra_umc_dsi.exe
flutter build linux              # la cible RÉELLE - doit s'exécuter sur une vraie machine Linux, produit build/linux/*/release/bundle/
flutter run -d windows           # ou -d linux sur une vraie machine Linux, pour une boucle de développement en direct en simulation bureau
```

**Note d'honnêteté sur la vérification Linux :** `flutter build linux --release` a maintenant été réellement exécuté sur ce code, depuis un vrai environnement Ubuntu 24.04 sous WSL2 avec une vraie chaîne d'outils de bureau Linux (`cmake`, `ninja-build`, `libgtk-3-dev`, `clang`) - il compile proprement et produit un vrai `build/linux/x64/release/bundle/hydra_umc_dsi`, confirmé comme démarrant réellement (il a tourné sous un vrai affichage X11 et est resté actif, pas seulement un code de sortie 0), pas seulement `flutter build windows` comme substitut de test de fumée. Ce que cela ne couvre **pas** : l'espace utilisateur de WSL2 est x86_64, pas le vrai aarch64 du Raspberry Pi OS de la CM5, et le flux d'autodémarrage de `systemd/hydra-umc-dsi.service` n'a toujours jamais tourné sur une vraie machine Linux. Voir la section 7 de `docs/ARCHITECTURE.md` pour la liste exacte de ce qui a été vérifié ou non, et « Suites Connues » ci-dessous pour ce qui reste à faire.

### Versionnement

Ce dépôt suit une politique à l'échelle de l'écosystème : compiler ne change jamais la version. La commande `bump` explicite (`python tools/hydra_project_tool.py bump`) exécute `bump_manifest_version.py`, qui fait monter la version de `pubspec.yaml` (le numéro de build après `+` est un simple compteur monotone, +1 à chaque bump, sans report) et garde le manifeste synchronisé. Il régénère aussi `lib/app_version.dart` (généré, non modifié à la main), que l'app lit en temps réel pour afficher sa propre version sur l'écran **Paramètres**. Voir [CHANGELOG.md](CHANGELOG.md) pour l'historique des versions.

## 📂 Structure du dépôt

<p align="center">
  <img src="images/repository-structure.svg" alt="Repository structure of HYDRA-UMC-DSI" width="100%">
</p>

<details>
<summary>Version texte de l'arborescence</summary>

```text
HYDRA-UMC-DSI/
├── lib/                                                              code source
│   ├── main.dart                                                     Point d'entrée de l'app, ChangeNotifierProvider + porte de connexion, thème sombre fixe
│   ├── app_version.dart                                              GÉNÉRÉ - régénéré par bump_manifest_version.py, à ne pas modifier à la main
│   ├── models/                                                       modèles de données et règles pures
│   ├── network/                                                      client REST, WebSocket et découverte
│   ├── state/                                                        l'état que chaque écran écoute
│   ├── services/                                                     services de l'application (rétroéclairage)
│   ├── l10n/                                                         localisations en huit langues
│   ├── util/                                                         Utilitaires sans écran propre
│   └── ui/                                                           écrans et widgets
├── kiosk/                                                            installateur du kiosque, scripts de réglages et règle du rétroéclairage
├── systemd/                                                          unité systemd du kiosque
├── linux/                                                            Runner bureau GTK - la cible RÉELLE, fenêtre fixe 1280x720
├── windows/                                                          Runner bureau Windows - vérification sur machine de développement uniquement
├── tools/                                                            outils du projet et vérifications de la CI
├── test/                                                             widget_test, format_uptime_test, localization_test, robot_view_model_test, robot_view_model_silent_refresh_test, auth_prefs_test, hydra_websocket_test, hostile_answers_test, hydra_error_test, play_confirmation_test, stop_long_press_test
├── .github/                                                          workflow de CI et modèles de tickets
├── images/                                                           Bannière et captures du README
├── build.bat / build.sh                                              flutter pub get + incrément de version + flutter build windows (vérification sur machine de développement)
├── build_linux.sh                                                    flutter pub get + flutter build linux (la vraie cible CM5 - à exécuter sur Linux réel)
├── run_dev.bat / run_dev.sh                                          flutter run - mode simulation bureau
├── CHANGELOG.md                                                      ce qui a changé à chaque version
├── docs/ARCHITECTURE.md                                              architecture du projet
├── bump_manifest_version.py                                          Synchronise la version de hydra-umc.project.json avec la version native (--sync)
├── pubspec.yaml / pubspec.lock / l10n.yaml / analysis_options.yaml   La définition du paquet Flutter et ses versions figées, les réglages du générateur l10n et les règles de lint
├── build-test.sh                                                     vérification de build sans modification
├── hydra-umc.project.json                                            manifeste : version, maturité, famille
└── test.sh                                                           lance les tests
```

</details>

## 🗺️ Feuille de route et limites connues

**Limites connues aujourd'hui**

Des lacunes réelles et vérifiées que le code de cette application a encore - pas de vagues TODO, chacune traçable jusqu'à un endroit précis du code ou de la documentation ci-dessus :

- **Le basculement d'accès distant n'est pas encore indépendant** - la section 1 de `REMOTE_API.md` ne reconnaît que `suite`, `android` et `ios` comme valeurs de `X-Hydra-Client` ; cette application envoie `dsi`, une valeur non reconnue qui n'est aujourd'hui jamais filtrée, donc ses requêtes de découverte passent sans condition. Corriger cela nécessite d'ajouter un 4ᵉ interrupteur au type `SystemSettings.remoteAccess` de HYDRA-UMC-STUDIO et à son onglet Config > Remote Access - un changement dans le code serveur d'un autre dépôt, hors périmètre de celui-ci. Voir la section 3 de `docs/ARCHITECTURE.md`.
- **La vue 3D n'a pas de vrai moteur de rendu 3D natif** - `ui/three_d_screen.dart` dessine aujourd'hui un petit indicateur isométrique de position X/Y/Z au lieu d'intégrer la vraie scène Three.js de STUDIO (`webview_flutter` n'a aucune implémentation Linux - voir la section 4 de `docs/ARCHITECTURE.md` pour le raisonnement complet). Un vrai moteur de rendu 3D natif pour cet écran est un travail futur, pas encore commencé.
- **Une exécution réelle sur le matériel de la CM5 reste en attente** - `flutter build linux` lui-même est désormais vérifié (vraie chaîne d'outils Ubuntu 24.04 sous WSL2, binaire confirmé comme démarrant réellement - voir la section 7 de `docs/ARCHITECTURE.md`), mais le flux complet de `build_linux.sh` et l'unité de démarrage automatique `systemd/hydra-umc-dsi.service` n'ont toujours jamais tourné sur la CM5 elle-même ni sur aucune autre vraie machine Linux (hors WSL2). Quiconque les exécute là pour la première fois devrait considérer cela comme le premier vrai déploiement matériel de cette plateforme, pas une formalité - voir « Exécution sur le vrai CM5 » ci-dessus.

## 🌍 Langues

Ce README et les documents du dépôt existent en huit langues : anglais, espagnol, allemand, français, italien, japonais, chinois et portugais (Portugal). Ils sont écrits ensemble et la CI vérifie que les huit fichiers ont les mêmes sections et les mêmes liens.

## 🔗 Projets liés

Ce projet fait partie de l'écosystème robotique HYDRA-UMC du même auteur (JuanenRac / Electro Hobby 3D). Bon à savoir, car une demande pourrait en réalité concerner l'un de ceux-ci plutôt que ce dépôt.

**Projet Parent**
- **[HYDRA-UMC-SERVER](https://github.com/JuanenRac/HYDRA-UMC-SERVER)** — le vrai backend headless (REST/WebSocket) auquel parle réellement chaque client de contrôle ; le serveur auquel se connecte ce panneau via le vrai contrat `REMOTE_API.md` (découverte, connexion, commandes atomiques, synchronisation WebSocket).

**Projets Frères** — parlent également à la propre API de HYDRA-UMC-SERVER, chacun en tant que son propre client
- **[HYDRA-UMC-STUDIO](https://github.com/JuanenRac/HYDRA-UMC-STUDIO)** — tableau de bord de contrôle web avec visualisation 3D multi-robot en temps réel.
- **[HYDRA-UMC-SUITE](https://github.com/JuanenRac/HYDRA-UMC-SUITE)** — centre de commande d'essaim de bureau (PySide6) pour plusieurs serveurs à la fois, empaqueté en exécutable autonome ; parle exactement le même contrat `REMOTE_API.md` que ce panneau.
- **[HYDRA-UMC-ANDROID-CONTROL](https://github.com/JuanenRac/HYDRA-UMC-ANDROID-CONTROL)** — application de contrôle Android native avec connexion biométrique et un compagnon Wear OS jumelé ; parle exactement le même contrat `REMOTE_API.md` que ce panneau.
- **[HYDRA-UMC-IOS-CONTROL](https://github.com/JuanenRac/HYDRA-UMC-IOS-CONTROL)** — application de contrôle iOS/iPadOS (SwiftUI) avec synchronisation WebSocket en temps réel ; parle exactement le même contrat `REMOTE_API.md` que ce panneau, et c'est d'elle que la propre découverte mDNS réelle de ce panneau a été portée.
- **[HYDRA-UMC-BRIDGE-AMR](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-AMR)** — frontière de coordination pour les flottes AGV/AMR via un éditeur MQTT VDA 5050 (testé uniquement contre une flotte émulée).
- **[HYDRA-UMC-BRIDGE-CNC](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-CNC)** — coordinateur haut niveau pour cellules CNC avec accès au statut/octets de contrôle GRBL (testé uniquement contre un émulateur).
- **[HYDRA-UMC-BRIDGE-DROIDS](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-DROIDS)** — frontière de coordination pour droïdes à pattes/humanoïdes, avec un émetteur de commandes Boston Dynamics Spot (testé uniquement contre un émulateur).
- **[HYDRA-UMC-BRIDGE-LASER](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-LASER)** — coordinateur de cellules laser lisant 3 signaux GPIO de clé/enceinte/verrouillage (testé uniquement contre une puce simulée ; il ne peut ni armer ni tirer un laser).
- **[HYDRA-UMC-BRIDGE-OPENPNP](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-OPENPNP)** — coordinateur haut niveau sûr pour le flux de cartes du pick-and-place OpenPnP.
- **[HYDRA-UMC-BRIDGE-PRINTER3D](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-PRINTER3D)** — frontière de coordination sûre pour imprimantes 3D Moonraker/Klipper, avec de vraies commandes de tâche contrôlées.
- **[HYDRA-UMC-BRIDGE-ROS2](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-ROS2)** — coordinateur avec un transport ROS 2 rclpy à importation paresseuse (pas encore exécuté contre une installation ROS 2).
- **[HYDRA-UMC-BRIDGE-UAV](https://github.com/JuanenRac/HYDRA-UMC-BRIDGE-UAV)** — frontière de coordination pour UAV équipés de caméra, avec un émetteur de commandes MAVLink (testé uniquement contre un émulateur).

**Directement Liés**
- **[HYDRA-UMC-WATCH](https://github.com/JuanenRac/HYDRA-UMC-WATCH)** — application compagnon WearOS avec des motifs d'alerte haptique et un relais vocal vers le téléphone jumelé (pas encore exécutée sur une montre physique) ; le dispositif d'alerte de sécurité portable qui complète ce panneau tactile, portant les avertissements au poignet de l'opérateur en plus de l'écran propre de la carte.
- **[HYDRA-UMC-COGNITIVE-NODE](https://github.com/JuanenRac/HYDRA-UMC-COGNITIVE-NODE)** — hub d'intégration pour le pipeline cognitif Hailo-10 (orchestration LLM/VLA/voix) ; ajoute un contrôle vocal directement sur ce panneau tactile.
- **[HYDRA-UMC-VOICE-UI](https://github.com/JuanenRac/HYDRA-UMC-VOICE-UI)** — vrai front-end vocal (VAD + analyseur d'intention) avec un relais Watch borné et soumis à confirmation ; ajoute un contrôle vocal directement sur ce panneau tactile.
- **[HYDRA-UMC-LOCAL-TECHNICIAN](https://github.com/JuanenRac/HYDRA-UMC-LOCAL-TECHNICIAN)** — technicien de maintenance IA local et à portes de politique pour l'écosystème lui-même - observe, diagnostique et propose des corrections ; les deux niveaux de risque les plus élevés ne sont délibérément pas encore implémentés.

**Fait Également Partie de l'Écosystème**

*Matériel & Plateforme de Base*
- **[HYDRA-UMC](https://github.com/JuanenRac/HYDRA-UMC)** — la conception de la carte mère du bras robotique : hôte NVIDIA Jetson Orin NX + STM32H757 double cœur (la CM5 reste le banc pilote), destinée à coordonner jusqu'à 8 bras-outils via CAN-OTA/SPI-OTA (firmware à un stade précoce ; aucune carte assemblée pour l'instant).
- **[HYDRA-UMC-OS](https://github.com/JuanenRac/HYDRA-UMC-OS)** — couche produit reproductible sur Raspberry Pi OS pour le CM5 : agent en lecture seule, config/profils validés, provisionnement WiFi de premier contact.
- **[HYDRA-UMC-SDK](https://github.com/JuanenRac/HYDRA-UMC-SDK)** — le contrat JSON-Schema partagé et la barrière logicielle de contrôle des jobs contre laquelle chaque bridge valide ses commandes (pas une fonction de sécurité certifiée).
- **[HYDRA-UMC-CONNECTOR-HUB](https://github.com/JuanenRac/HYDRA-UMC-CONNECTOR-HUB)** — registre déclaratif et validateur de manifestes d'adaptateur pour les connecteurs de machines externes ; étend la propre idée de contrat du SDK aux machines externes sans remplacer les projets de passerelle industrielle.

*Backend Central & Clients*
- **[HYDRA-UMC-EDITOR-URDF](https://github.com/JuanenRac/HYDRA-UMC-EDITOR-URDF)** — créateur/éditeur graphique de bureau pour URDF qui envoie les modèles terminés vers le propre catalogue de STUDIO.
- **[HYDRA-UMC-EDITOR-STL](https://github.com/JuanenRac/HYDRA-UMC-EDITOR-STL)** — éditeur de bureau de modèles STL, transformant/remplaçant/retirant/ajoutant de vraies pièces dans le même catalogue de modèles qu'édite aussi HYDRA-UMC-EDITOR-URDF.

*Plateforme d'Outils URTC*
- **[URTC](https://github.com/JuanenRac/URTC)** — firmware pour la carte physique Universal Robot Tool Controller, plus de 25 profils d'outil sur bus CAN.
- **[URTC-FLASHER](https://github.com/JuanenRac/URTC-FLASHER)** — outil de bureau à interface graphique pour flasher les cartes URTC, CAN-OTA plus SWD/JTAG puce complète.
- **[URTC-TESTER](https://github.com/JuanenRac/URTC-TESTER)** — outil de bureau de diagnostic CAN-bus en direct pour cartes URTC, un panneau par profil d'outil.
- **[URTC-WEB-STUDIO](https://github.com/JuanenRac/URTC-WEB-STUDIO)** — alternative basée navigateur à URTC-TESTER via la Web Serial API, sans installation locale.
- **[URTC-GATEWAY](https://github.com/JuanenRac/URTC-GATEWAY)** — passerelle devant le bus CAN d'URTC : liste d'identifiants autorisés, limite de débit et clé de session ; logiciel testé sur ordinateur, pas encore sur un bus réel.

*Nœud IA de Vision (Hailo-8)*
- **[HYDRA-UMC-VISION-NODE](https://github.com/JuanenRac/HYDRA-UMC-VISION-NODE)** — hub d'intégration pour le pipeline de vision Hailo-8, avec une vraie vérification de disponibilité matérielle par étape.
- **[HYDRA-UMC-DETECTION-HEF](https://github.com/JuanenRac/HYDRA-UMC-DETECTION-HEF)** — registre réel de modèles compilés avec vérification de chargement sécurisé par architecture Hailo/checksum.
- **[HYDRA-UMC-VISION-STREAMER](https://github.com/JuanenRac/HYDRA-UMC-VISION-STREAMER)** — générateur réel de pipeline GStreamer + config MediaMTX, avec une vraie frontière d'intégration HailoRT.
- **[HYDRA-UMC-VISUAL-SERVOING-API](https://github.com/JuanenRac/HYDRA-UMC-VISUAL-SERVOING-API)** — loi de correction Position-Based Visual Servoing avec autorisation conditionnée à l'état de zone ; pas encore d'estimation de pose par caméra.
- **[HYDRA-UMC-SAFETY-ZONES](https://github.com/JuanenRac/HYDRA-UMC-SAFETY-ZONES)** — logique v0 de violation de zone, de fraîcheur de calibration et de demande d'E-STOP qui lit les positions d'objets dans un fichier ; aucun détecteur ne l'alimente et aucun E-STOP physique n'y est encore relié.

*Nœud IA Cognitif (Hailo-10)*
- **[HYDRA-UMC-VLA-ENGINE](https://github.com/JuanenRac/HYDRA-UMC-VLA-ENGINE)** — vrai encodage/décodage de jetons d'action et génération de trajectoire pour un modèle Vision-Language-Action.
- **[HYDRA-UMC-SEMANTIC-PLANNER](https://github.com/JuanenRac/HYDRA-UMC-SEMANTIC-PLANNER)** — vraie décomposition de tâches basée sur des règles et récupération sémantique d'erreurs sur les codes d'erreur MCU.
- **[HYDRA-UMC-DOCS-QA](https://github.com/JuanenRac/HYDRA-UMC-DOCS-QA)** — vraie recherche documentaire TF-IDF (bibliothèque standard uniquement) sur les propres documents Markdown de cet écosystème.

*Orchestration & Essaim*
- **[HYDRA-UMC-ORCHESTRATOR](https://github.com/JuanenRac/HYDRA-UMC-ORCHESTRATOR)** — hub d'intégration avec un vrai contrat de rapport de santé gRPC/Protobuf et une machine à états de mission.
- **[HYDRA-UMC-JOB-DISPATCHER](https://github.com/JuanenRac/HYDRA-UMC-JOB-DISPATCHER)** — vraie file de tâches basée sur la priorité avec déduplication, via une vraie API HTTP.
- **[HYDRA-UMC-NODE-HEALING](https://github.com/JuanenRac/HYDRA-UMC-NODE-HEALING)** — vrai chien de garde de santé de flotte basé sur gRPC, avec retry/backoff et détection d'incohérence d'identité.
- **[HYDRA-UMC-PATH-PLANNER-3D](https://github.com/JuanenRac/HYDRA-UMC-PATH-PLANNER-3D)** — vrai planificateur de trajectoire 3D basé sur RRT, avec vraie validation des collisions obstacle/espace de travail.
- **[HYDRA-UMC-SWARM-SYNC](https://github.com/JuanenRac/HYDRA-UMC-SWARM-SYNC)** — vraie synchronisation d'état CRDT LWW-Element-Map, testée par propriétés pour la convergence multi-cellule.

*Jumeau Numérique & Simulation*
- **[HYDRA-UMC-TWIN](https://github.com/JuanenRac/HYDRA-UMC-TWIN)** — hub d'intégration pour le moteur de jumeau numérique, avec un vrai contrat de synchronisation par compatibilité de version.
- **[HYDRA-UMC-HIL-BRIDGE](https://github.com/JuanenRac/HYDRA-UMC-HIL-BRIDGE)** — routeur hardware-in-the-loop avec un verrouillage logiciel de collision entre simulation et matériel réel (testé sans matériel réel).
- **[HYDRA-UMC-PHYSICS-REPLICA](https://github.com/JuanenRac/HYDRA-UMC-PHYSICS-REPLICA)** — vraie cinématique directe et validation des limites articulaires sur un vrai sous-ensemble URDF.
- **[HYDRA-UMC-SYNTHETIC-DATA-GEN](https://github.com/JuanenRac/HYDRA-UMC-SYNTHETIC-DATA-GEN)** — vrai générateur procédural de scènes 2D avec export d'annotations YOLO/COCO.

*Données & Analytique*
- **[HYDRA-UMC-DATALAKE](https://github.com/JuanenRac/HYDRA-UMC-DATALAKE)** — vrai magasin de séries temporelles basé sur sqlite3, avec une vraie API HTTP d'ingestion/requête.
- **[HYDRA-UMC-ANOMALY-DETECTOR](https://github.com/JuanenRac/HYDRA-UMC-ANOMALY-DETECTOR)** — vrai détecteur d'anomalies FFT + ligne de base statistique, avec surveillance de dérive.
- **[HYDRA-UMC-PRODUCTION-REPORTS](https://github.com/JuanenRac/HYDRA-UMC-PRODUCTION-REPORTS)** — vrai calcul OEE/disponibilité sur l'historique de DATALAKE, avec export CSV reproductible.
- **[HYDRA-UMC-TELEMETRY-COLLECTOR](https://github.com/JuanenRac/HYDRA-UMC-TELEMETRY-COLLECTOR)** — vrai pipeline d'ingestion CAN/WebSocket vers DATALAKE, avec déduplication par séquence.

*Passerelle Industrielle*
- **[HYDRA-UMC-GATEWAY-INDUSTRIAL](https://github.com/JuanenRac/HYDRA-UMC-GATEWAY-INDUSTRIAL)** — hub d'intégration relayant vers les protocoles industriels, avec une vraie couche de liste blanche de commandes/contre-pression.
- **[HYDRA-UMC-OPCUA-SERVER](https://github.com/JuanenRac/HYDRA-UMC-OPCUA-SERVER)** — vrai espace d'adressage OPC-UA, vérifié avec une vraie session client du protocole binaire.
- **[HYDRA-UMC-MQTT-BROKER](https://github.com/JuanenRac/HYDRA-UMC-MQTT-BROKER)** — vrai broker MQTT avec authentification par client optionnelle et ACL de sujets.
- **[HYDRA-UMC-MTCONNECT-ADAPTER](https://github.com/JuanenRac/HYDRA-UMC-MTCONNECT-ADAPTER)** — vrais points de terminaison XML MTConnect `/probe` et `/current`, avec sortie en mode dégradé.

*Outils Complémentaires & Opérations de l'Écosystème*
- **[HYDRA-UMC-DASHBOARD-AI](https://github.com/JuanenRac/HYDRA-UMC-DASHBOARD-AI)** — panneaux Smart Summaries et Anomaly Highlighting sur DATALAKE/ANOMALY-DETECTOR, avec un repli statistique honnête.
- **[HYDRA-UMC-TOOL-CLI](https://github.com/JuanenRac/HYDRA-UMC-TOOL-CLI)** — CLI de flotte avec un vrai contrat de codes de sortie stable, un vrai client en direct de la propre API de HYDRA-UMC-SERVER.
- **[URTC-SMART-RACK](https://github.com/JuanenRac/URTC-SMART-RACK)** — firmware pour un rack de montage de cartes avec décodage réel d'ID d'outil et logique de préchauffage Smart Idle.
- **[URTC-VISION-TOOL](https://github.com/JuanenRac/URTC-VISION-TOOL)** — firmware plus un vrai compagnon de vision Python pour une tête d'outil d'inspection thermique/RGB.
- **[HYDRA-UMC-UPDATER](https://github.com/JuanenRac/HYDRA-UMC-UPDATER)** — outil administratif de bureau qui découvre, clone et met à jour chaque dépôt de cet écosystème.
- **[HYDRA-UMC-OS-REBUILDER](https://github.com/JuanenRac/HYDRA-UMC-OS-REBUILDER)** — outil de bureau Windows/Linux qui construit une image de la CM5 prête à graver, préchargée avec les versions les plus actuelles de l'écosystème, avec une configuration de premier démarrage Wi-Fi/utilisateur/SSH façon Raspberry Pi Imager.
- **[HYDRA-UMC-OPS-AGENT](https://github.com/JuanenRac/HYDRA-UMC-OPS-AGENT)** — coordinateur d'incidents de maintenance : un rôle edge à faible privilège collecte un instantané d'inventaire/santé assaini, un rôle control-plane le rend en lecture seule et demande à un fournisseur d'IA de suggérer un diagnostic - n'applique jamais de correctif ni ne déploie rien.
- **[HYDRA-UMC-DEV-SERVER](https://github.com/JuanenRac/HYDRA-UMC-DEV-SERVER)** — hôte de développement reproductible (Raspberry Pi 5 / CM5) qui héberge le code source de l'écosystème et exécute des tâches de compilation/test délimitées via une file d'attente durable ; un rôle de développement dédié, explicitement distinct d'un CM5 opérationnel.

## 📚 Documentation

Où lire la suite :

* [Base de sécurité de l'écosystème](https://github.com/JuanenRac/HYDRA-UMC-DOCS/blob/main/docs/SECURITY_BASELINE.md)
* [Modèle de menaces de l'écosystème](https://github.com/JuanenRac/HYDRA-UMC-DOCS/blob/main/docs/THREAT_MODEL.md)
* [Journal des modifications de ce dépôt](CHANGELOG.md)
* [Licence de ce dépôt](LICENSE.md)

## 🤝 Contribuer et communauté

* Avant une pull request, exécutez `HYDRA_UMC_CI=1 py -3 tools/ci_validate.py` (ou `HYDRA_UMC_CI=1 python3 tools/ci_validate.py`) : il doit afficher `CI_VALIDATION=PASS`. N'exécutez pas `build.sh` ni `build.bat` pour cette vérification ; compiler n'est pas vérifier.
* Les huit README sont écrits à partir d'une source unique dans HYDRA-UMC-DOCS ; ne les modifiez pas à la main. Changez la source et réécrivez-les avec `tools/make_readmes.py`.
* N'affirmez pas dans un README ce qui n'a pas tourné : écrivez « simulé » ou « non essayé sur matériel » quand c'est la vérité.
* Voir [CONTRIBUTING.md](CONTRIBUTING.md), le [code de conduite](CODE_OF_CONDUCT.md), [SECURITY.md](SECURITY.md) et [SUPPORT.md](SUPPORT.md).

## 👤 AUTEUR

**JuanenRac (Electro Hobby 3D)** · electrohobby3d@gmail.com

## 📜 LICENCE

GPL-3.0-or-later - [LICENSE](LICENSE).
