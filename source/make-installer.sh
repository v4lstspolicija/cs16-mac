#!/bin/zsh
# Builds the installers in $R/installers:
#   Counter-Strike-Mac.dmg              the app; game files from Steam, the package or a chosen folder
#   Counter-Strike-Mac-full.dmg         the same with the game files inside (the setup's "Included")
#   Counter-Strike-game-files.zip       the game files alone (the setup's "Game files package"):
#                                       put it where installer/content_url.txt points (Download button)
# The app's first start opens the setup window (installer/cs16_setup.m): game files + this
# version's own files (Resources/overlay), with music (installer/music) and the picture
# (~/drbs/mac.png, also shown in the game's Options > Extras).
set -e
R=${0:A:h}
ST="$HOME/Library/Application Support/Steam/steamapps/common/Half-Life"
OUT="$R/installers"
STAGE="$R/installer-stage"
NAME="Counter-Strike"
ART="$HOME/drbs/mac.png"

# SDL2.framework belongs in Contents/Frameworks (in MacOS the bundle can't be signed): the engine
# finds it there by an extra library search path. Then everything ad-hoc signed, inside out.
# Before signing: drop debug info and local symbols (they hold build folder paths), then make
# sure nothing personal is left in any program: no home folder path, user name or computer name.
clean_binaries() {
	local f
	for f in "$1"/**/*(.N); do
		file "$f" | grep -q Mach-O || continue
		# a library's own name is its build folder path: the game opens them itself (dlopen), so a
		# plain name is enough (nothing links to them by that path)
		if otool -D "$f" 2>/dev/null | tail -n +2 | grep -q -F "$HOME"; then
			install_name_tool -id "@rpath/${f:t}" "$f" 2>/dev/null
		fi
		strip -S -x "$f" 2>/dev/null || true
	done
	local who=("$HOME" "$(id -un)" "$(scutil --get ComputerName 2>/dev/null)" "$(scutil --get LocalHostName 2>/dev/null)" "$(hostname -s)")
	local w bad=0
	for w in $who; do
		[ ${#w} -ge 3 ] || continue
		for f in "$1"/**/*(.N); do
			file "$f" | grep -q Mach-O || continue
			if LC_ALL=C grep -a -q -F -- "$w" "$f"; then echo "personal info \"$w\" in ${f#$1/}"; bad=1; fi
		done
	done
	[ $bad = 0 ] || { echo "Stopped: rebuild the engine and the client first, then run this again."; exit 1; }
}

sign_app() {
	local A="$1" M="$1/Contents/MacOS"
	xattr -cr "$A"
	if [ -d "$M/SDL2.framework" ]; then
		mkdir -p "$1/Contents/Frameworks"; mv "$M/SDL2.framework" "$1/Contents/Frameworks/"
	fi
	# always (a freshly built engine doesn't have it): without it the engine can't load SDL2 and
	# the game doesn't start ("Unable to load libxash.dylib")
	for b in "$M/xash3d" "$M/libxash.dylib"; do
		otool -l "$b" | grep -q "@loader_path/../Frameworks" || install_name_tool -add_rpath @loader_path/../Frameworks "$b"
	done
	if ! otool -l "$M/libxash.dylib" | grep -q "@loader_path/../Frameworks"; then
		echo "Stopped: libxash.dylib can't find SDL2 (no Frameworks search path)"; exit 1
	fi
	# the standard framework layout (links, not copies; no headers)
	local F="$1/Contents/Frameworks/SDL2.framework"
	if [ ! -L "$F/Versions/Current" ]; then
		rm -rf "$F/Versions/Current" "$F/SDL2" "$F/Resources" "$F/Headers" "$F/Versions/A/Headers" "$F/Versions/A/_CodeSignature"
		ln -s A "$F/Versions/Current"; ln -s Versions/Current/SDL2 "$F/SDL2"; ln -s Versions/Current/Resources "$F/Resources"
	fi
	codesign --force -s - "$F"
	# the game libraries in Resources (overlay, gamefiles) too: clean_binaries changed them, and macOS
	# kills the game when it loads a library whose signature no longer matches
	for b in "$1"/Contents/Resources/**/*(.N); do
		file "$b" | grep -q Mach-O && codesign --force -s - "$b"
	done
	for b in "$M"/*(.N) "$M"/angle/*(.N); do
		file "$b" | grep -q Mach-O && codesign --force -s - "$b"
	done
	codesign --force -s - "$A"
	codesign --verify --strict "$A"
}

make_dmg() { # $1: name, $2: folder with the app
	ln -sfn /Applications "$2/Applications"
	rm -f "$OUT/$1.dmg"
	hdiutil create -quiet -volname "$NAME" -srcfolder "$2" -fs HFS+ -format UDZO -imagekey zlib-level=9 -ov "$OUT/$1.dmg"
	rm -f "$2/Applications"
}

# the picture: the game's Options > Extras shows it too
[ -f "$ART" ] && cp "$ART" "${SRC_DATA:-$HOME/Library/Application Support/Xash3D}/cstrike/resource/mac.png"
# About's animated picture (installer/art/about: the pictures and about.txt)
if [ -d "$R/installer/art/about" ]; then
	AB="${SRC_DATA:-$HOME/Library/Application Support/Xash3D}/cstrike/resource/about"
	rm -rf "$AB"; mkdir -p "$AB"; cp "$R/installer/art/about/"* "$AB/"
fi

"$R/make-dist.sh"
D="$R/dist/Xash3D"

# the setup window (universal, macOS 10.13+)
clang -fobjc-arc -O2 -Wall -arch arm64 -arch x86_64 -mmacosx-version-min=10.13 \
	"$R/installer/cs16_setup.m" -framework AppKit -framework AVFoundation -o "$R/installer/cs16_setup"

rm -rf "$STAGE"; mkdir -p "$STAGE/app" "$OUT"
APP="$STAGE/app/$NAME.app"
cp -R "$R/dist/"*.app(N[1]) "$APP"
cp "$R/installer/cs16_setup" "$APP/Contents/MacOS/cs16_setup"
mkdir -p "$APP/Contents/Resources/music" "$APP/Contents/Resources/setup"
# the public (GitHub) download: only the free song (installer/music_public); the full one adds installer/music
cp "$R/installer/music_public/"*(N) "$APP/Contents/Resources/music/" 2>/dev/null || true
[ -f "$ART" ] && cp "$ART" "$APP/Contents/Resources/setup/mac.png"
cp "$R/installer/content_url.txt"(N) "$APP/Contents/Resources/setup/" 2>/dev/null || true
# the setup window's texts in the game's languages (lang/make_setup.py)
mkdir -p "$APP/Contents/Resources/setup/lang"
cp "$R/lang/out/setup/"*.txt "$APP/Contents/Resources/setup/lang/"

# the name and the sharp icon (redrawn from the game's 32 px one: installer/art/icon1024.png)
P="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleName $NAME" "$P" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleName string $NAME" "$P"
/usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName $NAME" "$P" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :CFBundleDisplayName string $NAME" "$P"
# join links from websites: cs16://connect/host:port[/password] (engine CL_JoinLink)
/usr/libexec/PlistBuddy -c "Delete :CFBundleURLTypes" "$P" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :CFBundleURLTypes array" -c "Add :CFBundleURLTypes:0 dict" \
	-c "Add :CFBundleURLTypes:0:CFBundleURLName string 'Counter-Strike server link'" \
	-c "Add :CFBundleURLTypes:0:CFBundleURLSchemes array" \
	-c "Add :CFBundleURLTypes:0:CFBundleURLSchemes:0 string cs16" "$P"
# demos: double-clicking a .dem plays it (engine CL_PlayDroppedDemo)
/usr/libexec/PlistBuddy -c "Delete :CFBundleDocumentTypes" "$P" 2>/dev/null || true
/usr/libexec/PlistBuddy -c "Add :CFBundleDocumentTypes array" -c "Add :CFBundleDocumentTypes:0 dict" \
	-c "Add :CFBundleDocumentTypes:0:CFBundleTypeName string 'Counter-Strike demo'" \
	-c "Add :CFBundleDocumentTypes:0:CFBundleTypeRole string Viewer" \
	-c "Add :CFBundleDocumentTypes:0:LSHandlerRank string Default" \
	-c "Add :CFBundleDocumentTypes:0:CFBundleTypeExtensions array" \
	-c "Add :CFBundleDocumentTypes:0:CFBundleTypeExtensions:0 string dem" "$P"
IS="$STAGE/icon.iconset"; mkdir -p "$IS"
for s in 16 32 128 256 512; do
	sips -z $s $s "$R/installer/art/icon1024.png" --out "$IS/icon_${s}x${s}.png" >/dev/null
	sips -z $((s * 2)) $((s * 2)) "$R/installer/art/icon1024.png" --out "$IS/icon_${s}x${s}@2x.png" >/dev/null
done
ICON=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIconFile" "$P" 2>/dev/null || echo cs16)
iconutil -c icns "$IS" -o "$APP/Contents/Resources/${ICON%.icns}.icns"

# this version's own files: everything in the clean game folder that Steam's CS 1.6 doesn't have
# (or has differently): engine-side libraries, menus, configs, fixes, pictures, server list settings
OV="$APP/Contents/Resources/overlay"
mkdir -p "$OV"
( cd "$D" && find . -type f | sed 's|^\./||' ) | while IFS= read -r f; do
	if ! cmp -s "$D/$f" "$ST/$f" 2>/dev/null; then
		mkdir -p "$OV/${f:h}"; cp -p "$D/$f" "$OV/$f"
	fi
done

clean_binaries "$APP"
sign_app "$APP"

# without game files
make_dmg Counter-Strike-Mac "$STAGE/app"

# the game files package (one folder inside: valve, cstrike, ...)
rm -f "$OUT/Counter-Strike-game-files.zip"
mkdir -p "$STAGE/pkg"; ln -s "$D" "$STAGE/pkg/Counter-Strike game files"
( cd "$STAGE/pkg" && ditto -c -k --sequesterRsrc --keepParent "Counter-Strike game files/" "$OUT/Counter-Strike-game-files.zip" )

# with the game files (the "Included with this download" source)
mkdir -p "$STAGE/full"
cp -R "$APP" "$STAGE/full/"
rsync -a "$D/" "$STAGE/full/$NAME.app/Contents/Resources/gamefiles/"
cp "$R/installer/music/"*(N) "$STAGE/full/$NAME.app/Contents/Resources/music/" 2>/dev/null || true
sign_app "$STAGE/full/$NAME.app"
make_dmg Counter-Strike-Mac-full "$STAGE/full"

rm -rf "$STAGE"
rm -f "$OUT"/Counter-Strike-1.6-Mac*.dmg(N)
ls -lh "$OUT"
