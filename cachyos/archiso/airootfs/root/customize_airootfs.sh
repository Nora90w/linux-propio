#!/usr/bin/env bash
# Nora's Build: último paso al armar la ISO (corre dentro del sistema de la ISO).
set -e
/usr/bin/noras-marca
# El kernel del anticheat no se usa en el USB; se queda dentro del sistema
# (/usr/lib/modules) y el instalador lo copia a /boot del disco.
rm -f /boot/vmlinuz-linux-cachyos-eac /boot/initramfs-linux-cachyos-eac*.img
# Kernel de Fedora para el USB (Secure Boot sin registrar llaves): módulos + initramfs del USB
if [[ -f /etc/noras-build/fedora-kver && -f /boot/vmlinuz-fedora ]]; then
    depmod "$(cat /etc/noras-build/fedora-kver)"
    mkinitcpio -p fedora || echo "mkinitcpio fedora terminó con avisos"
    test -s /boot/initramfs-fedora.img
    ls -la /boot/vmlinuz-fedora /boot/initramfs-fedora.img
fi
# Node.js tiene que funcionar (Desktop Commander y otras herramientas lo usan)
if command -v node >/dev/null; then
    node -v || { echo "AVISO: node no arranca (bibliotecas desajustadas)"; ldd /usr/bin/node | grep "not found"; pacman -S --noconfirm simdjson nodejs || true; node -v || true; }
fi
