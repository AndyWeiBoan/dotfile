#!/usr/bin/env bash
# Check that the bar, dock, icons and cat are installed -- and, when the shell is
# running, that it has really loaded them.
#
#   ./verify.sh          files and the running shell
#   ./verify.sh --files  files only

set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="$HOME/.config/omarchy"; PLUGINS="$CONF/plugins"
fail=0
ok()   { printf '  \033[32mok\033[0m  %s\n' "$*"; }
bad()  { printf '  \033[31mBAD\033[0m %s\n' "$*"; fail=$((fail+1)); }
warn() { printf '  \033[33m--\033[0m  %s\n' "$*"; }
layout() { jq -e "$1" "$CONF/shell.json" >/dev/null 2>&1; }

echo "== dock =="
if [ -d "$PLUGINS/rosakodu.dock" ]; then
  git -C "$PLUGINS/rosakodu.dock" apply --reverse --check "$HERE/config/rosakodu.dock.patch" 2>/dev/null \
    && ok "installed and patched" || bad "installed, but the patch is not applied"
else bad "not installed"; fi
[ -f "$CONF/plugin-patches/rosakodu.dock.patch" ] && ok "patch recorded for updates" \
  || bad "patch not recorded -- the next plugin update drops it"
layout 'any(.plugins[]; .id == "rosakodu.dock")' && ok "listed in plugins[]" || bad "not in plugins[]: it will not load"

echo "== bar =="
layout '.bar.layout.right[-1].id == "omarchy.clock"' && ok "clock at the far right" || bad "clock is not last"
layout '[.bar.layout[][] | .id] | (index("omarchy.tray") or index("rosakodu.dock")) | not' \
  && ok "no tray or dock button" || bad "tray or dock button still on the bar"
python3 - "$HERE/config/shell.toml" "$CONF/shell.toml" <<'PY' && ok "sizes set" || bad "sizes in shell.toml differ"
import sys, tomllib
want, got = (tomllib.load(open(p, "rb")) for p in sys.argv[1:])
sys.exit(any(got.get(s, {}).get(k) != v for s, d in want.items() for k, v in d.items()))
PY
# Every id on the bar that is not Omarchy's has to exist, or it shows as a gap.
for id in $(jq -r '.bar.layout[][].id' "$CONF/shell.json" | grep -v '^omarchy\.'); do
  [ -f "$PLUGINS/$id/manifest.json" ] || bad "$id is on the bar but not installed"
done
grep -qs 'fontSize: Math.round(Style.font.body \* 1.17)' "$PLUGINS"/*/Workspaces.qml \
  && ok "larger workspace numbers" || warn "stock workspace numbers"

echo "== cat and control center =="
for id in omarcat controlcenter; do
  [ -f "$PLUGINS/io.github.andyweiboan.$id/manifest.json" ] && ok "$id installed" || warn "$id not installed"
done
[ -f "$PLUGINS/io.github.andyweiboan.omarcat/ui/frames/runcat_sleep.svg" ] && ok "runcat frames present" || warn "omarcat is older than the runcat frames"

echo "== icons =="
missing=0
for f in "$HERE"/icons/svg/*.svg; do
  cmp -s "$f" "$HOME/.local/share/icons/hicolor/scalable/apps/$(basename "$f")" || missing=$((missing+1))
done
[ "$missing" = 0 ] && ok "own app icons" || bad "$missing own app icon(s) missing or different"
ws=0
for d in "$HOME/.local/share/icons" "$HOME/.icons" /usr/share/icons /usr/local/share/icons; do
  [ -f "$d/WhiteSur-dark/index.theme" ] && ws=1
done
[ "$ws" = 1 ] && ok "WhiteSur installed" || warn "WhiteSur not installed"
[ "$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null)" = "'WhiteSur-dark'" ] \
  && ok "WhiteSur in use" || warn "another icon theme is in use"
if [ ! -e "$PLUGINS/netmojo.omdrop" ]; then warn "Omdrop not installed, so no AirDrop icon"
elif cmp -s "$HERE/icons/OmdropIcon.qml" "$PLUGINS/netmojo.omdrop/OmdropIcon.qml"; then
  ok "AirDrop icon"
  find -L "$PLUGINS/netmojo.omdrop" -maxdepth 1 -type l | grep -q . && bad "Omdrop has moved files: run ./install.sh again"
else warn "Omdrop still has its own icon"; fi

if [ "${1:-}" != "--files" ]; then
  echo "== running shell =="
  if [ "$(omarchy-shell shell ping 2>/dev/null)" = ok ]; then
    ok "shell answers"
    [ "$(omarchy-shell rosakodu.dock ping 2>/dev/null)" = ok ] && ok "dock loaded" || bad "dock did not load"
    omarchy-shell omarcat status 2>/dev/null | jq -e .ready >/dev/null 2>&1 && ok "cat is reading the CPU" || warn "cat is not answering"
  else warn "shell is not answering -- run this in the desktop session, a few seconds after a restart"; fi
fi

echo
[ "$fail" -eq 0 ] && echo "All good." || { echo "$fail problem(s)."; exit 1; }
