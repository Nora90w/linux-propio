#!/usr/bin/env bash
# Nora's Build: último paso al armar la ISO (corre dentro del sistema de la ISO).
set -e
/usr/bin/noras-marca
# El kernel del anticheat no se usa en el USB; se queda dentro del sistema
# (/usr/lib/modules) y el instalador lo copia a /boot del disco.
rm -f /boot/vmlinuz-linux-cachyos-eac /boot/initramfs-linux-cachyos-eac*.img
rm -f /root/customize_airootfs.sh
