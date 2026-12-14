#!/bin/bash
# Arreglo en caliente (Nora's Build 20261214 instalada): menos contraseñas, Social Stream Ninja con botones de ventana + Fondo animado seguro + códecs + Captura + dock de Ubuntu + Brave sin llavero + sudo sin aviso.
# Uso: curl -fsSL URL | sudo bash      (no reinicia nada)
set -e; export DEBIAN_FRONTEND=noninteractive; C=632566bdf2aae6e3427c448798df497810064361; B=https://raw.githubusercontent.com/Nora90w/linux-propio/$C/ubuntu/sistema
echo "1/4 Códecs de video..."; apt-get update -qq || true
apt-get install -y -qq -o Dpkg::Options::=--force-confold gstreamer1.0-libav gstreamer1.0-plugins-good gstreamer1.0-plugins-bad gstreamer1.0-plugins-ugly gstreamer1.0-vaapi gstreamer1.0-gtk4 gstreamer1.0-gl ffmpeg >/dev/null
# OBS 33 (PPA oficial, trae el navegador para el chat de Social Stream Ninja)
if ! command -v obs >/dev/null || [ ! -e /usr/lib/x86_64-linux-gnu/obs-plugins/obs-browser.so ]; then echo "   Instalando OBS..."
  [ -f /etc/apt/sources.list.d/obs-ppa.sources ] || { install -d /etc/apt/keyrings; curl -fsSL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0xBC7345F522079769F5BBE987EFC71127F425E228" | gpg --dearmor --yes -o /etc/apt/keyrings/obs-ppa.gpg
    printf 'Types: deb\nURIs: https://ppa.launchpadcontent.net/obsproject/obs-studio/ubuntu\nSuites: resolute\nComponents: main\nSigned-By: /etc/apt/keyrings/obs-ppa.gpg\n' > /etc/apt/sources.list.d/obs-ppa.sources; apt-get update -qq || true; }
  apt-get install -y -qq -o Dpkg::Options::=--force-confold obs-studio >/dev/null; fi
echo "   Audio por aplicación en OBS..."; curl -fsSL "$B/usr/lib/noras-build/noras-obs-audio-app" -o /usr/lib/noras-build/noras-obs-audio-app; chmod 755 /usr/lib/noras-build/noras-obs-audio-app
ls /usr/lib/x86_64-linux-gnu/obs-plugins/ | grep -qi pipewire-audio || /usr/lib/noras-build/noras-obs-audio-app || true
echo "2/4 Apps..."
for f in usr/bin/noras-contrasena usr/bin/noras-captura usr/bin/noras-ssn usr/bin/noras-fondo-animado usr/bin/noras-juego-gnome usr/bin/noras-actualizar usr/lib/noras-build/noras-hanabi-instalar; do curl -fsSL "$B/$f" -o "/$f"; chmod 755 "/$f"; done
mkdir -p /usr/share/noras-build; curl -fsSL "$B/usr/share/noras-build/ssn-filtro.js" -o /usr/share/noras-build/ssn-filtro.js; chmod 644 /usr/share/noras-build/ssn-filtro.js
for f in usr/share/applications/noras-fondo-animado.desktop usr/share/applications/noras-captura.desktop etc/apt/apt.conf.d/99-noras-confold etc/polkit-1/rules.d/48-noras-uso-normal.rules; do curl -fsSL "$B/$f" -o "/$f"; chmod 644 "/$f"; done
echo "3/4 Sistema..."; printf 'Defaults timestamp_timeout=30\n' > /etc/sudoers.d/10-noras-tiempo; chmod 440 /etc/sudoers.d/10-noras-tiempo
dpkg-divert --list /etc/issue | grep -q local || { cp /etc/issue /tmp/noras-issue; dpkg-divert --local --no-rename --divert /etc/issue.distrib --add /etc/issue >/dev/null; cp /tmp/noras-issue /etc/issue; }
[ -d /usr/share/gnome-shell/extensions/hanabi-extension@jeffshee.github.io ] || /usr/lib/noras-build/noras-hanabi-instalar /usr/share/gnome-shell/extensions >/dev/null || true
# Sin llavero de GNOME (pedía contraseña al abrir Brave y otras apps): se quita solo si no se lleva nada más
dpkg -s gnome-shell >/dev/null 2>&1 && apt-get install -y -qq gnome-shell-extension-desktop-icons-ng >/dev/null 2>&1 || true
apt-get -s remove gnome-keyring 2>/dev/null | grep '^Remv' | grep -vqE 'gnome-keyring|libpam-gnome-keyring' || apt-get remove -y -qq gnome-keyring >/dev/null 2>&1 || true
systemctl restart polkit 2>/dev/null || true
echo "4/4 Tu usuario..."; U=${SUDO_USER:-$(logname 2>/dev/null)}
if [ -n "$U" ] && [ "$U" != root ]; then H=$(getent passwd "$U" | cut -d: -f6); I=$(id -u "$U")
  E=$(sudo -u "$U" xdg-user-dir DESKTOP 2>/dev/null || echo "$H/Escritorio"); mkdir -p "$E"; install -o "$U" -m 755 /usr/share/applications/noras-fondo-animado.desktop "$E/"
  O=$(ls /usr/share/applications/com.obsproject.Studio.desktop /usr/share/applications/obs*.desktop 2>/dev/null | head -1); [ -n "$O" ] && install -o "$U" -m 755 "$O" "$E/"
  echo "--password-store=basic" > "$H/.config/brave-flags.conf"; chown "$U:" "$H/.config/brave-flags.conf"
  R="sudo -u $U DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$I/bus"
  for d in "$E"/noras-fondo-animado.desktop "$E"/*obs*.desktop; do [ -e "$d" ] && $R gio set "$d" metadata::trusted true 2>/dev/null; done; true
  $R gnome-extensions list --enabled 2>/dev/null | grep -q dash-to-dock || $R gnome-extensions enable ubuntu-dock@ubuntu.com 2>/dev/null || true
  $R gnome-extensions enable ding@rastersoft.com 2>/dev/null || true
  # Alt + arrastrar libre (recortar en OBS); mover ventanas con Win + arrastrar
  $R gsettings set org.gnome.desktop.wm.preferences mouse-button-modifier '<Super>' 2>/dev/null || true
  command -v xfconf-query >/dev/null && { $R xfconf-query -c xfwm4 -p /general/easy_click -n -t string -s none 2>/dev/null || true; }
  command -v kwriteconfig6 >/dev/null && { $R kwriteconfig6 --file kwinrc --group MouseBindings --key CommandAllKey Meta; $R qdbus6 org.kde.KWin /KWin reconfigure 2>/dev/null || $R dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true; }
  $R gsettings set org.gnome.settings-daemon.plugins.media-keys custom-keybindings "$($R gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings)" 2>/dev/null || true
fi
echo "Para que NUNCA pida contraseña: abre la app «Contraseña» y elige «No pedir»."
echo "Alt + arrastrar ya queda libre para OBS (mover ventanas: Win + arrastrar)."
echo "LISTO. Abre «Fondo animado» desde el menú o el escritorio. Si da lag: Win+Shift+P lo pausa. Si algo se pega: Win+Shift+F lo quita."
