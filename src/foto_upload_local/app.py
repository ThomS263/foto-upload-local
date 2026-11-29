import io
import os
import shutil
import socket
import subprocess
import sys
import threading
import zipfile
from pathlib import Path

import qrcode
from flask import jsonify, send_file
from PySide6.QtCore import QObject, Property, QSettings, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QAction, QDesktopServices, QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication, QFileDialog, QMenu, QSystemTrayIcon
from werkzeug.serving import make_server

from foto_upload import create_app

APP_VERSION = "0.5.0"


def local_ip():
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        probe.connect(("1.1.1.1", 80))
        return probe.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        probe.close()


def count_media(folder):
    return sum(1 for path in folder.iterdir() if path.is_file() and not path.name.startswith("."))


class Backend(QObject):
    changed = Signal()

    def __init__(self, app):
        super().__init__()
        self.app = app
        self.server = self.flask_app = self.inhibitor = None
        self.settings = QSettings("ThomS263", "FotoUploadLocal")
        self._folder = self.settings.value("folder", "~/Pictures/Foto-Upload", str)
        self._port = self.settings.value("port", "8080", str)
        self._configured = self.settings.value("configured", False, bool)
        self._autostart = self.settings.value("autostart", False, bool)
        self._status = "Bereit zum Starten"
        self._url = ""
        self._diagnosis = "Noch nicht geprüft"
        self._stats = "Keine aktive Veranstaltung"
        self._events = []
        self.timer = QTimer(self)
        self.timer.timeout.connect(self.refresh)
        self.timer.start(5000)

    folder = Property(str, lambda self: self._folder, notify=changed)
    port = Property(str, lambda self: self._port, notify=changed)
    status = Property(str, lambda self: self._status, notify=changed)
    url = Property(str, lambda self: self._url, notify=changed)
    diagnosis = Property(str, lambda self: self._diagnosis, notify=changed)
    stats = Property(str, lambda self: self._stats, notify=changed)
    events = Property("QVariantList", lambda self: self._events, notify=changed)
    running = Property(bool, lambda self: self.server is not None, notify=changed)
    configured = Property(bool, lambda self: self._configured, notify=changed)
    autostart = Property(bool, lambda self: self._autostart, notify=changed)

    @Slot(str)
    def setFolder(self, value):
        self._folder = value.strip() or "~/Pictures/Foto-Upload"
        self.settings.setValue("folder", self._folder)
        self.changed.emit()

    @Slot(str)
    def setPort(self, value):
        self._port = value.strip()
        self.settings.setValue("port", self._port)
        self.changed.emit()

    @Slot(bool)
    def setAutostart(self, enabled):
        source = Path.home() / ".local/share/applications/org.thoms263.FotoUploadLocal.desktop"
        target = Path.home() / ".config/autostart/org.thoms263.FotoUploadLocal.desktop"
        try:
            target.parent.mkdir(parents=True, exist_ok=True)
            if enabled:
                if not source.is_file():
                    raise OSError("Bitte die App zuerst mit install.sh installieren.")
                shutil.copy2(source, target)
            else:
                target.unlink(missing_ok=True)
            self._autostart = enabled
            self.settings.setValue("autostart", enabled)
            self._status = "Autostart wurde aktualisiert."
        except OSError as error:
            self._status = f"Autostart konnte nicht geändert werden: {error}"
        self.changed.emit()

    @Slot()
    def finishSetup(self):
        self._configured = True
        self.settings.setValue("configured", True)
        self._status = "Einrichtung abgeschlossen – du kannst das Event starten."
        self.changed.emit()

    @Slot()
    def chooseFolder(self):
        value = QFileDialog.getExistingDirectory(
            None, "Speicherordner", str(Path(self._folder).expanduser())
        )
        if value:
            self.setFolder(value)

    @Slot()
    def openFolder(self):
        target = Path(self._folder).expanduser().resolve()
        target.mkdir(parents=True, exist_ok=True)
        QDesktopServices.openUrl(QUrl.fromLocalFile(str(target)))

    @Slot()
    def diagnose(self):
        target = Path(self._folder).expanduser()
        target.mkdir(parents=True, exist_ok=True)
        usage = shutil.disk_usage(target)
        messages = [f"Foto-Upload Local {APP_VERSION}", f"Lokale Adresse: {local_ip()}",
                    f"Freier Speicher: {usage.free / 1_000_000_000:.1f} GB"]
        try:
            port = int(self._port)
            if not 1024 <= port <= 65535:
                raise ValueError
            if self.server:
                messages.append(f"Port {port}: durch Foto-Upload belegt")
            else:
                with socket.socket() as probe:
                    probe.bind((local_ip(), port))
                messages.append(f"Port {port}: frei")
        except ValueError:
            messages.append("Port: bitte eine Zahl zwischen 1024 und 65535 eingeben")
        except OSError:
            messages.append(f"Port {self._port}: bereits durch ein anderes Programm belegt")
        if shutil.which("ufw"):
            try:
                result = subprocess.run(
                    ["ufw", "status"], capture_output=True, text=True, timeout=3, check=False
                )
                if "Status: active" in result.stdout:
                    messages.append(f"UFW aktiv: gegebenenfalls sudo ufw allow {self._port}/tcp")
                else:
                    messages.append("UFW: nicht aktiv")
            except OSError:
                messages.append("Firewallstatus konnte nicht gelesen werden")
        messages.append("Handy und Laptop müssen im selben WLAN sein")
        self._diagnosis = "\n".join(messages)
        self.changed.emit()

    @Slot()
    def start(self):
        if self.server:
            return
        try:
            port = int(self._port)
            if not 1024 <= port <= 65535:
                raise ValueError("Port muss zwischen 1024 und 65535 liegen")
            target = Path(self._folder).expanduser().resolve()
            target.mkdir(parents=True, exist_ok=True)
            self._url = f"http://{local_ip()}:{port}"
            self.flask_app = create_app({"DATA_DIR": str(target), "PUBLIC_URL": self._url})
            store = self.flask_app.extensions["albums"]

            @self.flask_app.get("/local-qr.png")
            def local_qr():
                output = io.BytesIO()
                qrcode.make(self._url).save(output, format="PNG")
                output.seek(0)
                return send_file(output, mimetype="image/png", max_age=0)

            @self.flask_app.get("/local-status.json")
            def local_status():
                events = store.events()
                total = sum(count_media(store.folder(event)) for event in events.values())
                return jsonify(ok=True, version=APP_VERSION, files=total,
                    albums=sum(not event["archived"] for event in events.values()))

            self.server = make_server(local_ip(), port, self.flask_app, threaded=True)
            threading.Thread(target=self.server.serve_forever, daemon=True).start()
            if shutil.which("systemd-inhibit"):
                self.inhibitor = subprocess.Popen([
                    "systemd-inhibit", "--what=sleep", "--why=Foto-Upload läuft",
                    "--mode=block", "sleep", "infinity",
                ])
            self.finishSetup()
            self._status = "Läuft im lokalen WLAN · Schlafsperre aktiv"
            self.refresh()
            self.app.tray.showMessage("Foto-Upload Local", "Server gestartet")
        except (OSError, ValueError) as error:
            self.server = None
            self._status = f"Start fehlgeschlagen: {error}"
        self.changed.emit()

    @Slot()
    def stop(self):
        if self.server:
            self.server.shutdown()
            self.server = None
        if self.inhibitor:
            self.inhibitor.terminate()
            self.inhibitor = None
        self._status = "Gestoppt"
        self._url = ""
        self._stats = "Keine aktive Veranstaltung"
        self.changed.emit()

    @Slot()
    def refresh(self):
        if not self.flask_app or not self.server:
            return
        store = self.flask_app.extensions["albums"]
        events = store.events()
        rows = []
        total = 0
        for slug, event in events.items():
            files = count_media(store.folder(event))
            total += files
            rows.append({"slug": slug, "title": event["title"], "files": files,
                "archived": bool(event["archived"])})
        self._events = sorted(rows, key=lambda row: (row["archived"], row["title"].lower()))
        self._stats = f"{sum(not event['archived'] for event in events.values())} aktive Alben · {total} Dateien"
        self.changed.emit()

    @Slot(str, str, str)
    def createEvent(self, title, slug, password):
        if not self.flask_app:
            self._status = "Bitte zuerst den Server starten."
            self.changed.emit()
            return
        try:
            self.flask_app.extensions["albums"].change(
                slug.strip(), {"title": title.strip(), "password": password}, "create")
            self._status = f"Album „{title.strip()}“ angelegt"
            self.refresh()
        except Exception as error:
            self._status = str(error)
            self.changed.emit()

    @Slot(str, bool)
    def archiveEvent(self, slug, archived):
        if not self.flask_app:
            return
        try:
            action = "archive" if archived else "restore"
            self.flask_app.extensions["albums"].change(slug, {}, action)
            self._status = "Album archiviert." if archived else "Album wieder aktiviert."
            self.refresh()
        except Exception as error:
            self._status = str(error)
            self.changed.emit()

    @Slot(str)
    def exportEvent(self, slug):
        if not self.flask_app:
            return
        store = self.flask_app.extensions["albums"]
        event = store.events().get(slug)
        if not event:
            return
        destination, _ = QFileDialog.getSaveFileName(
            None, "Album exportieren", f"{slug}.zip", "ZIP-Archiv (*.zip)")
        if not destination:
            return
        if not destination.lower().endswith(".zip"):
            destination += ".zip"
        try:
            source_folder = store.folder(event).resolve()
            destination_path = Path(destination).expanduser().resolve()
            if destination_path.parent == source_folder:
                raise OSError("Bitte das ZIP außerhalb des Albumordners speichern.")
            with zipfile.ZipFile(destination, "w", zipfile.ZIP_DEFLATED, allowZip64=True) as archive:
                for path in source_folder.iterdir():
                    if path.is_file() and not path.is_symlink() and not path.name.startswith("."):
                        archive.write(path, path.name)
            self._status = f"Album nach {destination} exportiert."
        except OSError as error:
            self._status = f"Export fehlgeschlagen: {error}"
        self.changed.emit()

    @Slot(str)
    def open(self, path=""):
        if self._url:
            QDesktopServices.openUrl(QUrl(self._url + path))

    @Slot()
    def hide(self):
        self.app.window.hide()


class DesktopApplication(QApplication):
    def __init__(self, argv):
        super().__init__(argv)
        self.setOrganizationName("ThomS263")
        self.setApplicationName("FotoUploadLocal")
        self.setQuitOnLastWindowClosed(False)
        icon = QIcon(str(Path(__file__).with_name("icon.png")))
        self.setWindowIcon(icon)
        self.engine = QQmlApplicationEngine()
        system_qml = "/usr/lib/x86_64-linux-gnu/qt6/qml"
        if os.path.isdir(system_qml):
            self.engine.addImportPath(system_qml)
        self.backend = Backend(self)
        self.engine.rootContext().setContextProperty("backend", self.backend)
        self.engine.load(Path(__file__).with_name("main.qml"))
        if not self.engine.rootObjects():
            raise RuntimeError("Kirigami-Oberfläche konnte nicht geladen werden")
        self.window = self.engine.rootObjects()[0]
        self.tray = QSystemTrayIcon(icon, self)
        menu = QMenu()
        for text, callback in (("Fenster anzeigen", self.window.show),
            ("Server starten", self.backend.start), ("Server stoppen", self.backend.stop),
            ("Upload-Ordner öffnen", self.backend.openFolder)):
            action = QAction(text, self)
            action.triggered.connect(callback)
            menu.addAction(action)
        menu.addSeparator()
        quit_action = QAction("Beenden", self)
        quit_action.triggered.connect(self.quitSafely)
        menu.addAction(quit_action)
        self.tray.setContextMenu(menu)
        self.tray.activated.connect(
            lambda reason: self.window.show() if reason == QSystemTrayIcon.Trigger else None)
        self.tray.show()

    def quitSafely(self):
        self.backend.stop()
        self.quit()


def main():
    app = DesktopApplication(sys.argv)
    raise SystemExit(app.exec())
