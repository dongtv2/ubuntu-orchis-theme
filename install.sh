#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PAYLOAD_DIR="${SCRIPT_DIR}/payload"

MODE="auto"       # auto | light | dark
COMPACT="false"
INSTALL_SHELL="true"
INSTALL_FLATPAK="true"
INSTALL_SYNC="true"

usage() {
  cat << 'EOF'
Orchis GTK Theme Offline Bundle Installer (Ubuntu 26.04 / GNOME 50 / GTK 4.22)

Usage: ./install.sh [OPTIONS]

Options:
  --light         Force Light mode (Orchis-Light)
  --dark          Force Dark mode (Orchis-Dark)
  --compact       Use Compact size variant (Orchis-Light-Compact / Orchis-Dark-Compact)
  --no-shell      Skip GNOME Shell User Themes extension setup
  --no-flatpak    Skip Flatpak theme override configuration
  --no-sync       Skip automatic Light/Dark systemd user sync service
  -h, --help      Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --light)      MODE="light"; shift ;;
    --dark)       MODE="dark"; shift ;;
    --compact)    COMPACT="true"; shift ;;
    --no-shell)   INSTALL_SHELL="false"; shift ;;
    --no-flatpak) INSTALL_FLATPAK="false"; shift ;;
    --no-sync)    INSTALL_SYNC="false"; shift ;;
    -h|--help)    usage; exit 0 ;;
    *)            echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
  esac
done

if [[ "${EUID}" -eq 0 ]]; then
  echo "ERROR: Do not run ./install.sh as root/sudo. Run as your normal desktop user." >&2
  exit 1
fi

echo "==> 1/5 Installing Orchis GTK2/GTK3/GTK4/Shell themes into ~/.themes ..."
mkdir -p "${HOME}/.themes"
rm -rf "${HOME}/.themes"/Orchis*
cp -a "${PAYLOAD_DIR}/themes"/Orchis* "${HOME}/.themes/"

SUFFIX=""
[[ "${COMPACT}" == "true" ]] && SUFFIX="-Compact"

echo "==> 2/5 Linking GTK 4 / Libadwaita theme (~/.config/gtk-4.0) ..."
GTK4_SRC="${HOME}/.themes/Orchis-Light${SUFFIX}/gtk-4.0"
mkdir -p "${HOME}/.config/gtk-4.0"
rm -rf "${HOME}/.config/gtk-4.0/"{assets,gtk.css,gtk-dark.css}
ln -s "${GTK4_SRC}/assets"       "${HOME}/.config/gtk-4.0/assets"
ln -s "${GTK4_SRC}/gtk.css"      "${HOME}/.config/gtk-4.0/gtk.css"
ln -s "${GTK4_SRC}/gtk-dark.css" "${HOME}/.config/gtk-4.0/gtk-dark.css"

# Determine target theme variant
if [[ "${MODE}" == "light" ]]; then
  gsettings set org.gnome.desktop.interface color-scheme 'default'
  TARGET_THEME="Orchis-Light${SUFFIX}"
elif [[ "${MODE}" == "dark" ]]; then
  gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
  TARGET_THEME="Orchis-Dark${SUFFIX}"
else
  CURRENT_SCHEME="$(gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null | tr -d "'" || echo "default")"
  if [[ "${CURRENT_SCHEME}" == "prefer-dark" ]]; then
    TARGET_THEME="Orchis-Dark${SUFFIX}"
  else
    TARGET_THEME="Orchis-Light${SUFFIX}"
  fi
fi

gsettings set org.gnome.desktop.interface gtk-theme "${TARGET_THEME}"
echo "    Applied GTK theme: ${TARGET_THEME}"

UUID="user-theme@gnome-shell-extensions.gcampax.github.com"
EXT_DIR="${HOME}/.local/share/gnome-shell/extensions/${UUID}"
RWC_UUID="rounded-window-corners@fxgn"
RWC_DIR="${HOME}/.local/share/gnome-shell/extensions/${RWC_UUID}"

if [[ "${INSTALL_SHELL}" == "true" ]]; then
  echo "==> 3/5 Installing GNOME Shell extensions (User Themes v50.4 + Rounded Window Corners Reborn v25) ..."
  mkdir -p "${HOME}/.local/share/gnome-shell/extensions"
  rm -rf "${EXT_DIR}" "${RWC_DIR}"
  cp -a "${PAYLOAD_DIR}/extensions/${UUID}" "${EXT_DIR}"
  chmod 644 "${EXT_DIR}/metadata.json"

  if [[ -d "${PAYLOAD_DIR}/extensions/${RWC_UUID}" ]]; then
    cp -a "${PAYLOAD_DIR}/extensions/${RWC_UUID}" "${RWC_DIR}"
    chmod 644 "${RWC_DIR}/metadata.json"
    if [[ -d "${RWC_DIR}/schemas" ]]; then
      gsettings --schemadir "${RWC_DIR}/schemas" set org.gnome.shell.extensions.rounded-window-corners-reborn skip-libadwaita-app false
      gsettings --schemadir "${RWC_DIR}/schemas" set org.gnome.shell.extensions.rounded-window-corners-reborn skip-libhandy-app false
      gsettings --schemadir "${RWC_DIR}/schemas" set org.gnome.shell.extensions.rounded-window-corners-reborn border-width 0
      gsettings --schemadir "${RWC_DIR}/schemas" set org.gnome.shell.extensions.rounded-window-corners-reborn keep-shadow-for-maximized-fullscreen false
      gsettings --schemadir "${RWC_DIR}/schemas" set org.gnome.shell.extensions.rounded-window-corners-reborn global-rounded-corner-settings "{'padding': <{'left': <uint32 1>, 'right': <uint32 1>, 'top': <uint32 1>, 'bottom': <uint32 1>}>, 'keepRoundedCorners': <{'maximized': <true>, 'fullscreen': <false>}>, 'borderRadius': <uint32 15>, 'smoothing': <0.0>, 'borderColor': <[0.5, 0.5, 0.5, 1.0]>, 'enabled': <true>}"
    fi
  fi

  if [[ -d "${EXT_DIR}/schemas" ]]; then
    gsettings --schemadir "${EXT_DIR}/schemas" set org.gnome.shell.extensions.user-theme name "${TARGET_THEME}"
  fi

  # Ensure global user-extensions toggle is not blocking extensions
  gsettings set org.gnome.shell disable-user-extensions false

  python3 - << 'PYEOF'
import ast, subprocess
cur = subprocess.check_output(
    ["gsettings", "get", "org.gnome.shell", "enabled-extensions"], text=True
).strip()
if cur.startswith("@as "):
    cur = cur[4:]
lst = ast.literal_eval(cur)
changed = False
for uuid in [
    "user-theme@gnome-shell-extensions.gcampax.github.com",
    "rounded-window-corners@fxgn",
]:
    if uuid not in lst:
        lst.append(uuid)
        changed = True
if changed:
    subprocess.check_call(
        ["gsettings", "set", "org.gnome.shell", "enabled-extensions", str(lst)]
    )
PYEOF

  # Activate immediately if GNOME Shell already sees the extensions
  gnome-extensions enable "${UUID}" 2>/dev/null || true
  gnome-extensions enable "${RWC_UUID}" 2>/dev/null || true
  echo "    Configured GNOME Shell theme (${TARGET_THEME}) + 4-corner window rounding."
else
  echo "==> 3/5 Skipping GNOME Shell extensions (--no-shell)."
fi

if [[ "${INSTALL_SYNC}" == "true" ]]; then
  echo "==> 4/5 Installing automatic Light/Dark theme sync service ..."
  mkdir -p "${HOME}/.local/bin" "${HOME}/.config/systemd/user"
  install -m 755 "${PAYLOAD_DIR}/systemd/orchis-theme-sync" "${HOME}/.local/bin/orchis-theme-sync"
  install -m 644 "${PAYLOAD_DIR}/systemd/orchis-theme-sync.service" "${HOME}/.config/systemd/user/orchis-theme-sync.service"
  systemctl --user daemon-reload
  systemctl --user enable --now orchis-theme-sync.service
  echo "    orchis-theme-sync.service enabled and running."
else
  echo "==> 4/5 Skipping Light/Dark sync service (--no-sync)."
fi

if [[ "${INSTALL_FLATPAK}" == "true" ]] && command -v flatpak >/dev/null 2>&1; then
  echo "==> 5/5 Configuring Flatpak user theme overrides ..."
  flatpak override --user \
    --filesystem=xdg-config/gtk-3.0:ro \
    --filesystem=xdg-config/gtk-4.0:ro \
    --filesystem=~/.themes:ro
  echo "    Flatpak overrides applied."
else
  echo "==> 5/5 Skipping Flatpak overrides."
fi

cat << EOF

Done! Orchis GTK Theme (${TARGET_THEME}) is installed.
- GTK 3 / GTK 4 / Libadwaita / Flatpak apps apply immediately when reopened.
- If GNOME Shell User Themes was just installed on Wayland, Log Out and Log In once to activate the Shell theme.
- Toggling Light/Dark in Settings -> Appearance will automatically sync Orchis-Light <-> Orchis-Dark.
EOF
