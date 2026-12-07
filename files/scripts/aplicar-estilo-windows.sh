#!/usr/bin/env bash
# Deja el aspecto "Linux propio (estilo Windows)" como predeterminado para usuarios nuevos.
# Edita /etc/xdg/kdeglobals en vez de reemplazarlo, para no borrar ajustes de Bazzite.
set -euo pipefail

if command -v kwriteconfig6 >/dev/null; then
    kwriteconfig6 --file /etc/xdg/kdeglobals --group KDE --key LookAndFeelPackage org.linuxpropio.desktop
else
    mkdir -p /etc/xdg
    printf '\n[KDE]\nLookAndFeelPackage=org.linuxpropio.desktop\n' >> /etc/xdg/kdeglobals
fi
