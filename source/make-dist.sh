#!/bin/zsh
# Builds the clean copy of Counter-Strike 1.6 for Mac to ship, in $R/dist:
#   dist/Counter-Strike.app   the app (engine, launcher, server list builder, built-in list)
#   dist/Xash3D                   the game folder (~/Library/Application Support/Xash3D on the player's Mac)
# Only copies: the player's own folder is never changed. Left out: everything personal (settings,
# logs, demos, spray, server history, downloads, caches, backups), test leftovers, Windows / 32-bit
# libraries, Microsoft fonts (the menu reads them from macOS) and Valve's .res layout files.
set -e
R=${0:A:h}
SRC_APP="/Applications/Counter-Strike.app"; [ -d "$SRC_APP" ] || SRC_APP="/Applications/Counter-Strike 1.6.app"
SRC_DATA="${SRC_DATA:-$HOME/Library/Application Support/Xash3D}"
OUT="$R/dist"

rm -rf "$OUT"; mkdir -p "$OUT"

# --- the app
rsync -a --exclude '__pycache__' --exclude '*.pyc' --exclude '*.new' --exclude '.DS_Store' --exclude '/Contents/Resources/gamefiles' --exclude '/Contents/Resources/overlay' --exclude '/Contents/Resources/music' --exclude '/Contents/Resources/setup' --exclude '/Contents/_CodeSignature' \
	"$SRC_APP/" "$OUT/Counter-Strike.app/"

# --- refresh the built-in server list from the published (de-faked) list, so a fresh install
# starts with a current list even before its first download. Keep the shipped one if the fetch
# fails or looks wrong -- never ship an empty list.
BUILTIN="$OUT/Counter-Strike.app/Contents/Resources/steam_servers_builtin.txt"
LIST_URL="https://raw.githubusercontent.com/v4lstspolicija/cs16-server-list/main/steam_servers.txt"
tmp="$OUT/.builtin.tmp"
if curl -fsS --max-time 30 "$LIST_URL" 2>/dev/null | grep -E '^[0-9]{1,3}(\.[0-9]{1,3}){3}:[0-9]+$' > "$tmp" && [ "$(wc -l < "$tmp")" -ge 500 ]; then
	mv -f "$tmp" "$BUILTIN"
	echo "built-in server list refreshed: $(wc -l < "$BUILTIN" | tr -d ' ') servers"
else
	rm -f "$tmp"
	echo "WARNING: could not refresh built-in list, keeping the shipped one ($(wc -l < "$BUILTIN" 2>/dev/null | tr -d ' ') servers)"
fi

# --- the game folder
EX=(
	# top level: screenshots, logs, old backups, server downloads, HD link into the own Steam folder,
	# the old data-folder copy of filesystem_stdio (the app has it)
	--exclude '/*.png' --exclude '/*.log' --exclude '/old-mac-steam-files' --exclude '/settings-backup-*'
	--exclude '/cstrike_downloads' --exclude '/cstrike_hd' --exclude '/filesystem_stdio.dylib'
	--exclude '/fn_key_restore.plist' --exclude '/fkey_restore.txt' --exclude '/.setup_done' --exclude '.xash_id' --exclude '.*'
	# anywhere: caches, backups, logs, demos, screenshots, test files
	--exclude '.fontcache' --exclude '.DS_Store' --exclude '*.bak' --exclude '*.before-*' --exclude '*.new'
	--exclude '*.log' --exclude '*.dem' --exclude 'demoheader.tmp' --exclude 'scrshots' --exclude 'mt.cfg'
	--exclude 'mtloop.cfg' --exclude 'console_history.txt'
	# the player's own settings (the game makes them on first start from default.cfg)
	--exclude 'config.cfg' --exclude 'video.cfg' --exclude 'opengl.cfg' --exclude 'vfs.cfg'
	--exclude 'GameServerConfig.vdf' --exclude 'voice_ban.dt' --exclude 'custom.hpk'
	# spray and player colour (own picture: any png/jpg in logos; the stock lambda.bmp stays, the spray
	# fallback needs it), the Steam login status (holds the account name), Create Server choices
	--exclude '/cstrike/logos/*.png' --exclude '/cstrike/logos/*.jpg' --exclude 'remapped.*' --exclude '/cstrike/tempdecal.wad'
	--exclude 'steam_status.txt' --exclude 'user.scr' --exclude 'settings.scr'
	# server browser history and caches (the app's built-in list starts the list)
	--exclude 'avatars' --exclude 'buffer.dat' --exclude 'downloadurls.lst' --exclude 'motd_last.html'
	--exclude 'fake_servers_found.txt' --exclude 'friends_servers.txt' --exclude 'history_servers.lst'
	--exclude 'steam_servers.txt' --exclude 'steam_only_servers.txt' --exclude 'steam_servers_seen.txt'
	--exclude 'steam_list_refresh' --exclude 'steam_list.lock' --exclude 'maps.lst' --exclude 'xash_servers.txt'
	# touch screens (phones)
	--exclude 'touch_profiles'
	# Windows, Linux and 32-bit Mac (Steam) libraries: Xash3D uses the *_arm64 / *_amd64 ones
	--exclude '*.dll' --exclude '*.so' --exclude '/cstrike/cl_dlls/client.dylib' --exclude '/cstrike/dlls/cs.dylib'
	# YaPB bots: never loaded (New game's bots are ReGameDLL's), so not shipped
	--exclude '/cstrike/dlls/yapb_*' --exclude '/cstrike/addons/yapb'
	# Microsoft fonts: every Mac has them, the menu reads them from macOS
	--exclude '/cstrike/gfx/fonts/tahoma.ttf' --exclude '/cstrike/gfx/fonts/trebucbd.ttf'
	# Valve's VGUI layout files (not ours to ship; the menu has its own layouts)
	--exclude '*.res'
)
rsync -a "${EX[@]}" "$SRC_DATA/" "$OUT/Xash3D/"

# Create Server choices: the game's own untouched copies (the player's are rewritten by the menu)
for f in settings.scr user.scr; do
	for s in "$HOME/Library/Application Support/Steam/steamapps/common/Half-Life/cstrike/$f" "$R/installer/stock/$f"; do
		[ -f "$s" ] && { cp "$s" "$OUT/Xash3D/cstrike/$f"; break; }
	done
done

# blocked_servers.txt: the shipped one without the "reported by you" notes
if [ -f "$OUT/Xash3D/cstrike/blocked_servers.txt" ]; then
	sed -i '' 's|^// reported by you, |// reported |' "$OUT/Xash3D/cstrike/blocked_servers.txt"
fi

# --- checks: nothing from Homebrew, every Mac library for both Intel and Apple Silicon
bad=0
for f in "$OUT/Counter-Strike.app/Contents/MacOS/"{xash3d,*.dylib,steam_broker,server_list} \
	"$OUT/Xash3D/cstrike/cl_dlls/"*.dylib "$OUT/Xash3D/cstrike/dlls/"*.dylib "$OUT/Xash3D/valve/"*/*.dylib(N); do
	if otool -L "$f" | grep -q -E '/opt/homebrew|/usr/local/(opt|Cellar|lib)'; then echo "HOMEBREW: $f"; bad=1; fi
done
for f in "$OUT/Counter-Strike.app/Contents/MacOS/"{xash3d,*.dylib,steam_broker,server_list}; do
	lipo -archs "$f" | grep -q 'x86_64 arm64' || { echo "NOT UNIVERSAL: $f"; bad=1; }
done
for n in client menu; do for a in arm64 amd64; do [ -f "$OUT/Xash3D/cstrike/cl_dlls/${n}_$a.dylib" ] || { echo "MISSING ${n}_$a"; bad=1; }; done; done
for n in cs; do for a in arm64 amd64; do [ -f "$OUT/Xash3D/cstrike/dlls/${n}_$a.dylib" ] || { echo "MISSING ${n}_$a"; bad=1; }; done; done

du -sh "$OUT/Counter-Strike.app" "$OUT/Xash3D"
[ $bad = 0 ] && echo "dist OK: $OUT" || { echo "dist has problems"; exit 1; }
