#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
version="0.1.0"
mkdir -p "$root/dist"
(
  cd "$root/plasmoid/package"
  zip -qr "$root/dist/foto-upload-local-plasmoid-$version.zip" .
)
sha256sum "$root/dist/foto-upload-local-plasmoid-$version.zip" > "$root/dist/SHA256SUMS"
echo "Release-Dateien wurden unter dist/ erstellt."
