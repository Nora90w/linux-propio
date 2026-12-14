#!/bin/bash
# Arreglo en caliente (ISO 20261214 ya instalada): fondo animado en GNOME con Hanabi + apps al día. Uso: curl -fsSL URL | sudo bash
set -e; C=70191e08e1086cc9c69cd502be3cc9e6180b435e; B=https://raw.githubusercontent.com/Nora90w/linux-propio/$C/ubuntu/sistema/usr
for f in bin/noras-fondo-animado bin/noras-juego-gnome bin/noras-actualizar lib/noras-build/noras-hanabi-instalar; do curl -fsSL "$B/$f" -o "/usr/$f"; chmod 755 "/usr/$f"; done
/usr/lib/noras-build/noras-hanabi-instalar /usr/share/gnome-shell/extensions
echo "LISTO: cierra sesión, vuelve a entrar y abre «Fondo animado»."
