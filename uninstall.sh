#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -eq 0 ]]; then
  echo "ERROR: Do not run ./uninstall.sh as root/sudo. Run as your normal desktop user." >&2
  exit 1
fi

UT_UUID="user-theme@gnome-shell-extensions.gcampax.github.com"
UT_DIR="${HOME}/.local/share/gnome-shell/extensions/${UT_UUID}"
RWC_UUID="rounded-window-corners@fxgn"
RWC_DIR="${HOME}/.local/share/gnome-shell/extensions/${RWC_UUID}"

echo "==> 1/6 Stopping and removing orchis-theme-sync.service ..."
systemctl --user disable --now orchis-theme-sync.service 2>/dev/null || true
rm -f "${HOME}/.config/systemd/user/orchis-theme-sync.service"
rm -f "${HOME}/.local/bin/orchis-theme-sync"
systemctl --user daemon-reload 2>/dev/null || true

echo "==> 2/6 Disabling and removing bundled GNOME Shell extensions ..."
gnome-extensions disable "${RWC_UUID}" 2>/dev/null || true
gnome-extensions disable "${UT_UUID}" 2>/dev/null || true
if [[ -d "${UT_DIR}/schemas" ]]; then
  gsettings --schemadir "${UT_DIR}/schemas" set org.gnome.shell.extensions.user-theme name '' 2>/dev/null || true
fi
rm -rf "${RWC_DIR}" "${UT_DIR}"

echo "==> 3/6 Restoring default Ubuntu Yaru GTK theme ..."
gsettings set org.gnome.desktop.interface gtk-theme 'Yaru'

echo "==> 4/6 Removing ~/.config/gtk-4.0 symlinks ..."
rm -rf "${HOME}/.config/gtk-4.0/"{assets,gtk.css,gtk-dark.css}

echo "==> 5/6 Removing ~/.themes/Orchis* ..."
rm -rf "${HOME}/.themes"/Orchis*

if command -v flatpak >/dev/null 2>&1; then
  echo "==> 6/6 Cleaning Flatpak user theme overrides ..."
  flatpak override --user \
    --nofilesystem=xdg-config/gtk-3.0 \
    --nofilesystem=xdg-config/gtk-4.0 \
    --nofilesystem=~/.themes 2>/dev/null || true
else
  echo "==> 6/6 Flatpak not installed, skipping."
fi

echo
echo "Done! Reverted cleanly to Ubuntu Yaru default theme."
echo "Log Out and Log In once if GNOME Shell still holds cached extension modules."
