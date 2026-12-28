#!/usr/bin/env bash
set -euo pipefail

REPO_OWNER="dongtv2"
REPO_NAME="ubuntu-orchis-theme"
ARCHIVE_NAME="orchis-theme-ubuntu26-bundle.tar.gz"
RELEASE_BASE="https://github.com/${REPO_OWNER}/${REPO_NAME}/releases/latest/download"

ACTION="install"
FORWARD_ARGS=()

for arg in "$@"; do
  case "$arg" in
    --uninstall)
      ACTION="uninstall"
      ;;
    --verify)
      ACTION="verify"
      ;;
    *)
      FORWARD_ARGS+=("$arg")
      ;;
  esac
done

if [[ "${EUID}" -eq 0 ]]; then
  echo "ERROR: Do not run as root/sudo. Run as your normal desktop user." >&2
  exit 1
fi

for cmd in curl tar sha256sum gsettings; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: Required command '$cmd' not found." >&2
    exit 1
  fi
done

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

echo "==> Downloading ${ARCHIVE_NAME} from ${REPO_OWNER}/${REPO_NAME} (latest release)..."
curl -fsSL "${RELEASE_BASE}/${ARCHIVE_NAME}" -o "${TMP_DIR}/${ARCHIVE_NAME}"
curl -fsSL "${RELEASE_BASE}/${ARCHIVE_NAME}.sha256" -o "${TMP_DIR}/${ARCHIVE_NAME}.sha256"

echo "==> Verifying SHA256 checksum..."
(cd "${TMP_DIR}" && sha256sum -c "${ARCHIVE_NAME}.sha256")

echo "==> Extracting bundle..."
tar -xzf "${TMP_DIR}/${ARCHIVE_NAME}" -C "${TMP_DIR}"

BUNDLE_DIR="${TMP_DIR}/orchis-theme-bundle"
if [[ ! -d "${BUNDLE_DIR}" ]]; then
  echo "ERROR: Unexpected archive layout (missing orchis-theme-bundle/)." >&2
  exit 1
fi

case "${ACTION}" in
  install)
    exec bash "${BUNDLE_DIR}/install.sh" "${FORWARD_ARGS[@]}"
    ;;
  uninstall)
    exec bash "${BUNDLE_DIR}/uninstall.sh"
    ;;
  verify)
    exec bash "${BUNDLE_DIR}/verify.sh"
    ;;
esac
