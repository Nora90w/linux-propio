#!/bin/bash
# Nora's Build 20261214 ya instalada: aplica todos los arreglos posteriores a la ISO (sin reiniciar).
# Uso: curl -fsSL https://github.com/Nora90w/linux-propio/releases/download/noras-build/actualizar.sh | sudo bash
set -euo pipefail
[ "$EUID" = 0 ] || { echo "Usa: curl ... | sudo bash"; exit 1; }
[ -x /usr/bin/noras-modo ] || { echo "Este equipo no tiene Nora's Build: descarga la ISO primero."; exit 1; }
R=https://raw.githubusercontent.com/Nora90w/linux-propio
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
# Se baja todo antes de tocar el sistema
curl -fsSL --retry 3 "$R/6f779b4e3023709a3821bd39417b0a9405339e75/arreglos/fondo-animado.sh" -o "$T/arreglos.sh"
for f in noras-benchmark noras-optimizar; do
  curl -fsSL --retry 3 "$R/9fcb9ddcf007d0362331e87723f8331275d15654/ubuntu/sistema/usr/bin/$f" -o "$T/$f"; bash -n "$T/$f"
done
bash "$T/arreglos.sh"
echo "Benchmark y Optimizador..."
if ! cmp -s "$T/noras-optimizar" /usr/bin/noras-optimizar; then
  rm -f /etc/noras-build/ajuste   # el Optimizador anterior subía potencia de más: se vuelve a cero una sola vez
fi
for f in noras-benchmark noras-optimizar; do install -m 755 "$T/$f" "/usr/bin/$f"; done
noras-modo aplicar >/dev/null 2>&1 || true
echo "LISTO: Nora's Build quedó con la última actualización."
