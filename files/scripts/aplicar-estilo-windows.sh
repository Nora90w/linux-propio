#!/usr/bin/env bash
# Deja el aspecto "Nora's Build (estilo Windows)" como predeterminado para usuarios nuevos.
# Edita /etc/xdg/kdeglobals en vez de reemplazarlo, para no borrar ajustes de Bazzite.
set -euo pipefail

if command -v kwriteconfig6 >/dev/null; then
    kwriteconfig6 --file /etc/xdg/kdeglobals --group KDE --key LookAndFeelPackage org.norasbuild.desktop
else
    mkdir -p /etc/xdg
    printf '\n[KDE]\nLookAndFeelPackage=org.norasbuild.desktop\n' >> /etc/xdg/kdeglobals
fi

# Juegos: permitir tearing en pantalla completa (sin esto, Fortnite en "ventana a
# pantalla completa" pasa por el compositor y va con tirones y retraso).
if command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file /etc/xdg/kwinrc --group Compositing --key AllowTearing true
else
    printf '\n[Compositing]\nAllowTearing=true\n' >> /etc/xdg/kwinrc
fi
