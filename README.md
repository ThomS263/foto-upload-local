# Foto-Upload Local

![Foto-Upload Local Desktop-App](docs/screenshots/desktop-app.png)

Foto-Upload Local startet die bewährte Foto-Upload-Webanwendung direkt auf einem Linux-Laptop. Gäste im selben WLAN scannen den angezeigten QR-Code und laden ihre Bilder ohne Cloud hoch.

## Installation unter KDE Plasma 6

```bash
git clone https://github.com/ThomS263/foto-upload-local.git
cd foto-upload-local
./install.sh
```

Danach **Foto-Upload Local** im Anwendungsmenü starten. Das Plasma-Widget kann über „Miniprogramme hinzufügen“ auf den Desktop oder ins Panel gelegt werden.

## Ablauf

1. Zielordner und Port wählen.
2. „Event starten“ drücken.
3. QR-Code von den Gästen scannen lassen.
4. Nach der Feier „Stoppen“ drücken.

Laptop und Handys müssen sich im selben WLAN befinden. Bei aktivierter Firewall muss der gewählte TCP-Port für das lokale Netzwerk freigegeben sein. Die App veröffentlicht nichts automatisch im Internet.

## Pakete

- Desktop-App mit lokalem Server
- AppStream-Metadaten für Discover
- Plasma-6-Widget für KDE Store
- Flatpak-Vorbereitung unter `flatpak/`

Lizenz: AGPL-3.0-or-later
