import socket
import threading
import webbrowser
from pathlib import Path
from tkinter import BOTH, LEFT, X, Button, Entry, Frame, Label, StringVar, Tk, filedialog, messagebox

import qrcode
from PIL import Image, ImageTk
from werkzeug.serving import make_server

from foto_upload import create_app


def local_ip():
    probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        probe.connect(("1.1.1.1", 80))
        return probe.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        probe.close()


class Desktop:
    def __init__(self):
        self.root = Tk()
        self.root.title("Foto-Upload Local")
        self.root.geometry("560x620")
        self.root.minsize(460, 540)
        icon_path = Path(__file__).with_name("icon.png")
        self.window_icon = ImageTk.PhotoImage(Image.open(icon_path))
        self.root.iconphoto(True, self.window_icon)
        self.server = None
        self.folder = StringVar(value="~/Pictures/Foto-Upload")
        self.port = StringVar(value="8080")
        self.status = StringVar(value="Bereit zum Starten")
        self.url = StringVar(value="")
        self.qr_photo = None
        self.build()
        self.root.protocol("WM_DELETE_WINDOW", self.close)

    def build(self):
        Label(self.root, text="Foto-Upload Local", font=("Sans", 24, "bold")).pack(pady=(28, 4))
        Label(self.root, text="Fotos bei Feiern direkt über dein WLAN sammeln.").pack(pady=(0, 24))
        form = Frame(self.root); form.pack(fill=X, padx=28)
        Label(form, text="Speicherordner", anchor="w").pack(fill=X)
        row = Frame(form); row.pack(fill=X, pady=(4, 14))
        Entry(row, textvariable=self.folder).pack(side=LEFT, fill=X, expand=True)
        Button(row, text="Auswählen", command=self.choose).pack(side=LEFT, padx=(8, 0))
        Label(form, text="Port", anchor="w").pack(fill=X)
        Entry(form, textvariable=self.port).pack(fill=X, pady=(4, 18))
        actions = Frame(form); actions.pack(fill=X)
        self.start_button = Button(actions, text="Event starten", command=self.start, height=2)
        self.start_button.pack(side=LEFT, fill=X, expand=True)
        self.stop_button = Button(actions, text="Stoppen", command=self.stop, state="disabled", height=2)
        self.stop_button.pack(side=LEFT, padx=(8, 0))
        Label(self.root, textvariable=self.status, font=("Sans", 12, "bold")).pack(pady=(24, 4))
        link = Label(self.root, textvariable=self.url, fg="#28745c", cursor="hand2")
        link.pack(); link.bind("<Button-1>", lambda _event: self.open())
        self.qr = Label(self.root); self.qr.pack(pady=16, fill=BOTH, expand=True)
        Button(self.root, text="Im Browser öffnen", command=self.open).pack(pady=(0, 24))

    def choose(self):
        selected = filedialog.askdirectory(initialdir=self.folder.get())
        if selected: self.folder.set(selected)

    def start(self):
        try:
            port = int(self.port.get())
            if not 1024 <= port <= 65535: raise ValueError
        except ValueError:
            messagebox.showerror("Ungültiger Port", "Bitte einen Port zwischen 1024 und 65535 eingeben.")
            return
        target = Path(self.folder.get()).expanduser().resolve()
        target.mkdir(parents=True, exist_ok=True)
        address = f"http://{local_ip()}:{port}"
        try:
            flask_app = create_app({"DATA_DIR": str(target), "PUBLIC_URL": address})
            self.server = make_server("0.0.0.0", port, flask_app, threaded=True)
        except OSError as error:
            messagebox.showerror("Start fehlgeschlagen", f"Der Port ist möglicherweise bereits belegt.\n\n{error}")
            return
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.url.set(address); self.status.set("Läuft im lokalen WLAN")
        image = qrcode.make(address).resize((250, 250))
        self.qr_photo = ImageTk.PhotoImage(image)
        self.qr.configure(image=self.qr_photo)
        self.start_button.configure(state="disabled"); self.stop_button.configure(state="normal")

    def open(self):
        if self.url.get(): webbrowser.open(self.url.get())

    def stop(self):
        if self.server: self.server.shutdown(); self.server = None
        self.status.set("Gestoppt"); self.url.set(""); self.qr.configure(image="")
        self.start_button.configure(state="normal"); self.stop_button.configure(state="disabled")

    def close(self):
        self.stop(); self.root.destroy()

    def run(self): self.root.mainloop()


def main(): Desktop().run()
