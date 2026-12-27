# Icons: sourced by install.sh, which provides say, warn, HERE, PLUGINS, STATE.
#
# What gets put in place is written down in $STATE, so icons_rollback can take
# out exactly that:
#   files-added   files that were not there before (paths from $HOME)
#   replaced/     the originals of files that were
#   themes-added  WhiteSur folders this script downloaded
#   icon-theme    the icon theme that was set before
#   omdrop-link   where Omdrop's plugin link pointed before

ICONS="$HOME/.local/share/icons"
WS_REPO="${WS_REPO:-https://github.com/vinceliuice/WhiteSur-icon-theme.git}"
WS_TAG="2026-09-10"
WS_SHA="73d8040da51a9ed74e47c7366e7e9ff437601a5c"
WS_HOOK=".config/omarchy/hooks/theme-set.d/whitesur-icons"
OMDROP_ID="netmojo.omdrop"
OMDROP_DIR="$HOME/.local/share/dotfile-bar/omdrop"

# put <file> <path from $HOME> [keep]: copy a file in. One that is already
# there and differs is backed up first, or left alone with "keep".
put() {
  local dst="$HOME/$2"
  cmp -s "$1" "$dst" && return 0
  if [ -e "$dst" ]; then
    [ "${3:-}" = keep ] && return 0
    if ! grep -qxF "$2" "$STATE/files-added" 2>/dev/null && [ ! -e "$STATE/replaced/$2" ]; then
      mkdir -p "$(dirname "$STATE/replaced/$2")"; cp -p "$dst" "$STATE/replaced/$2"
    fi
  else
    mkdir -p "$(dirname "$dst")"; echo "$2" >>"$STATE/files-added"
  fi
  cp "$1" "$dst"
}

# app <name>: its .desktop entry, unless the user already has one.
app() {
  local dir="$HOME" tmp; [ -d "$HOME/Work" ] && dir="$HOME/Work"
  tmp=$(mktemp); sed "s|@DIR@|$dir|g" "$HERE/icons/apps/$1.desktop" >"$tmp"
  put "$tmp" ".local/share/applications/$1.desktop" keep
  rm -f "$tmp"
}

own_icons() {
  local f
  for f in "$HERE"/icons/svg/*.svg; do
    put "$f" ".local/share/icons/hicolor/scalable/apps/$(basename "$f")"
  done
  # An entry for an app that is not here would be a dead icon in the dock.
  command -v claude >/dev/null && app claude-code
  command -v omacalc >/dev/null && app omacalc
  [ -e "$PLUGINS/io.github.andyweiboan.launchpad/manifest.json" ] && app launchpad
  say "Own app icons installed"
}

whitesur_found() {
  local d
  for d in "$ICONS" "$HOME/.icons" /usr/local/share/icons /usr/share/icons; do
    [ -f "$d/WhiteSur-dark/index.theme" ] && return 0
  done
  return 1
}

whitesur_download() {
  local tmp name; tmp=$(mktemp -d) || return 1
  if GIT_TERMINAL_PROMPT=0 git clone -q --depth 1 -c advice.detachedHead=false \
       --branch "$WS_TAG" "$WS_REPO" "$tmp/src" &&
     [ "$(git -C "$tmp/src" rev-parse HEAD)" = "$WS_SHA" ] &&
     bash "$tmp/src/install.sh" -d "$tmp/out" >/dev/null 2>&1 &&
     [ -f "$tmp/out/WhiteSur-dark/index.theme" ]; then
    mkdir -p "$ICONS"
    for name in WhiteSur WhiteSur-light WhiteSur-dark; do
      [ -e "$ICONS/$name" ] && continue
      mv "$tmp/out/$name" "$ICONS/" && echo "$name" >>"$STATE/themes-added"
    done
  fi
  rm -rf "$tmp"
  whitesur_found
}

whitesur() {
  if whitesur_found; then say "WhiteSur icons are already installed"
  else
    say "Downloading the WhiteSur icons (about 45 MB)"
    whitesur_download || { warn "Could not install the WhiteSur icons; carrying on without them"; return 0; }
  fi
  put "$HERE/icons/whitesur-icons" "$WS_HOOK" keep
  chmod +x "$HOME/$WS_HOOK"
  local now; now=$(gsettings get org.gnome.desktop.interface icon-theme 2>/dev/null | tr -d "'")
  if [ -z "$now" ]; then warn "Could not read the icon theme; run this inside the desktop session"; return 0; fi
  [ -f "$STATE/icon-theme" ] || echo "$now" >"$STATE/icon-theme"
  [ "$now" = WhiteSur-dark ] || gsettings set org.gnome.desktop.interface icon-theme WhiteSur-dark
}

# Omdrop's panel is a link to a packaged folder. Point it at a folder of links
# to the same files with only the icon swapped, so package updates still count.
airdrop() {
  local link="$PLUGINS/$OMDROP_ID" icon="$HERE/icons/OmdropIcon.qml" src f prop
  [ -e "$link" ] || return 0
  cmp -s "$icon" "$link/OmdropIcon.qml" && [ "$(readlink "$link")" != "$OMDROP_DIR" ] &&
    { say "AirDrop icon is already in place"; return 0; }
  if [ ! -L "$link" ]; then
    warn "Omdrop is a plugin checkout, not the installed package; leaving its icon alone"; return 0
  fi
  src=$(readlink -f "$link")
  [ "$src" = "$OMDROP_DIR" ] && src=$(cat "$STATE/omdrop-link" 2>/dev/null)
  if [ ! -f "$src/OmdropIcon.qml" ]; then warn "Omdrop's icon file has moved; leaving it alone"; return 0; fi
  # The panel sets these on the icon; one we lack would stop it from loading.
  while read -r prop; do
    grep -qE "^  property [a-z]+ $prop:" "$icon" ||
      { warn "Omdrop's icon has changed (new: $prop); leaving it alone"; return 0; }
  done < <(sed -nE 's/^  (required |default |readonly )?property [A-Za-z<>]+ ([A-Za-z]+).*/\2/p' "$src/OmdropIcon.qml")
  rm -rf "$OMDROP_DIR"; mkdir -p "$OMDROP_DIR"
  for f in "$src"/*; do ln -s "$f" "$OMDROP_DIR/"; done
  rm "$OMDROP_DIR/OmdropIcon.qml"; cp "$icon" "$OMDROP_DIR/"
  if [ "$(readlink "$link")" != "$OMDROP_DIR" ]; then
    echo "$src" >"$STATE/omdrop-link"
    ln -sfn "$OMDROP_DIR" "$link"
  fi
  say "AirDrop icon installed"
}

icons_install() { own_icons; whitesur; airdrop; }

icons_rollback() {
  local f
  if [ -f "$STATE/omdrop-link" ]; then
    [ "$(readlink "$PLUGINS/$OMDROP_ID")" = "$OMDROP_DIR" ] &&
      ln -sfn "$(cat "$STATE/omdrop-link")" "$PLUGINS/$OMDROP_ID"
    rm -rf "$OMDROP_DIR"
  fi
  [ -s "$STATE/icon-theme" ] &&
    gsettings set org.gnome.desktop.interface icon-theme "$(cat "$STATE/icon-theme")" 2>/dev/null
  while read -r f; do [ -n "$f" ] && rm -f "$HOME/$f"; done < <(cat "$STATE/files-added" 2>/dev/null)
  while read -r f; do
    case "$f" in WhiteSur|WhiteSur-light|WhiteSur-dark) rm -rf "${ICONS:?}/$f" ;; esac
  done < <(cat "$STATE/themes-added" 2>/dev/null)
  if [ -d "$STATE/replaced" ]; then cp -a "$STATE/replaced/." "$HOME/"; fi
  rm -rf "$STATE/replaced" "$STATE/files-added" "$STATE/themes-added" "$STATE/icon-theme" "$STATE/omdrop-link"
}
