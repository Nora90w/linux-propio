#!/bin/bash
# Nora's Ventiladores: instala la app. Usa solo drivers del kernel firmado (sin MOK propia, apto EAC).
# Sirve para notebooks, PC de escritorio y all-in-one. Detecta por capacidad, no por nombre de modelo.
set -e
export DEBIAN_FRONTEND=noninteractive
RAMA=${RAMA:-claude/project-thread-np6f91}
RAW=https://raw.githubusercontent.com/nora90w/linux-propio/$RAMA
T=$(mktemp -d); cd "$T"
echo "1/2 Paquetes..."
apt-get install -y zenity >/dev/null

# SIN drivers propios: EAC (Fortnite) rechaza cualquier llave MOK propia. Solo drivers del kernel firmado por Canonical.
echo "2/2 App..."
for f in noras-ventiladores:/usr/bin/noras-ventiladores noras-ventiladores.service:/etc/systemd/system/noras-ventiladores.service \
         noras-ventiladores.desktop:/usr/share/applications/noras-ventiladores.desktop modprobe-ventiladores.conf:/etc/modprobe.d/noras-ventiladores.conf; do
  curl -fsSL "$RAW/ventiladores/${f%%:*}" -o "${f#*:}"; done
chmod 755 /usr/bin/noras-ventiladores
systemctl daemon-reload; systemctl enable --now noras-ventiladores >/dev/null 2>&1
/usr/bin/noras-ventiladores preparar
echo "Detectado:"; /usr/bin/noras-ventiladores detectar | sed 's/^/   /'
echo "LISTO: abre 'Nora's Ventiladores' en el menú."
rm -rf "$T"
