# Was du für Flathub selbst schreiben musst

Flathub untersagt KI-generierte Manifeste und automatisierte KI-Einreichungen. Diese Datei ist deshalb nur eine Arbeits- und Prüfliste. Kopiere sie nicht als Manifest. Schreibe die eigentliche YAML-Datei selbst und prüfe jede Zeile anhand der Flathub-Dokumentation.

## 1. Datei und App-ID

Erstelle im Wurzelverzeichnis deines späteren Flathub-Repositories selbst eine Datei mit dem Namen:

`org.thoms263.FotoUploadLocal.yml`

Trage darin die bereits festgelegte App-ID `org.thoms263.FotoUploadLocal` ein. Dateiname, App-ID, Desktop-Datei und Metainfo-ID müssen exakt übereinstimmen.

## 2. Runtime eigenständig auswählen

Suche in der aktuellen Flathub-Dokumentation nach der neuesten stabilen Runtime. Entscheide selbst zwischen einer KDE- und einer Freedesktop-Runtime. Notiere:

- Runtime-Name
- aktuelle stabile Runtime-Version
- passendes SDK
- Startbefehl `foto-upload-local`

Verwende keine veraltete Version aus einem Beispiel oder aus diesem Repository.

## 3. Berechtigungen begründen

Die Anwendung benötigt Netzwerkzugriff, weil sie im lokalen WLAN einen HTTP-Server bereitstellt. Formuliere diese Begründung selbst in der PR.

Für Fotos sollte keine pauschale Freigabe des gesamten Home-Verzeichnisses verwendet werden. Prüfe zuerst, ob ein Dateiauswahl-Portal ausreicht. Falls eine feste Dateisystemfreigabe nötig ist, wähle die kleinstmögliche Freigabe und begründe sie.

Nicht erforderlich sind Kamera, Mikrofon, Standort, D-Bus-Systemdienste, Gerätezugriff oder vollständiger Home-Zugriff.

## 4. Quellen fest eintragen

Flathub baut ohne Netzwerkzugriff während des Builds. Du musst deshalb selbst für jede Abhängigkeit eine feste, öffentlich erreichbare Quelle mit Prüfsumme eintragen:

- Foto-Upload-Local-Quellarchiv des gewünschten GitHub-Releases
- Flask
- Werkzeug
- qrcode
- Pillow
- itsdangerous
- pillow-heif
- alle transitiven Python-Abhängigkeiten

Verwende niemals bewegliche Branches oder `latest`. Kontrolliere jede URL und SHA256-Prüfsumme selbst. Die Python-Quellen können mit den von Flathub empfohlenen Werkzeugen vorbereitet werden; das resultierende Manifest musst du anschließend manuell lesen und verantworten.

## 5. Installationsschritte selbst formulieren

Der Build muss folgende Dateien in die üblichen Flatpak-Pfade installieren:

- Python-Paket und Startbefehl
- `org.thoms263.FotoUploadLocal.desktop`
- `org.thoms263.FotoUploadLocal.metainfo.xml`
- `org.thoms263.FotoUploadLocal.png` als App-Icon

Schreibe die Build-Befehle selbst. Prüfe danach im fertigen Flatpak, ob der Startbefehl ohne das Quellverzeichnis funktioniert.

## 6. Lokal prüfen

Führe die offiziellen Prüfungen selbst aus:

1. Manifest mit `flatpak-builder --force-clean` bauen.
2. Das erzeugte Paket installieren.
3. Anwendung aus Discover beziehungsweise dem KDE-Menü starten.
4. Testevent starten.
5. QR-Code mit einem Handy im selben WLAN öffnen.
6. Foto hochladen und Zielordner kontrollieren.
7. Server stoppen und erneut starten.
8. AppStream-Datei mit `appstreamcli validate --no-net` prüfen.
9. Berechtigungen mit `flatpak info --show-permissions` kontrollieren.

Dokumentiere Betriebssystem, Plasma-Version, Flatpak-Version und Testergebnis in deinen eigenen Worten.

## 7. Flathub-PR selbst erstellen

Eröffne die Einreichung persönlich nach der offiziellen Anleitung. Im PR-Text solltest du selbst erklären:

- was Foto-Upload Local macht
- warum Netzwerkzugriff benötigt wird
- wo Fotos gespeichert werden
- dass keine Cloud und kein Benutzerkonto nötig sind
- welche Tests du durchgeführt hast
- dass KI bei Code oder Dokumentation beteiligt war, soweit die aktuelle Flathub-Regel eine Offenlegung verlangt

Beantworte Rückfragen der Reviewer selbst. Verwende keine automatisch erzeugten Antworten.

Offizielle Einstiegsseiten:

- <https://docs.flathub.org/docs/for-app-authors/requirements/>
- <https://docs.flathub.org/docs/for-app-authors/submission/>
- <https://docs.flatpak.org/en/latest/flatpak-builder.html>
