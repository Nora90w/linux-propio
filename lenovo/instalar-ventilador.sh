#!/bin/bash
# Nora's Build: ventilador siempre encendido (Extreme Cooling) en Lenovo Legion, con Secure Boot.
set -e
export DEBIAN_FRONTEND=noninteractive
B=https://raw.githubusercontent.com/nora90w/linux-propio/${RAMA:-claude/project-thread-np6f91}/lenovo
D=/usr/src/noras-ventilador-1.0
grep -q LENOVO /sys/class/dmi/id/sys_vendor || { echo "Este equipo no es Lenovo."; exit 1; }
apt-get install -y dkms build-essential "linux-headers-$(uname -r)" mokutil >/dev/null
modprobe -r noras_ventilador 2>/dev/null; dkms remove noras-ventilador/1.0 --all >/dev/null 2>&1 || true
mkdir -p $D
for f in noras_ventilador.c Makefile dkms.conf; do curl -fsSL $B/$f -o $D/$f; done
dkms install noras-ventilador/1.0 </dev/null
echo noras_ventilador > /etc/modules-load.d/noras-ventilador.conf
K=/var/lib/shim-signed/mok/MOK.der
if mokutil --test-key $K 2>&1 | grep -q "already enrolled"; then
  modprobe noras_ventilador && echo "LISTO: ventilador al maximo." || echo "No cargo: mira 'sudo dmesg | grep noras'"
else
  printf '12345678\n12345678\n' | mokutil --import $K
  echo "FALTA 1 PASO: reinicia. En la pantalla azul: Enroll MOK > Continue > Yes > clave 12345678 > Reboot."
fi
