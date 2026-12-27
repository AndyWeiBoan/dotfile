#!/usr/bin/env bash
# Install the bar, dock, icons and running cat as they are set up on the x1.
#
# Idempotent: run it again after an Omarchy or plugin update.
#
#   ./install.sh               install or refresh
#   ./install.sh --no-restart  same, without restarting the shell
#   ./install.sh --rollback    put shell.json / shell.toml back as they were
#                              before the first install, and take out the
#                              plugins and icons this script added

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONF="$HOME/.config/omarchy"
PLUGINS="$CONF/plugins"
PATCHES="$CONF/plugin-patches"
STATE="$HOME/.local/state/dotfile-bar"
STOCK="${OMARCHY_PATH:-/usr/share/omarchy}"

DOCK_ID="rosakodu.dock"
DOCK_REPO="${DOCK_REPO:-https://github.com/rosakodu/omarchy-dock.git}"
DOCK_TESTED="fb35a98a1b8770db9b592b0f05d2fdfe34f3d957"   # 1.9.0
CAT_ID="io.github.andyweiboan.omarcat"
CAT_REPO="${CAT_REPO:-https://github.com/AndyWeiBoan/omarcat.git}"
CC_ID="io.github.andyweiboan.controlcenter"
CC_REPO="${CC_REPO:-https://github.com/AndyWeiBoan/omarchy-control-center.git}"
WS_ID="local.workspaces"

restart=1
say()  { printf '==> %s\n' "$*"; }
warn() { printf '!!  %s\n' "$*" >&2; }
die()  { printf '!!  %s\n' "$*" >&2; exit 1; }

restart_shell() {
  [ "$restart" = 1 ] || return 0
  say "Restarting the Omarchy shell"
  setsid omarchy-restart-shell >/dev/null 2>&1 </dev/null &
}

. "$HERE/icons.sh"

# --------------------------------------------------------------- rollback
rollback() {
  [ -f "$STATE/shell.json" ] || die "Nothing to roll back to in $STATE"
  cp "$STATE/shell.json" "$CONF/shell.json"
  if [ -f "$STATE/shell.toml" ]; then cp "$STATE/shell.toml" "$CONF/shell.toml"
  else rm -f "$CONF/shell.toml"; fi
  # Moved aside, not deleted: a plugin may hold edits made since.
  local gone="$STATE/removed-$(date +%s)" id
  while read -r id; do
    [ -n "$id" ] && [ -e "$PLUGINS/$id" ] || continue
    mkdir -p "$gone"; mv "$PLUGINS/$id" "$gone/"
    say "Moved $id to $gone"
  done < <(sort -u "$STATE/added" 2>/dev/null)
  if grep -qx "$DOCK_ID" "$STATE/added" 2>/dev/null; then rm -f "$PATCHES/$DOCK_ID.patch"; fi
  icons_rollback
  rm -f "$STATE/shell.json" "$STATE/shell.toml" "$STATE/added"
  say "Rolled back"
  restart_shell
}

mode=install
for arg in "$@"; do
  case "$arg" in
    --no-restart) restart=0 ;;
    --rollback) mode=rollback ;;
    *) sed -n '2,12p' "$0"; exit 2 ;;
  esac
done

[ -d "$STOCK/shell" ] || die "$STOCK/shell is missing -- this is not an Omarchy 4.5+ machine."
for tool in git jq python3; do command -v "$tool" >/dev/null || die "$tool is needed"; done
[ "$mode" = rollback ] && { rollback; exit; }

mkdir -p "$PLUGINS" "$PATCHES" "$STATE" "$HOME/.local/bin"
[ -f "$CONF/shell.json" ] || cp "$STOCK/config/omarchy/shell.json" "$CONF/shell.json"
jq -e '.bar.layout.right' "$CONF/shell.json" >/dev/null || die "$CONF/shell.json has no bar layout this script understands"

# Only the first run records "before", or a second run would save our own.
if [ ! -f "$STATE/shell.json" ]; then
  cp "$CONF/shell.json" "$STATE/shell.json"
  [ -f "$CONF/shell.toml" ] && cp "$CONF/shell.toml" "$STATE/shell.toml"
fi

# fetch <id> <repo>: clone a plugin unless it is already there.
fetch() {
  if [ -e "$PLUGINS/$1" ]; then say "$1 is already installed"; return 0; fi
  say "Installing $1"
  GIT_TERMINAL_PROMPT=0 git clone -q "$2" "$PLUGINS/$1" || { rm -rf "${PLUGINS:?}/$1"; return 1; }
  echo "$1" >>"$STATE/added"
}

# ------------------------------------------------------------------- dock
fetch "$DOCK_ID" "$DOCK_REPO" || die "Could not download the dock"
install -m 755 "$HERE/../spotlight/tools/omarchy-plugin-patches" "$HOME/.local/bin/"
patch="$HERE/config/$DOCK_ID.patch"
dock="$PLUGINS/$DOCK_ID"
if git -C "$dock" apply --reverse --check "$patch" 2>/dev/null; then
  say "Dock patch is already applied"
elif git -C "$dock" apply "$patch" 2>/dev/null; then
  say "Dock patch applied"
elif [ -z "$(git -C "$dock" status --porcelain)" ] &&
     git -C "$dock" checkout -q "$DOCK_TESTED" && git -C "$dock" apply "$patch"; then
  warn "The patch does not fit the dock's newest version; using the tested one"
else
  die "The dock has other local edits, or the patch no longer fits. See README.md"
fi
cp "$patch" "$PATCHES/$DOCK_ID.patch"
[ -f "$CONF/dock-settings.json" ] || cp "$HERE/config/dock-settings.json" "$CONF/dock-settings.json"

# --------------------------------------------------- cat, control center
fetch "$CAT_ID" "$CAT_REPO" || warn "Could not download omarcat; carrying on without it"
fetch "$CC_ID" "$CC_REPO" ||
  warn "Could not download the control center (is the repo private? run: gh auth setup-git); carrying on without it"

# ------------------------------------------------------------------ icons
icons_install

# ------------------------------------------------------ workspace numbers
# They have no size setting, so this is Omarchy's own widget with two lines
# changed -- made from the installed copy, so it follows Omarchy's version each
# time this script runs.
ws=$(grep -ls '"clonedFrom": *"omarchy.workspaces"' "$PLUGINS"/*/manifest.json | head -1)
if [ -n "$ws" ]; then WS_ID=$(jq -r .id "$ws"); else echo "$WS_ID" >>"$STATE/added"; fi
if python3 - "$STOCK/shell/plugins/bar/widgets" "$PLUGINS/$WS_ID" "$WS_ID" <<'PY'
import json, os, sys
src, dst, wid = sys.argv[1:]
qml = open(f"{src}/Workspaces.qml").read()
edits = [("        opacity: occupied || shown ? 1 : 0.5\n",
          "        // Local: a little larger than stock, in step with the bar icons.\n"
          "        fontSize: Math.round(Style.font.body * 1.17)\n"
          "        opacity: occupied || shown ? 1 : 0.5\n"),
         ("root.barSize : Style.space(20)\n", "root.barSize : Style.space(23)\n")]
for old, new in edits:
    if qml.count(old) != 1: sys.exit(1)
    qml = qml.replace(old, new)
m = json.load(open(f"{src}/Workspaces.manifest.json"))
m["id"], m["name"] = wid, "My Workspaces"
m["barWidget"]["displayName"] = "My Workspaces"
m["omarchy"] = {**{k: v for k, v in m.get("omarchy", {}).items() if k != "clonePaths"},
                "clonedFrom": "omarchy.workspaces"}
os.makedirs(dst, exist_ok=True)
open(f"{dst}/Workspaces.qml", "w").write(qml)
json.dump(m, open(f"{dst}/manifest.json", "w"), indent=2)
PY
then say "Workspace numbers enlarged"
else
  warn "Omarchy's workspace widget has changed; leaving the numbers as they are"
  [ -d "$PLUGINS/$WS_ID" ] || WS_ID="omarchy.workspaces"
fi

# ------------------------------------------------------------------ sizes
python3 - "$HERE/config/shell.toml" "$CONF/shell.toml" <<'PY'
# Set our keys in the user's shell.toml, leaving everything else in it alone.
import os, re, sys, tomllib
want = tomllib.load(open(sys.argv[1], "rb"))
path = sys.argv[2]
lines = open(path).read().split("\n") if os.path.exists(path) else []
while lines and lines[-1] == "": lines.pop()
for section, keys in want.items():
    head = next((i for i, l in enumerate(lines) if re.match(rf"\s*\[{re.escape(section)}\]", l)), None)
    if head is None:
        if lines: lines.append("")
        lines.append(f"[{section}]"); head = len(lines) - 1
    for key, value in keys.items():
        end = next((i for i in range(head + 1, len(lines)) if re.match(r"\s*\[", lines[i])), len(lines))
        at = next((i for i in range(head + 1, end) if re.match(rf"\s*{re.escape(key)}\s*=", lines[i])), None)
        if at is not None: lines[at] = f"{key} = {value}"
        else:
            while end > head + 1 and lines[end - 1].strip() == "": end -= 1
            lines.insert(end, f"{key} = {value}")
text = "\n".join(lines) + "\n"
tomllib.loads(text)
open(path, "w").write(text)
PY
[ $? -eq 0 ] || die "Could not update $CONF/shell.toml"

# ----------------------------------------------------------------- layout
have() { [ -e "$PLUGINS/$1/manifest.json" ] && echo true || echo false; }
new=$(jq --arg ws "$WS_ID" --arg cat "$CAT_ID" --arg cc "$CC_ID" --arg dock "$DOCK_ID" \
  --argjson hascat "$(have "$CAT_ID")" --argjson hascc "$(have "$CC_ID")" -f "$HERE/config/layout.jq" \
  "$CONF/shell.json") && [ -n "$new" ] || die "Could not work out the new bar layout; shell.json is unchanged"
if [ "$new" != "$(jq . "$CONF/shell.json")" ]; then
  printf '%s\n' "$new" >"$CONF/shell.json"
  say "Bar layout written"
else
  say "Bar layout is already right"
fi

restart_shell
say "Done. Check with ./verify.sh, undo with ./install.sh --rollback"
