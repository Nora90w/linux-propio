#!/usr/bin/env bash
# Pone el nombre "Nora's Build" en el sistema (pantalla de arranque, "Acerca de", fastfetch).
# Solo cambia NAME/PRETTY_NAME. ID e ID_LIKE quedan como en Bazzite para no romper
# actualizaciones, ujust ni la detección del anticheat.
set -euo pipefail
OS=/usr/lib/os-release
sed -i \
  -e "s/^NAME=.*/NAME=\"Nora's Build\"/" \
  -e "s/^PRETTY_NAME=.*/PRETTY_NAME=\"Nora's Build (basada en Bazzite)\"/" \
  "$OS"
grep -q '^VARIANT=' "$OS" && sed -i "s/^VARIANT=.*/VARIANT=\"Nora's Build\"/" "$OS" || echo "VARIANT=\"Nora's Build\"" >> "$OS"
