#!/bin/bash
# Usage: ./install.sh WINEPREFIX
#        ./install.sh --uninstall WINEPREFIX
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
undo=0; [ "${1:-}" = --uninstall ] && { undo=1; shift; }
[ $# = 1 ] || { echo "Usage: $0 [--uninstall] WINEPREFIX" >&2; exit 1; }
WINEPREFIX=$(realpath -m "$1"); export WINEPREFIX WINEDEBUG=-all
dir="$WINEPREFIX/drive_c/Program Files/KORG"
app="$dir/KORG Software Pass.exe"
key='HKCU\Software\Wine\AppDefaults\KORG Software Pass.exe\DllOverrides'
data=${XDG_DATA_HOME:-$HOME/.local/share}/applications
conf=${XDG_CONFIG_HOME:-$HOME/.config}/mimeapps.list
id=korg-software-pass-login.desktop

[ -f "$app" ] || { echo "Not found: $app - install KORG Software Pass there first." >&2; exit 1; }

if [ $undo = 1 ]; then
  if cmp -s "$here/sensapi.dll" "$dir/sensapi.dll"; then rm "$dir/sensapi.dll"
  elif [ -e "$dir/sensapi.dll" ]; then echo "Left $dir/sensapi.dll alone: it is not this package's copy."; fi
  for d in wininet urlmon iertutil shlwapi; do wine reg delete "$key" /v "*$d" /f >/dev/null 2>&1 || true; done
  rm -f "$data/$id"
  [ -f "$conf" ] && sed -i "/^x-scheme-handler\/kchub=$id;\{0,1\}$/d" "$conf"
  echo "Removed."; exit 0
fi

# 1. Corrected IsNetworkAlive, visible only to programs in the KORG folder
if [ -e "$dir/sensapi.dll" ] && ! cmp -s "$here/sensapi.dll" "$dir/sensapi.dll"; then
  echo "A different sensapi.dll is already in $dir - move it away first." >&2; exit 1; fi
install -m644 "$here/sensapi.dll" "$dir/sensapi.dll"

# 2. Wine's own network DLLs for this app only (matters if winetricks ie8 is installed)
for d in wininet urlmon iertutil shlwapi; do
  wine reg add "$key" /v "*$d" /d builtin /f >/dev/null 2>&1; done

# 3. Hand kchub:// login links from the Linux browser to the app
mkdir -p "$data" "$(dirname "$conf")"
cat > "$data/$id" <<EOF
[Desktop Entry]
Type=Application
Name=KORG Software Pass (login callback)
Exec=env "WINEPREFIX=$WINEPREFIX" wine "$app" %u
MimeType=x-scheme-handler/kchub;
NoDisplay=true
Terminal=false
EOF
update-desktop-database "$data" 2>/dev/null || true
xdg-mime default "$id" x-scheme-handler/kchub
echo "Installed into $WINEPREFIX. Start KORG Software Pass and log in."
