#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
venv="${XDG_DATA_HOME:-$HOME/.local/share}/foto-upload-local/venv"
if command -v apt-get >/dev/null && ! dpkg-query -W -f='${Status}' qml6-module-org-kde-kirigami 2>/dev/null | grep -q "install ok installed"; then
    echo "Kirigami fehlt. Bitte zuerst installieren:"
    echo "  sudo apt install qml6-module-org-kde-kirigami"
    exit 1
fi
python3 -m venv "$venv"
"$venv/bin/pip" install --upgrade pip
"$venv/bin/pip" install "$root"
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/share/icons/hicolor/512x512/apps" "$HOME/.local/share/metainfo"
ln -sf "$venv/bin/foto-upload-local" "$HOME/.local/bin/foto-upload-local"
install -m 0644 "$root/data/org.thoms263.FotoUploadLocal.desktop" "$HOME/.local/share/applications/"
install -m 0644 "$root/data/org.thoms263.FotoUploadLocal.png" "$HOME/.local/share/icons/hicolor/512x512/apps/"
install -m 0644 "$root/data/org.thoms263.FotoUploadLocal.metainfo.xml" "$HOME/.local/share/metainfo/"
kpackagetool6 --type Plasma/Applet --upgrade "$root/plasmoid/package" 2>/dev/null || kpackagetool6 --type Plasma/Applet --install "$root/plasmoid/package"
echo "Foto-Upload Local wurde installiert. Gegebenenfalls einmal ab- und anmelden."
