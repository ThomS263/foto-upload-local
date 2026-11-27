import io, os, shutil, socket, subprocess, sys, threading
from pathlib import Path
import qrcode
from flask import jsonify, send_file
from PySide6.QtCore import QObject, Property, QTimer, QUrl, Signal, Slot
from PySide6.QtGui import QAction, QDesktopServices, QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtWidgets import QApplication, QFileDialog, QMenu, QSystemTrayIcon
from werkzeug.serving import make_server
from foto_upload import create_app

def local_ip():
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try: probe.connect(("1.1.1.1", 80)); return probe.getsockname()[0]
    except OSError: return "127.0.0.1"
    finally: probe.close()

class Backend(QObject):
    changed = Signal()
    def __init__(self, app):
        super().__init__(); self.app=app; self.server=self.flask_app=self.inhibitor=None
        self._folder="~/Pictures/Foto-Upload"; self._port="8080"; self._status="Bereit zum Starten"; self._url=""; self._diagnosis="Noch nicht geprüft"; self._stats="Keine aktive Veranstaltung"; self._events="Noch keine Alben"
        self.timer=QTimer(self); self.timer.timeout.connect(self.refresh); self.timer.start(5000)
    folder=Property(str,lambda self:self._folder,notify=changed); port=Property(str,lambda self:self._port,notify=changed)
    status=Property(str,lambda self:self._status,notify=changed); url=Property(str,lambda self:self._url,notify=changed)
    diagnosis=Property(str,lambda self:self._diagnosis,notify=changed); stats=Property(str,lambda self:self._stats,notify=changed)
    events=Property(str,lambda self:self._events,notify=changed)
    running=Property(bool, lambda self:self.server is not None, notify=changed)
    @Slot(str)
    def setFolder(self,v): self._folder=v; self.changed.emit()
    @Slot(str)
    def setPort(self,v): self._port=v; self.changed.emit()
    @Slot()
    def chooseFolder(self):
        value=QFileDialog.getExistingDirectory(None,"Speicherordner",str(Path(self._folder).expanduser()))
        if value: self._folder=value; self.changed.emit()
    @Slot()
    def diagnose(self):
        try:
            with socket.socket() as probe: probe.bind(("0.0.0.0",int(self._port)))
            port="Port frei"
        except (OSError,ValueError): port="Port belegt/ungültig"
        firewall="Firewallstatus unbekannt"
        if shutil.which("ufw"):
            result=subprocess.run(["ufw","status"],capture_output=True,text=True,timeout=3); firewall="UFW aktiv" if "Status: active" in result.stdout else "UFW nicht aktiv"
        self._diagnosis=f"IP: {local_ip()} · {port} · {firewall}"; self.changed.emit()
    @Slot()
    def start(self):
        if self.server:return
        try:
            port=int(self._port)
            if not 1024<=port<=65535: raise ValueError("Port muss zwischen 1024 und 65535 liegen")
            target=Path(self._folder).expanduser().resolve(); target.mkdir(parents=True,exist_ok=True); self._url=f"http://{local_ip()}:{port}"
            self.flask_app=create_app({"DATA_DIR":str(target),"PUBLIC_URL":self._url}); store=self.flask_app.extensions["albums"]
            @self.flask_app.get("/local-qr.png")
            def local_qr():
                out=io.BytesIO(); qrcode.make(self._url).save(out,format="PNG"); out.seek(0); return send_file(out,mimetype="image/png",max_age=0)
            @self.flask_app.get("/local-status.json")
            def local_status():
                events=store.events(); total=sum(sum(1 for p in store.folder(e).iterdir() if p.is_file() and not p.name.startswith(".")) for e in events.values()); return jsonify(ok=True,files=total,albums=sum(not e["archived"] for e in events.values()))
            self.server=make_server("0.0.0.0",port,self.flask_app,threaded=True); threading.Thread(target=self.server.serve_forever,daemon=True).start()
            if shutil.which("systemd-inhibit"): self.inhibitor=subprocess.Popen(["systemd-inhibit","--what=sleep","--why=Foto-Upload läuft","--mode=block","sleep","infinity"])
            self._status="Läuft im lokalen WLAN · Schlafsperre aktiv"; self.refresh(); self.app.tray.showMessage("Foto-Upload Local","Server gestartet")
        except (OSError,ValueError) as error: self.server=None; self._status=f"Start fehlgeschlagen: {error}"
        self.changed.emit()
    @Slot()
    def stop(self):
        if self.server:self.server.shutdown(); self.server=None
        if self.inhibitor:self.inhibitor.terminate(); self.inhibitor=None
        self._status="Gestoppt"; self._url=""; self._stats="Keine aktive Veranstaltung"; self.changed.emit()
    @Slot()
    def refresh(self):
        if not self.flask_app or not self.server:return
        store=self.flask_app.extensions["albums"]; events=store.events(); rows=[]; total=0
        for event in events.values():
            files=sum(1 for p in store.folder(event).iterdir() if p.is_file() and not p.name.startswith(".")); total+=files; rows.append(f"{event['title']} · {files} Dateien")
        self._events="\n".join(rows) or "Noch keine Alben"; self._stats=f"{sum(not e['archived'] for e in events.values())} aktive Alben · {total} Dateien"; self.changed.emit()
    @Slot(str,str,str)
    def createEvent(self,title,slug,password):
        if not self.flask_app:self._status="Bitte zuerst den Server starten."; self.changed.emit(); return
        try:self.flask_app.extensions["albums"].change(slug.strip(),{"title":title.strip(),"password":password},"create"); self._status=f"Album „{title.strip()}“ angelegt"; self.refresh()
        except Exception as error:self._status=str(error); self.changed.emit()
    @Slot(str)
    def open(self,path=""):
        if self._url:QDesktopServices.openUrl(QUrl(self._url+path))
    @Slot()
    def hide(self):self.app.window.hide()

class DesktopApplication(QApplication):
    def __init__(self,argv):
        super().__init__(argv); self.setQuitOnLastWindowClosed(False); icon=QIcon(str(Path(__file__).with_name("icon.png"))); self.setWindowIcon(icon)
        self.engine=QQmlApplicationEngine()
        system_qml = "/usr/lib/x86_64-linux-gnu/qt6/qml"
        if os.path.isdir(system_qml):
            self.engine.addImportPath(system_qml)
        self.backend=Backend(self); self.engine.rootContext().setContextProperty("backend",self.backend); self.engine.load(Path(__file__).with_name("main.qml"))
        if not self.engine.rootObjects():raise RuntimeError("Kirigami-Oberfläche konnte nicht geladen werden")
        self.window=self.engine.rootObjects()[0]; self.tray=QSystemTrayIcon(icon,self); menu=QMenu()
        for text,callback in (("Fenster anzeigen",self.window.show),("Server starten",self.backend.start),("Server stoppen",self.backend.stop)):
            action=QAction(text,self); action.triggered.connect(callback); menu.addAction(action)
        menu.addSeparator(); quit_action=QAction("Beenden",self); quit_action.triggered.connect(self.quitSafely); menu.addAction(quit_action); self.tray.setContextMenu(menu); self.tray.activated.connect(lambda reason:self.window.show() if reason==QSystemTrayIcon.Trigger else None); self.tray.show()
    def quitSafely(self):self.backend.stop(); self.quit()

def main():
    app=DesktopApplication(sys.argv); raise SystemExit(app.exec())
