[English](../README.md) | [Українська](README.uk.md) | [简体中文](README.zh-CN.md) | [繁體中文](README.zh-TW.md) | [Español](README.es.md) | [Português (Brasil)](README.pt-BR.md) | **Français** | [Polski](README.pl.md) | [Türkçe](README.tr.md) | [Română](README.ro.md) | [Русский](README.ru.md)

# Counter-Strike 1.6 pour Mac

Counter-Strike 1.6 en natif sur les Mac d’aujourd’hui, Apple Silicon (M1 et plus récents) et Intel. Le jeu classique avec les menus de l’ancien Steam, la connexion Steam pour les serveurs réservés à Steam et une liste de serveurs nettoyée du spam et des faux serveurs : vous ne voyez que les vrais.

<p align="center"><img src="../screenshots/notepad.gif" width="268" alt="Counter-Strike - Notepad"></p>

<p align="center">
  <b><a href="https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg">Télécharger Counter-Strike-Mac.dmg</a></b> (45 MB)
  &nbsp;·&nbsp; macOS 11 ou plus récent &nbsp;·&nbsp; <a href="https://github.com/v4lstspolicija/cs16-mac/releases">Toutes les versions</a>
</p>

Il vous faut votre propre copie de Counter-Strike 1.6 sur Steam : voir « Ce qu’il vous faut ».

## Fonctionnalités

- **Natif sur Apple Silicon et Intel.** Pas de Windows, pas d’émulateur, pas de Wine. macOS 11 Big Sur et plus récent.
- **Installation facile.** Trouve tout seul le jeu dans Steam sur votre Mac. Pas de Steam sur le Mac ? Téléchargez les fichiers du jeu depuis Steam directement dans l’installateur, ou choisissez un dossier ou un .zip (aussi depuis un PC Windows).
- **Le look de l’ancien Steam.** Menu principal, options, console et navigateur de serveurs comme Counter-Strike sur Steam à l’époque.
- **Une liste de serveurs sans spam.** La liste normale des serveurs Counter-Strike est pleine de spam : copies de vrais serveurs, faux joueurs et serveurs qui vous envoient ailleurs. Tout cela est retiré chaque jour, vous ne voyez que de vrais serveurs.
- **Connexion Steam** pour les serveurs qui n’acceptent que les joueurs Steam.
- **Jouez hors ligne contre des bots** ou hébergez votre propre partie.
- **Chat vocal** avec le micro du Mac.
- **Pensé pour le Mac :** F1–F12 servent de touches de jeu, texte net sur écran Retina, et les raccourcis du Mac reviennent dès que vous ouvrez le menu.
- **11 langues**, dont le français.
- **Plein d’options :** viseur, HUD, radar, vidéo, touches, son, statut Discord.
- **Vos réglages sont gardés** quand vous installez une nouvelle version.

## Captures d’écran

| | |
|---|---|
| ![](../screenshots/choose-class.jpg) | ![](../screenshots/chat-console.jpg) |
| ![](../screenshots/server-browser.jpg) | ![](../screenshots/options.jpg) |

## Ce qu’il vous faut

- Un Mac avec **macOS 11 Big Sur ou plus récent**.
- **Counter-Strike 1.6 sur Steam.** Ce téléchargement n’est que le programme qui lance le jeu : les cartes, modèles et sons viennent de votre propre copie.
  1. Achetez **Counter-Strike** sur [Steam](https://store.steampowered.com/app/10/CounterStrike/) si vous ne l’avez pas encore.
  2. Installez Steam pour Mac, connectez-vous et installez Counter-Strike depuis votre bibliothèque. Peu importe qu’il ne se lance pas depuis Steam sur un Mac récent : seuls ses fichiers sont nécessaires.

## Installation

1. Téléchargez **[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)** et ouvrez-le.
2. Glissez **Counter-Strike** dans **Applications**.
3. Ouvrez **Counter-Strike** depuis Applications.

### La première fois : « Apple n’a pas pu vérifier… »

L’app n’a pas été vérifiée par Apple, donc macOS bloque le premier lancement. Pour l’autoriser, une seule fois :

1. Cliquez sur **OK** dans le message.
2. Ouvrez **Réglages Système** > **Confidentialité et sécurité**.
3. Descendez. À côté de *« Counter-Strike » a été bloqué*, cliquez sur **Ouvrir quand même**.
4. Saisissez le mot de passe du Mac, puis cliquez encore sur **Ouvrir quand même**.

Sur macOS 14 ou plus ancien, vous pouvez aussi faire un clic droit (Contrôle-clic) sur l’app, choisir **Ouvrir**, puis **Ouvrir** encore. Ensuite elle s’ouvre normalement.

### Installateur

Le premier lancement affiche la fenêtre d’installation. Choisissez d’où viennent les fichiers du jeu :

- **Steam sur ce Mac** : trouvé tout seul quand Counter-Strike est installé dans Steam. Jeux sur un autre disque ? Cliquez sur **Trouver Steam…**.
- **Télécharger…** (à côté de « Steam sur ce Mac ») : télécharge les fichiers du jeu depuis Steam avec votre compte. Vous vous connectez en scannant un code QR avec l’app Steam du téléphone.
- **Fichiers du jeu (.zip ou dossier)** : un dossier Half-Life ou Counter-Strike 1.6, par exemple copié d’un PC Windows, ou un .zip de celui-ci.

Cliquez sur **Installer**, attendez environ une minute, puis **Jouer**. La prochaine fois, ouvrez simplement Counter-Strike. Une nouvelle version affiche à nouveau l’installateur ; vos réglages sont gardés.

### Autorisations

Le jeu peut demander une fois :

- **Micro** : seulement pour le chat vocal. Vous pouvez refuser.
- **Connexions réseau entrantes** : cliquez sur **Autoriser** (nécessaire pour le réseau local et pour héberger).

Rien d’autre : pas d’accessibilité, pas d’enregistrement d’écran, pas de droits administrateur.

## Serveurs réservés à Steam

Certains serveurs n’acceptent que les joueurs connectés à Steam. Pour eux, gardez Steam ouvert avec le compte qui possède le jeu et activez **Options > Extras > Me connecter aux serveurs avec mon compte Steam (Steam doit être lancé)**.

## Désinstaller

Glissez Counter-Strike d’Applications vers la Corbeille. Les fichiers du jeu et les réglages sont dans `~/Library/Application Support/Xash3D`. Supprimez aussi ce dossier pour tout enlever.

---

Fonctionnement, code source et remerciements : dans le [README en anglais](../README.md#why-a-server-list-without-fake-servers).

*Ceci est une traduction. La version la plus récente est toujours le [README en anglais](../README.md).*

## Avertissement

Ceci est un projet de fans non officiel. Il n’est ni créé, ni soutenu, ni lié à Valve. Counter-Strike, Half-Life et Steam sont des marques de Valve Corporation, utilisées ici seulement pour dire quel jeu il lance. Ce téléchargement ne contient aucun fichier de jeu Valve : il vous faut votre propre copie de Counter-Strike 1.6 sur [Steam](https://store.steampowered.com/app/10/CounterStrike/).
