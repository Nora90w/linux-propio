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

# Logo: N blanca sobre negro (KDE "Acerca de", fastfetch y menú inicio)
if grep -q '^LOGO=' "$OS"; then
  sed -i 's/^LOGO=.*/LOGO=noras-build-logo/' "$OS"
else
  echo 'LOGO=noras-build-logo' >> "$OS"
fi
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -f /usr/share/icons/hicolor || true

# Los asistentes propios deben ser ejecutables (Konsole no abre archivos sin +x).
chmod 0755 /usr/bin/preparar-fortnite /usr/bin/noras-build-primer-inicio /usr/bin/noras-modo

# Nombre del equipo por defecto (si no, queda el ID del contenedor de compilación).
echo "noras-build" > /etc/hostname
