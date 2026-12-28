#!/usr/bin/env bash
set -euo pipefail

PASS=0
WARN=0
FAIL=0

ok()   { echo "[PASS] $*"; PASS=$((PASS + 1)); }
warn() { echo "[WARN] $*"; WARN=$((WARN + 1)); }
fail() { echo "[FAIL] $*"; FAIL=$((FAIL + 1)); }

echo "=== Orchis GTK Theme Bundle Verification ==="

# 1. Theme settings
GTK_THEME="$(gsettings get org.gnome.desktop.interface gtk-theme | tr -d "'")"
COLOR_SCHEME="$(gsettings get org.gnome.desktop.interface color-scheme | tr -d "'")"
if [[ "${GTK_THEME}" == Orchis* ]]; then
  ok "GTK theme active: ${GTK_THEME} (color-scheme=${COLOR_SCHEME})"
else
  fail "GTK theme is '${GTK_THEME}' (expected Orchis*)"
fi

# 2. GTK 4 / Libadwaita symlinks
for item in assets gtk.css gtk-dark.css; do
  if [[ -e "${HOME}/.config/gtk-4.0/${item}" ]]; then
    ok "~/.config/gtk-4.0/${item} -> $(readlink -f "${HOME}/.config/gtk-4.0/${item}")"
  else
    fail "Missing ~/.config/gtk-4.0/${item}"
  fi
done

# 3. Validate GTK 3 & GTK 4 CSS parser (0 errors) + :root hex patch
if python3 -c "import gi; gi.require_version('Gtk', '4.0'); from gi.repository import Gtk" 2>/dev/null; then
  CSS_OUT="$(python3 - << 'PYEOF'
import gi
gi.require_version('Gtk', '4.0')
from gi.repository import Gtk
errs = []
for p in ['gtk.css', 'gtk-dark.css']:
    import os
    p = os.path.expanduser('~/.config/gtk-4.0/' + os.path.basename(p))
    prov = Gtk.CssProvider()
    prov.connect('parsing-error', lambda pr, sec, err, path=p: errs.append(f"{path}:{sec.get_start_location().lines+1}: {err.message}"))
    prov.load_from_path(p)
print(len(errs))
for e in errs[:5]:
    print(e)
PYEOF
  )"
  ERR_COUNT="$(echo "${CSS_OUT}" | head -n 1)"
  if [[ "${ERR_COUNT}" == "0" ]]; then
    ok "GTK 4 CSS parser check: 0 errors"
  else
    fail "GTK 4 CSS parser errors: ${CSS_OUT}"
  fi
else
  warn "PyGObject Gtk 4 not available; skipped CSS parser check"
fi

if grep -q '\$light-1' "${HOME}/.config/gtk-4.0/gtk.css" 2>/dev/null; then
  fail "Unexpanded Sass variables found in ~/.config/gtk-4.0/gtk.css"
else
  ok "GTK 4 :root palette variables properly expanded to hex"
fi

# 4. GNOME Shell extensions & PR #194 patch
DISABLE_EXT="$(gsettings get org.gnome.shell disable-user-extensions)"
if [[ "${DISABLE_EXT}" == "false" ]]; then
  ok "org.gnome.shell disable-user-extensions = false"
else
  fail "org.gnome.shell disable-user-extensions = ${DISABLE_EXT} (blocks all user extensions!)"
fi

for uuid in "user-theme@gnome-shell-extensions.gcampax.github.com" "rounded-window-corners@fxgn"; do
  STATE="$(gnome-extensions info "${uuid}" 2>/dev/null | awk -F': ' '/State:/{print $2}' || true)"
  if [[ "${STATE}" == "ACTIVE" ]]; then
    ok "Extension ${uuid}: ACTIVE"
  elif [[ -d "${HOME}/.local/share/gnome-shell/extensions/${uuid}" ]]; then
    warn "Extension ${uuid} installed but state is '${STATE:-UNLOADED}' (Log Out / Log In once to load)"
  else
    fail "Extension ${uuid} not installed"
  fi
done

RWC_EFFECT="${HOME}/.local/share/gnome-shell/extensions/rounded-window-corners@fxgn/effect/rounded_corners_effect.js"
if grep -q 'vfunc_paint_target' "${RWC_EFFECT}" 2>/dev/null; then
  ok "Rounded Window Corners PR #194 Wayland subsurface patch present"
else
  fail "PR #194 patch missing in ${RWC_EFFECT}"
fi

# 5. Light/Dark auto-sync service
if systemctl --user is-active --quiet orchis-theme-sync.service; then
  ok "orchis-theme-sync.service is active"
else
  fail "orchis-theme-sync.service is not active"
fi

# 6. Flatpak overrides
if command -v flatpak >/dev/null 2>&1; then
  FP_OVR="$(flatpak override --user --show 2>/dev/null || true)"
  if echo "${FP_OVR}" | grep -q 'xdg-config/gtk-4.0:ro'; then
    ok "Flatpak user theme overrides configured"
  else
    warn "Flatpak installed but user gtk-4.0 override not set"
  fi
fi

echo ""
echo "Summary: PASS=${PASS} WARN=${WARN} FAIL=${FAIL}"
[[ "${FAIL}" -eq 0 ]]
