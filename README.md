# Counter-Strike 1.6 for Mac

Counter-Strike 1.6 running natively on today's Macs, on both Apple Silicon (M1 and newer) and
Intel. You get the classic game with old Steam style menus, Steam login for Steam-only servers and
a server browser without fake servers.

## Screenshots

| | |
|---|---|
| ![Main menu](screenshots/1-main-menu.jpg)<br>Main menu with the old Steam look | ![Server browser](screenshots/2-server-browser.jpg)<br>Server browser without fake servers |
| ![Options: Multiplayer](screenshots/3-options-multiplayer.jpg)<br>Options: name, spray, crosshair, weapon position | ![Options: Video](screenshots/4-options-video.jpg)<br>Options: video |
| ![Options: Extras](screenshots/5-options-extras.jpg)<br>Options: language, HUD, radar, server list | ![About](screenshots/6-about.jpg)<br>About |
| ![How to spot a fake server](screenshots/7-fake-server-tips.jpg)<br>How to spot a fake server | |

## Before you start: you need Counter-Strike 1.6

This download is only the program that runs the game. **It does not include the game itself.**
The maps, models, sounds and everything else come from your own copy of Counter-Strike 1.6:

1. Buy **Counter-Strike** (1.6) on [Steam](https://store.steampowered.com/app/10/CounterStrike/),
   if you don't own it yet.
2. Install Steam for Mac, log in, and install Counter-Strike from your Library. It doesn't matter
   if it won't start from Steam on your Mac: only its files are needed.
3. Then install this app (below). Its setup finds the game in Steam by itself.

No Steam on the Mac? You can also point the setup to a Half-Life or Counter-Strike 1.6 folder,
for example one copied from your Windows PC.

You need **macOS 11 Big Sur or newer**. To play on Steam-only servers, Steam must be running and
logged in with the account that owns the game.

## Download

**[Counter-Strike-Mac.dmg](https://github.com/v4lstspolicija/cs16-mac/releases/latest/download/Counter-Strike-Mac.dmg)**
(55 MB). All versions are on the [Releases](https://github.com/v4lstspolicija/cs16-mac/releases) page.

## Install

1. Open `Counter-Strike-Mac.dmg`.
2. Drag **Counter-Strike** into **Applications**.
3. Open **Counter-Strike** from Applications.

### The first time: "Apple could not verify..."

The app isn't checked by Apple, so the first start is blocked. To allow it, once:

1. Click **Done** in the message.
2. Open **System Settings** > **Privacy & Security**.
3. Scroll down. Next to *"Counter-Strike" was blocked*, click **Open Anyway**.
4. Enter your Mac password, then click **Open Anyway** again.

On macOS 14 or older you can instead right-click (Control-click) the app, choose **Open**, then
**Open** again.

After that it opens normally.

## Setup

The first start shows the setup window. Pick where your game files are:

- **Steam on this Mac**: found by itself when Counter-Strike is installed in Steam. If your
  Steam games are on another disk, click **Find Steam…**. Steam login in the game gets turned
  on for you.
- **Game files (.zip or folder)**: a Half-Life or Counter-Strike 1.6 folder, or a package
  of the game files.

Click **Install**, wait about a minute, then **Play**. Next time just open Counter-Strike.
Installing a new version shows the setup again; your settings are kept.

## Permissions

The game may ask once for:

- **Microphone**: only for voice chat in game. Say no if you don't want it.
- **Incoming network connections**: click **Allow** (needed to play on a local network or to
  host a game).

Nothing else is needed: no Accessibility, no screen recording, no admin rights. While you play,
the game makes the F1–F12 keys work as game keys and switches off Mac shortcuts like
Mission Control. Everything goes back to normal when you open the menu or switch apps.

## Playing on Steam servers

Some servers only let in players logged in with Steam. For those, keep Steam open and logged in,
and turn on **Options > Extras > Log in to servers with my Steam account**.

## Remove

Drag Counter-Strike from Applications to the Trash. Your game files and settings are in
`~/Library/Application Support/Xash3D`. Delete that folder too to remove everything.

## Why a server list without fake servers

If you open the server browser of plain Counter-Strike 1.6 today, most of what you see isn't real.
Valve's master server lists well over 100,000 Counter-Strike 1.6 servers, and most of them are fakes:

- **Copies:** hundreds of entries with the name of a popular server, all pointing somewhere else.
- **Fake players:** servers that show "28/32 players" with bots that pretend to be people, so
  the server looks busy and sorts to the top.
- **Proxies:** addresses that pass you on to a different server than the one you clicked, often
  an advertising server.

Real community servers get lost in all of that. So this game uses its own list, built from Valve's
master server every day with the fakes taken out. Servers that show their bots honestly are kept,
and you can hide them with a filter. How the list is built is explained in
[cs16-server-list](https://github.com/v4lstspolicija/cs16-server-list), and you can build your
own list there too.

## Source code

See the [source](source) folder: the changes to Xash3D FWGS and CS16Client, the setup window,
the Steam helper and the build scripts.

## How it works

This is not a port made from Valve's code. It is built on two open source projects that recreate the
Half-Life engine and the Counter-Strike client, with changes so they run and feel right on a Mac.
The game itself (maps, models, sounds) still comes from your own copy of Counter-Strike 1.6.

### What's inside the app

`Counter-Strike.app` holds only programs, no game files:

- **xash3d** and **libxash.dylib**: the engine, [Xash3D FWGS](https://github.com/FWGS/xash3d-fwgs).
  It loads maps, draws the game with OpenGL, plays sound and handles the network. Built as a
  universal program, so it runs natively on both Apple Silicon and Intel.
- **cs16**: the Counter-Strike client, [CS16Client](https://github.com/FWGS/cs16-client): HUD,
  scoreboard, weapons, the buy menu and everything else that is Counter-Strike rather than Half-Life.
- **libmenu.dylib**: the main menu and server browser, [mainui_cpp](https://github.com/FWGS/mainui_cpp),
  redrawn in the old Steam style.
- **cs16_setup**: the setup window you see on the first start.
- **steam_broker**: the helper for logging in to Steam-only servers.
- **server_list**: builds the server list from Steam when you use your own Steam Web API key.
- **steam_servers_builtin.txt**: a server list that comes with the app, used until a fresh one is
  downloaded.

### The first start

The setup window copies the game files into `~/Library/Application Support/Xash3D`:

1. It looks for Counter-Strike in Steam on this Mac. You can also pick a Half-Life or
   Counter-Strike 1.6 folder (for example one copied from a Windows PC) or a .zip of one.
2. It copies only the game content: maps, models, sounds, sprites. Windows and Linux programs
   and other people's settings are left out.
3. It adds this version's own files on top: menus, settings and fixes.
4. It never touches your own settings, so installing a new version keeps your keys, name and options.

The first time you play, the game loads Counter-Strike's default keys, like the original does.

### Finding servers

Valve's server list is full of fake servers: copies of real servers' names, fake players and proxies.
The **Internet** tab uses a cleaned list:

1. The list comes from [cs16-server-list](https://github.com/v4lstspolicija/cs16-server-list).
   GitHub rebuilds it every day from Valve's master server, drops server farms and copies, then asks
   every remaining server for its players and drops fake players and servers that switch names.
2. The game downloads it at most once every 10 minutes and keeps the last good copy if the download
   fails. The address is in `~/Library/Application Support/Xash3D/steam_list_url.txt`, so you can
   add your own list.
3. If you have your own Steam Web API key, put it in **Options > Advanced**. The game then builds the
   list itself on your Mac with the same rules, and the key never leaves your Mac.
4. Then the game asks each server for its name, map and players, like the original server browser.

The filters can hide servers with bots and Russian and Romanian servers.

### Steam-only servers

Some servers only let in players with a real Steam login. With **Options > Extras > Log in to
servers with my Steam account** turned on:

1. `steam_broker` starts next to the game. It uses the Steam app that's already on your Mac,
   through Valve's own Steam library from your Half-Life folder. No Steam code comes with this game.
2. When you join a server, the game asks the broker for a login ticket, and the broker gets it from
   Steam, the same way the Windows game does.
3. The broker only talks to the game on your own Mac and quits when the game quits.

Steam must be running and logged in with an account that owns Counter-Strike.

### Mac changes in the engine

- **Keys:** F1 to F12 work as game keys while you play, and Mac shortcuts like Mission Control are
  switched off only during play. Everything goes back to normal in the menu or when you switch apps.
- **Text:** chat, console and menus use the Mac's own fonts, so text is sharp on Retina screens.
- **Voice chat:** uses the Mac microphone. macOS asks once for permission.
- **Fixes:** smaller fixes for sprays, sprites, the net graph, effects and the console.

### Files on your Mac

| What | Where |
|---|---|
| The app | `/Applications/Counter-Strike.app` |
| Game files, settings, downloads | `~/Library/Application Support/Xash3D` |
| Your settings | `~/Library/Application Support/Xash3D/cstrike/config.cfg` |
| Server list sources | `~/Library/Application Support/Xash3D/steam_list_url.txt` |
| Your own Steam Web API key (optional) | `~/Library/Application Support/Xash3D/cstrike/steam_api_key.txt` |

### Building it yourself

All the code is in [source](source) and in the `mac` branch of the forks listed there. The build
needs a Mac with Xcode's command line tools. `make-dist.sh` makes a clean copy of the app and game
folder, and `make-installer.sh` makes the .dmg.


## Credits

This game stands on the work of many people. Thank you:

- **[Xash3D FWGS](https://github.com/FWGS/xash3d-fwgs)**: the engine, by Alibek Omarov
  (a1batross) and the FWGS team, based on the original Xash3D by Uncle Mike.
- **[CS16Client](https://github.com/FWGS/cs16-client)**: the Counter-Strike client, by
  Velaron (Bohdan Shulyar), Vladislav Sukhov and the FWGS team.
- **[mainui_cpp](https://github.com/FWGS/mainui_cpp)**: the menu, by the FWGS team.
- **[ReGameDLL_CS](https://github.com/rehlds/ReGameDLL_CS)**: the game rules for playing offline
  and hosting, by the ReHLDS team, in the
  [version prepared for CS16Client](https://github.com/Vladislav4KZ/ReGameDLL_CS).
- **[SDL](https://www.libsdl.org/)**, **[FreeType](https://freetype.org/)** and
  **[ANGLE](https://chromium.googlesource.com/angle/angle)**: windows, input, fonts and graphics.
- **[DB-IP](https://db-ip.com/)**: the country database for the server filters
  (IP Geolocation by DB-IP, CC BY 4.0).
- **[fakeservers.link](https://fakeservers.link/)**: the rules for spotting fake servers.

The engine and client are free software under their own licenses (Xash3D FWGS: GPL v3).
The source code of every change is in [source](source).

Counter-Strike, Half-Life and Steam are trademarks of Valve Corporation. This project is made by
fans and is not made by, supported by or connected to Valve.
