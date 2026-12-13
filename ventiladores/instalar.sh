#!/bin/bash
# Instala Nora's Ventiladores en un Nora's Build ya instalado.
set -e
export DEBIAN_FRONTEND=noninteractive
B=https://raw.githubusercontent.com/nora90w/linux-propio/${RAMA:-claude/project-thread-np6f91}/ventiladores
apt-get install -y zenity >/dev/null
curl -fsSL $B/noras-ventiladores -o /usr/bin/noras-ventiladores && chmod 755 /usr/bin/noras-ventiladores
curl -fsSL $B/noras-ventiladores.service -o /etc/systemd/system/noras-ventiladores.service
curl -fsSL $B/noras-ventiladores.desktop -o /usr/share/applications/noras-ventiladores.desktop
curl -fsSL $B/modprobe-ventiladores.conf -o /etc/modprobe.d/noras-ventiladores.conf
systemctl daemon-reload; systemctl enable --now noras-ventiladores
echo "Detectado:"; noras-ventiladores detectar || true
echo "LISTO: abre 'Nora's Ventiladores' en el menú."
