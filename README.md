# Foto-Upload Local

<img src="docs/screenshots/desktop-app.png" width="900" alt="Foto-Upload Local Desktop-App">

Foto-Upload Local startet die bewährte Foto-Upload-Webanwendung direkt auf einem Linux-Laptop. Gäste im selben WLAN scannen den angezeigten QR-Code und laden ihre Bilder ohne Cloud hoch.

Version 0.6.0 verwendet Qt/Kirigami und bietet System-Tray, Schlafsperre, einen Einrichtungsbereich, gespeicherte Einstellungen, Netzwerkdiagnose, Autostart, Albumverwaltung, ZIP-Export und Live-Statistiken. Das Plasma-Widget zeigt QR-Code, Serverversion und Uploadzahlen über die lokale Serveradresse und erklärt Verbindungsfehler verständlich.

Das Plasma-Widget ist eine Fernbedienung und Statusanzeige. Für den eigentlichen Foto-Server muss die Desktop-App über `./install.sh` installiert sein.

## Installation unter KDE Plasma 6

```bash
sudo apt install python3-venv qml6-module-org-kde-kirigami
git clone https://github.com/ThomS263/foto-upload-local.git
cd foto-upload-local
./install.sh
```

Auf anderen Distributionen werden entsprechend Python 3, Qt 6, Kirigami 6 und `kpackagetool6` benötigt. Das Installationsskript prüft Kirigami auf Debian/Ubuntu und zeigt bei einer fehlenden Abhängigkeit den passenden Befehl an.

Danach **Foto-Upload Local** im Anwendungsmenü starten. Das Plasma-Widget kann über „Miniprogramme hinzufügen“ auf den Desktop oder ins Panel gelegt werden. Es zeigt den Serverstatus, startet die Desktop-App und öffnet Upload-Seite oder Verwaltung. Die Serveradresse ist in den Widget-Einstellungen änderbar.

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
