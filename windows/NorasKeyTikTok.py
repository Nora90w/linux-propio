#!/usr/bin/env python3
# Nora's Key TikTok (gratis, Windows y Linux): saca la URL y la clave de transmisión de TikTok (vía Streamlabs),
# muestra el país del servidor, busca uno cercano a Chile, la guarda en OBS (Aitum Multistream/Vertical) y la copia.
# De fábrica NO guarda nada: la sesión y la clave viven solo en memoria y se olvidan al cerrar la app.
# Si la persona elige recordarla, queda CIFRADA con el ID de hardware de este PC: si alguien copia el archivo a otro PC, no sirve.
import base64, glob, hashlib, hmac, json, os, platform, re, secrets, subprocess, sys, threading, time
import tkinter as tk, webbrowser, http.server, socket, urllib.parse
from tkinter import messagebox, simpledialog
try:
    import requests
except ImportError:
    tk.Tk().withdraw(); messagebox.showerror("Nora's Key TikTok", "Falta 'requests'.\nLinux: sudo apt install -y python3-requests\nWindows: pip install requests"); sys.exit(1)

WIN = platform.system() == "Windows"; H = os.path.expanduser("~")
D = os.path.join(os.environ.get("APPDATA", H), "NorasBuild") if WIN else os.path.join(H, ".config/noras-build")
os.makedirs(D, exist_ok=True); SES = os.path.join(D, "tiktok-sesion.bin"); EST = os.path.join(D, "tiktok-estado.bin")
OBS = os.path.join(os.environ.get("APPDATA", ""), "obs-studio") if WIN else os.path.join(H, ".config/obs-studio")
API = "https://streamlabs.com/api/v5/slobs/tiktok"
UA = "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) StreamlabsDesktop/1.17.0 Chrome/122.0.6261.156 Electron/29.3.1 Safari/537.36"
PAIS = {"scl": ("Chile", 0), "cl": ("Chile", 0), "sa": ("Brasil (São Paulo)", 1), "br": ("Brasil", 1), "gru": ("Brasil (São Paulo)", 1), "bog": ("Colombia", 1),
        "lim": ("Perú", 1), "eze": ("Argentina", 1), "ar": ("Argentina", 1), "mx": ("México", 2), "qro": ("México", 2), "mia": ("EE. UU. (Miami)", 2),
        "va": ("EE. UU. (Virginia)", 3), "us": ("EE. UU.", 3), "useast": ("EE. UU. (este)", 3), "iad": ("EE. UU. (Virginia)", 3), "uswest": ("EE. UU. (oeste)", 4),
        "sjc": ("EE. UU. (California)", 4), "lax": ("EE. UU. (Los Ángeles)", 4), "ca": ("Canadá", 4), "gb": ("Reino Unido", 5), "lon": ("Reino Unido", 5),
        "de": ("Alemania", 5), "fra": ("Alemania (Fráncfort)", 5), "fr": ("Francia", 5), "nl": ("Países Bajos", 5), "es": ("España", 5), "au": ("Australia", 6),
        "sg": ("Singapur", 7), "my": ("Malasia", 7), "jp": ("Japón", 7), "hk": ("Hong Kong", 7), "id": ("Indonesia", 7), "th": ("Tailandia", 7), "vn": ("Vietnam", 7), "in": ("India", 7)}
INTENTOS, PAUSA = 10, 4

# ---------- cifrado ligado al hardware (sin librerías extra) ----------
def hwid():
    v = ""
    try:
        if WIN:
            import winreg
            k = winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"SOFTWARE\Microsoft\Cryptography", 0, winreg.KEY_READ | winreg.KEY_WOW64_64KEY)
            v = winreg.QueryValueEx(k, "MachineGuid")[0]
        else:
            v = open("/etc/machine-id").read().strip()
    except Exception: pass
    return hashlib.sha256(("noras-key-tiktok|" + v + "|" + platform.node()).encode()).digest()

def _flujo(k, n, largo):
    out = b""; i = 0
    while len(out) < largo: out += hashlib.sha256(k + n + i.to_bytes(4, "big")).digest(); i += 1
    return out[:largo]

def guardar(ruta, datos):
    k = hwid(); n = secrets.token_bytes(16); b = json.dumps(datos).encode()
    c = bytes(x ^ y for x, y in zip(b, _flujo(k, n, len(b)))); m = hmac.new(k, n + c, "sha256").digest()
    open(ruta, "wb").write(base64.b64encode(n + m + c))
    if not WIN: os.chmod(ruta, 0o600)

def leer(ruta):
    try:
        r = base64.b64decode(open(ruta, "rb").read()); n, m, c = r[:16], r[16:48], r[48:]; k = hwid()
        if not hmac.compare_digest(m, hmac.new(k, n + c, "sha256").digest()): return None   # otro PC: no se puede abrir
        return json.loads(bytes(x ^ y for x, y in zip(c, _flujo(k, n, len(c)))))
    except Exception: return None

# ---------- Streamlabs / TikTok ----------
def sesion(tok):
    s = requests.Session(); s.headers.update({"user-agent": UA, "authorization": f"Bearer {tok}"}); return s

def categoria(s, juego):
    try:
        for c in s.get(f"{API}/info", params={"category": juego[:25]}, timeout=20).json().get("categories", []):
            if c.get("full_name", "").lower() == juego.lower(): return c.get("game_mask_id", "")
    except Exception: pass
    return ""

def pais(url):
    h = re.sub(r"^\w+://", "", url).split("/")[0]
    m = re.search(r"[-.]([a-z]{2,6})\d{1,3}[-.]", h) or re.search(r"[-.]([a-z]{2,6})[-.]", h)
    k = m.group(1) if m else ""
    return PAIS.get(k, (f"desconocido ({k or h})", 9))

def login_web(espera=300):
    """Abre la página de inicio de sesión de Streamlabs (con TikTok) en el navegador y recibe el token solo (PKCE)."""
    ver = os.urandom(64).hex(); ch = base64.urlsafe_b64encode(hashlib.sha256(ver.encode()).digest()).decode().rstrip("=")
    r = {}
    class Hd(http.server.BaseHTTPRequestHandler):
        def log_message(self, *a): pass
        def do_GET(self):
            q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
            if "code" in q: r["code"] = q["code"][0]
            self.send_response(200); self.send_header("Content-Type", "text/html; charset=utf-8"); self.end_headers()
            self.wfile.write("<html><body style='background:#0f0f12;color:#f2f2f2;font-family:sans-serif;text-align:center;padding-top:80px'><h2>Listo. Ya puedes cerrar esta pestaña y volver a Nora's Key TikTok.</h2></body></html>".encode())
    srv = http.server.HTTPServer(("127.0.0.1", 0), Hd); port = srv.server_address[1]; srv.timeout = 1
    webbrowser.open(f"https://streamlabs.com/slobs/login?skip_splash=true&external=electron&tiktok&force_verify&origin=slobs&port={port}&code_challenge={ch}&code_flow=true")
    fin = time.time() + espera
    while "code" not in r and time.time() < fin: srv.handle_request()
    srv.server_close()
    if "code" not in r: return None
    try:
        d = requests.get("https://streamlabs.com/api/v5/slobs/auth/data", params={"code_verifier": ver, "code": r["code"]},
                         headers={"User-Agent": UA, "Accept": "*/*"}, timeout=30).json()
        return d["data"]["oauth_token"] if d.get("success") else None
    except Exception: return None

def importar_loukious():
    rutas = glob.glob(os.path.join(H, "Aplicaciones", "tiktok-key", "config.json")) + glob.glob(os.path.join(H, "*", "StreamLabsTikTok*", "config.json")) \
          + glob.glob(os.path.join(H, "Downloads", "*", "config.json")) + glob.glob(os.path.join(H, "Desktop", "config.json")) + glob.glob(os.path.join(H, "Escritorio", "config.json"))
    for p in rutas:
        try:
            d = json.load(open(p))
            if d.get("token"): return d
        except Exception: pass
    return None

def guardar_obs(url, key):
    abierto = "obs64.exe" in subprocess.run(["tasklist"], capture_output=True, text=True).stdout.lower() if WIN else \
              subprocess.run(["pgrep", "-x", "obs"], capture_output=True).returncode == 0
    if abierto: return "Cierra OBS y vuelve a apretar «Guardar en OBS» (OBS sobrescribe su configuración al cerrarse)."
    n = 0
    for f in glob.glob(os.path.join(OBS, "plugin_config", "*", "*.json")):
        try: d = json.load(open(f, encoding="utf-8"))
        except Exception: continue
        antes = n
        def walk(o):
            nonlocal n
            if isinstance(o, dict):
                if "server" in o and ("tiktok" in str(o.get("server", "")).lower() or "tiktok" in str(o.get("name", "")).lower()):
                    o["server"] = url; o["key"] = key; o["stream_key"] = key; n += 1
                for v in o.values(): walk(v)
            elif isinstance(o, list):
                for v in o: walk(v)
        walk(d)
        if n > antes:
            if not os.path.exists(f + ".noras-bak"):
                import shutil; shutil.copy2(f, f + ".noras-bak")
            json.dump(d, open(f, "w", encoding="utf-8"), indent=4)
    return f"✓ Guardado en {n} salida(s) de TikTok de OBS." if n else "No encontré una salida de TikTok en Aitum: créala una vez (nombre «TikTok») y vuelve a guardar."

# ---------- ventana ----------
NEGRO, GRIS, BLANCO, ACENTO = "#0f0f12", "#1c1c22", "#f2f2f2", "#c0c0c8"
class App:
    def __init__(s):
        s.r = tk.Tk(); s.r.title("Nora's Key TikTok"); s.r.configure(bg=NEGRO); s.r.geometry("640x480"); s.r.resizable(False, False)
        for ic in ("/usr/share/icons/hicolor/128x128/apps/noras-build-logo.png", os.path.join(os.path.dirname(sys.argv[0]), "noras-build-logo.png")):
            try: s.r.iconphoto(True, tk.PhotoImage(file=ic)); break
            except Exception: pass
        tk.Label(s.r, text="NORA'S KEY TIKTOK", bg=NEGRO, fg=BLANCO, font=("Segoe UI", 18, "bold")).pack(pady=(14, 2))
        tk.Label(s.r, text="Nora's Build", bg=NEGRO, fg=ACENTO, font=("Segoe UI", 9)).pack()
        s.info = tk.Label(s.r, text="", bg=GRIS, fg=BLANCO, font=("Segoe UI", 11), justify="left", anchor="w", padx=14, pady=10, wraplength=600)
        s.info.pack(fill="x", padx=16, pady=12)
        s.msg = tk.Label(s.r, text="", bg=NEGRO, fg=ACENTO, font=("Segoe UI", 10), wraplength=600); s.msg.pack()
        f = tk.Frame(s.r, bg=NEGRO); f.pack(pady=10); s.bots = []
        for i, (t, c) in enumerate([("Buscar el más cercano", s.cercano), ("Regenerar", s.regenerar), ("Guardar en OBS", s.obs),
                                    ("Copiar clave", s.copiar), ("Copiar URL", s.copiar_url), ("Cerrar sesión", s.salir), ("Título y juego", s.titulo), ("Detener streaming", s.detener)]):
            b = tk.Button(f, text=t, command=c, bg=GRIS, fg=BLANCO, activebackground=ACENTO, relief="flat", font=("Segoe UI", 10), padx=10, pady=6, width=18)
            b.grid(row=i // 3, column=i % 3, padx=5, pady=5); s.bots.append(b)
        s.cfg = leer(SES); s.recordar = bool(s.cfg)   # solo hay sesión en disco si la persona eligió recordarla
        if not s.cfg: s.login()
        e = leer(EST) or {}; s.url, s.key, s.sid = e.get("rtmp", ""), e.get("key", ""), e.get("id")
        s.s = sesion(s.cfg["token"]); s.cat = None; s.pintar()
        if not s.url: s.en_hilo(s._regenerar)
        s.r.mainloop()

    def login(s):
        d = importar_loukious()
        if d and messagebox.askyesno("Nora's Key TikTok", "Encontré tu sesión del generador de Loukious.\n¿Usarla?"):
            tok, titulo, juego = d["token"], d.get("title") or "En directo", d.get("game") or "Fortnite"
        else:
            s.r.update()   # ventana visible detrás del aviso: así aparece en la barra de tareas
            if not messagebox.askokcancel("Nora's Key TikTok", "Se abrirá tu navegador para que inicies sesión con TU cuenta de TikTok (vía Streamlabs).\nCuando termines, vuelve aquí.", parent=s.r): sys.exit(0)
            s.r.withdraw(); tok = login_web()
            s.r.deiconify()
            if not tok: messagebox.showerror("Nora's Key TikTok", "No se pudo iniciar sesión (tiempo agotado o cancelado). Ábrelo de nuevo."); sys.exit(1)
            titulo, juego = "En directo con Nora's Build", "Fortnite"
        s.cfg = {"token": tok.strip(), "title": titulo, "game": juego, "audience_type": "0"}
        s.recordar = messagebox.askyesno("Nora's Key TikTok", "¿Recordar tu cuenta en este PC?\n\nNo (recomendado): al cerrar la app se olvida todo y nadie más puede transmitir en tu cuenta desde aquí.\nSí: la próxima vez entra directo. Úsalo solo si el PC es tuyo.", default="no", parent=s.r)
        s.guardar_si(SES, s.cfg)

    def guardar_si(s, ruta, datos):
        if s.recordar: guardar(ruta, datos)

    def pintar(s, msg=None):
        if s.url:
            p, c = pais(s.url); est = "✓ cercano a Chile" if c <= 3 else ("aceptable" if c <= 5 else "lejos: usa «Buscar el más cercano»")
            s.info.config(text=f"Servidor: {p}   ({est})\n{s.url}\nClave: {s.key[:6]}…{s.key[-4:]}")
        else: s.info.config(text="Sacando la clave…")
        if msg is not None: s.msg.config(text=msg)

    def en_hilo(s, f):
        for b in s.bots: b.config(state="disabled")
        def run():
            try: m = f()
            except Exception as ex: m = f"No se pudo: {ex}\n(¿Sesión vencida? Usa «Cerrar sesión» y vuelve a entrar.)"
            s.r.after(0, lambda: (s.pintar(m), [b.config(state="normal") for b in s.bots]))
        threading.Thread(target=run, daemon=True).start()

    def _regenerar(s):
        if s.cat is None: s.cat = categoria(s.s, s.cfg.get("game", ""))
        if s.sid:
            try: s.s.post(f"{API}/stream/{s.sid}/end", timeout=20)
            except Exception: pass
        r = s.s.post(f"{API}/stream/start", files=(("title", (None, s.cfg.get("title", "En directo"))), ("device_platform", (None, "win32")),
                                                   ("category", (None, s.cat)), ("audience_type", (None, s.cfg.get("audience_type", "0")))), timeout=30).json()
        if "rtmp" not in r: raise RuntimeError(r.get("message") or r.get("error") or str(r)[:200])
        s.url, s.key, s.sid = r["rtmp"], r["key"], r.get("id"); s.guardar_si(EST, {"rtmp": s.url, "key": s.key, "id": s.sid})
        s.r.after(0, s.pintar); return ""

    def regenerar(s): s.en_hilo(s._regenerar)

    def titulo(s):
        # TikTok no deja cambiar el título de un directo hecho con clave (da "error interno"):
        # se fija aquí y se saca una clave nueva con ese título (hacerlo antes de empezar a transmitir).
        t = simpledialog.askstring("Título y juego", "Título del directo (antes de transmitir):", initialvalue=s.cfg.get("title", ""), parent=s.r)
        if not t: return
        j = simpledialog.askstring("Título y juego", "Juego o categoría:", initialvalue=s.cfg.get("game", "Fortnite"), parent=s.r) or s.cfg.get("game", "Fortnite")
        if j != s.cfg.get("game"): s.cat = None
        s.cfg.update(title=t.strip()[:100], game=j.strip()); s.guardar_si(SES, s.cfg)
        s.pintar("Sacando clave nueva con el título…"); s.en_hilo(lambda: (s._regenerar(), "Listo: título cambiado. Pulsa «Guardar en OBS» si OBS usa la clave anterior.")[1])

    def cercano(s):
        def f():
            for i in range(INTENTOS):   # cada intento anula la clave anterior: queda la última (válida)
                s.r.after(0, lambda i=i: s.msg.config(text=f"Buscando servidor cercano… intento {i + 1} de {INTENTOS}"))
                s._regenerar()
                if pais(s.url)[1] <= 3: return f"✓ Encontrado en el intento {i + 1}."
                time.sleep(PAUSA)
            return f"No salió uno cercano en {INTENTOS} intentos (TikTok elige el servidor). Prueba de nuevo en unos minutos."
        s.en_hilo(f)

    def detener(s):
        # Termina el directo en TikTok (anula la clave actual) y borra la clave guardada.
        if not messagebox.askyesno("Detener streaming", "¿Detener el streaming en TikTok? Se anula la clave actual."): return
        def f():
            if s.sid:
                try: s.s.post(f"{API}/stream/{s.sid}/end", timeout=20)
                except Exception as ex: return f"No se pudo detener: {ex}"
            s.url, s.key, s.sid = "", "", None
            try: os.remove(EST)
            except Exception: pass
            return "✓ Streaming detenido. Pulsa «Regenerar» para sacar una clave nueva."
        s.en_hilo(f)

    def obs(s): s.pintar(guardar_obs(s.url, s.key))
    def copiar(s): s.r.clipboard_clear(); s.r.clipboard_append(s.key); s.pintar("Clave copiada (Ctrl+V).")
    def copiar_url(s): s.r.clipboard_clear(); s.r.clipboard_append(s.url); s.pintar("URL copiada (Ctrl+V).")
    def salir(s):
        if messagebox.askyesno("Cerrar sesión", "¿Cerrar sesión en este PC? Se borra la sesión guardada."):
            for p in (SES, EST):
                try: os.remove(p)
                except Exception: pass
            s.r.destroy(); os.execv(sys.executable, [sys.executable] + sys.argv)

if __name__ == "__main__":
    App()
