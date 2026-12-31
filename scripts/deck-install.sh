#!/usr/bin/env bash
# Moonlight Deck installer for Steam Deck / SteamOS.
# Run from Desktop Mode (Konsole) or over SSH:
#   curl -fsSL https://raw.githubusercontent.com/nofaithhere/moonlight-deck/deck/scripts/deck-install.sh | bash
#
# Downloads the latest release AppImage to ~/Applications and prints the
# steps to add it to Steam. Pass a tag (e.g. v0.1.0) to install that version.
set -euo pipefail

REPO="${MOONLIGHT_DECK_REPO:-nofaithhere/moonlight-deck}"
TAG="${1:-latest}"
DEST_DIR="${HOME}/Applications"
DEST="${DEST_DIR}/Moonlight-Deck.AppImage"

if [[ "${TAG}" == "latest" ]]; then
  API="https://api.github.com/repos/${REPO}/releases/latest"
else
  API="https://api.github.com/repos/${REPO}/releases/tags/${TAG}"
fi

echo "Looking up ${TAG} release of ${REPO}..."
URL="$(curl -fsSL "${API}" | grep -o '"browser_download_url": *"[^"]*x86_64\.AppImage"' | head -1 | sed 's/.*"\(https[^"]*\)"/\1/')"
if [[ -z "${URL}" ]]; then
  echo "No AppImage asset found for ${TAG}." >&2
  exit 1
fi

mkdir -p "${DEST_DIR}"
echo "Downloading $(basename "${URL}")..."
curl -fL --progress-bar -o "${DEST}.tmp" "${URL}"
mv -f "${DEST}.tmp" "${DEST}"
chmod +x "${DEST}"

echo
echo "Installed: ${DEST}"
echo
echo "Add to Steam (one time):"
echo "  1. In Desktop Mode open Steam > Games > Add a Non-Steam Game to My Library."
echo "  2. Browse to ${DEST} (set file type to All Files) and add it."
echo "  3. Rename the shortcut to Moonlight Deck; it will show in Game Mode."
echo
echo "Future updates: re-run this script. The shortcut keeps working because the path is unchanged."
