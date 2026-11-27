# Veröffentlichung

## KDE Store / Plasma-Widget

Das Widget ist reines QML und erfüllt die Plasma-6-Paketstruktur. Vor jedem Upload:

```bash
python3 -m json.tool plasmoid/package/metadata.json >/dev/null
kpackagetool6 --type Plasma/Applet --install plasmoid/package
kpackagetool6 --type Plasma/Applet --show org.thoms263.fotouploadlocal
kpackagetool6 --type Plasma/Applet --remove org.thoms263.fotouploadlocal
cd plasmoid/package
zip -r ../../../foto-upload-local-plasmoid-0.3.0.zip .
```

Danach auf <https://store.kde.org/> anmelden, ein neues Produkt in der Kategorie **Plasma 6 Widgets** anlegen und die ZIP-Datei hochladen. Repository, Lizenz `AGPL-3.0-or-later`, Screenshot und Versionshinweise ergänzen. Diese Kontoaktion muss der Kontoinhaber selbst bestätigen.

## Discover

Discover zeigt Anwendungen über Paketquellen wie Flathub und Erweiterungen über den KDE Store an. Die Datei `data/org.thoms263.FotoUploadLocal.metainfo.xml` enthält die geprüften AppStream-Daten. Nach Annahme des Widgets erscheint es in Discover unter Plasma-Erweiterungen. Die vollständige Desktop-App benötigt zusätzlich ein Flatpak oder ein Distributionspaket.

## Flatpak / Flathub

Vorbereitet sind:

- stabile App-ID `org.thoms263.FotoUploadLocal`
- Desktop-Datei
- AppStream-Metadaten
- 512-Pixel-App-Icon
- reproduzierbare Python-Abhängigkeiten in `pyproject.toml`
- dokumentierte Netzwerk- und Ordneranforderungen

Nach den aktuellen Flathub-Regeln dürfen KI-generierte Manifeste und automatisierte KI-Einreichungen nicht verwendet werden. Deshalb muss der Projektinhaber das Manifest selbst schreiben und die Flathub-PR selbst eröffnen. Als Vorlage dient die offizielle Flathub-Dokumentation: <https://docs.flathub.org/docs/for-app-authors/submission/>.

Das Manifest muss mindestens den aktuellen KDE- oder Freedesktop-Runtime, alle Python-Wheels als feste Quellen, `--share=network`, eine sichere Dateisystemfreigabe und die Installation der Desktop-/AppStream-Dateien enthalten. Vor dem Einreichen lokal mit `flatpak-builder --force-clean build-dir MANIFEST.yml` prüfen.

## GitHub-Release

Ein Release sollte enthalten:

- Quellarchiv von GitHub
- `foto-upload-local-plasmoid-0.3.0.zip`
- SHA256-Prüfsummen
- Screenshot `docs/screenshots/desktop-app.png`

Der Release-Text muss erwähnen, dass die Anwendung nur im lokalen Netzwerk veröffentlicht und keine Cloud benötigt.
