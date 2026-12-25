# Prueba (sin red ni cuenta real): por defecto no se escribe nada en disco; solo si la persona elige recordar.
import os, sys, tempfile
os.environ["APPDATA"] = os.environ["HOME"] = tempfile.mkdtemp()
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import NorasKeyTikTok as K

class R:   # respuesta falsa de Streamlabs
    def json(s): return {"rtmp": "rtmp://prueba", "key": "clave-falsa", "id": "1", "categories": []}
class S:
    def post(s, *a, **k): return R()
    def get(s, *a, **k): return R()

K.login_web = lambda: "token-falso"; K.importar_loukious = lambda: None; K.sesion = lambda t: S()
K.messagebox.askokcancel = lambda *a, **k: True
K.App.en_hilo = lambda s, f: f()
K.tk.Tk.mainloop = lambda s, n=0: None

def probar(recordar):
    vistos = {}
    def pregunta(*a, **k): vistos.update(k); return recordar
    K.messagebox.askyesno = pregunta
    a = K.App(); a.r.destroy()
    assert a.key == "clave-falsa" and vistos.get("default") == "no"
    return [os.path.exists(p) for p in (K.SES, K.EST)]

assert probar(False) == [False, False], "guardó sin permiso"
assert probar(True) == [True, True], "no recordó"
K.login_web = lambda: sys.exit("volvió a pedir sesión")
a = K.App(); a.r.destroy(); assert a.recordar and a.cfg["token"] == "token-falso"
assert b"token-falso" not in open(K.SES, "rb").read()
print("OK: de fábrica no guarda nada; recordar es opcional y queda cifrado")
