#!/bin/bash
# Prueba del arreglo de Fondo animado dentro de la live (usuario nora). Uso: bash probar-vm.sh SHA
S=$1; for i in $(seq 60); do pgrep -x xfce4-panel >/dev/null && break; sleep 5; done; sleep 20; export DISPLAY=:0 XAUTHORITY=$HOME/.Xauthority
echo "== ARREGLO"; curl -fsSL "https://raw.githubusercontent.com/Nora90w/linux-propio/$S/arreglos/actualizar.sh" | sudo bash; echo "ARREGLO-RC=$?"
B=1; for f in noras-benchmark noras-optimizar; do curl -fsSL "https://raw.githubusercontent.com/Nora90w/linux-propio/$S/ubuntu/sistema/usr/bin/$f" | cmp - /usr/bin/$f || B=0; done; [ $B = 1 ] && echo BENCH-NUEVO-OK
timeout 120 noras-benchmark --solo-medir 20 >/tmp/bench.log 2>&1; tail -3 /tmp/bench.log; cat ~/.config/noras-build/benchmark.txt; grep -q '^CPU_TEMP_OK=' ~/.config/noras-build/benchmark.txt && echo BENCH-MIDE-OK
G=/usr/lib/x86_64-linux-gnu/gstreamer-1.0; ls $G | grep -E "libav|vaapi|ugly|gtk4" | tr "\n" " "; echo; [ -e $G/libgstlibav.so ] && [ -e $G/libgstgtk4.so ] && echo CODEC-OK
[ -f /usr/share/applications/noras-fondo-animado.desktop ] && echo MENU-OK; ls ~/Escritorio ~/Desktop 2>/dev/null | grep -q noras-fondo-animado && echo ESCRITORIO-OK
sudo -n true 2>&1 | grep -qi timestamp || echo SUDO-OK
sudo ls /etc/polkit-1/rules.d/ | grep noras; systemctl is-active polkit; sudo test -s /etc/polkit-1/rules.d/48-noras-uso-normal.rules && systemctl is-active -q polkit && echo POLKIT-OK; sudo journalctl -u polkit -b --no-pager | tail -4
dpkg -l gnome-keyring 2>/dev/null | grep -q ^ii || echo LLAVERO-FUERA
sudo PKEXEC_UID=$(id -u) /usr/bin/noras-contrasena poner no; cat /etc/lightdm/lightdm.conf.d/60-noras-autologin.conf; ls -la /etc/polkit-1/rules.d/ /etc/sudoers.d/; sudo visudo -c; echo VC=$?; grep -q "autologin-user=$USER" /etc/lightdm/lightdm.conf.d/60-noras-autologin.conf && sudo visudo -c >/dev/null && sudo test -f /etc/polkit-1/rules.d/49-noras-sin-clave.rules && echo NOPEDIR-OK
sudo /usr/bin/noras-contrasena poner si; [ ! -e /etc/lightdm/lightdm.conf.d/60-noras-autologin.conf ] && [ ! -e /etc/sudoers.d/90-noras-sin-clave ] && echo PEDIR-OK
dpkg -l obs-studio | tail -1; command -v obs >/dev/null && ls /usr/lib/x86_64-linux-gnu/obs-plugins/obs-browser.so /usr/lib/x86_64-linux-gnu/obs-modules/*/obs-browser.so 2>/dev/null | grep -q . && ls /usr/share/applications | grep -qi obs && echo OBS-OK
P=$(ls /usr/lib/x86_64-linux-gnu/obs-plugins/*pipewire*audio*.so 2>/dev/null | head -1); echo "PLUGIN $P"; [ -n "$P" ] && ! ldd "$P" | grep -q "not found" && echo OBS-AUDIO-APP-OK
echo "== CONVERTIR"; ffmpeg -v error -f lavfi -i testsrc=size=3840x2160:rate=60 -t 3 -pix_fmt yuv420p /tmp/4k.mp4
o=$(noras-fondo-animado convertir /tmp/4k.mp4); r=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height,avg_frame_rate -of csv=p=0 "$o"); echo "SALIDA $o $r"; [ "$r" = "1920,1080,30/1" ] && echo CONV-OK
V=/usr/share/noras-build/fondos-animados/tux.mp4
echo "== XFCE"; ( noras-fondo-animado probar $V >/dev/null 2>&1 & ); sleep 12
DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus xfconf-query -c xfwm4 -p /general/easy_click | grep -q none && echo XFCE-ALT-OK; pgrep -f "mpv --title=noras-fondo" >/dev/null && echo XFCE-VIDEO-OK; pgrep -f "yad.*hacer clic" >/dev/null && echo XFCE-PREGUNTA-OK
xdotool mousemove 400 400 click 3; sleep 2; xdotool search --class xfdesktop >/dev/null && echo XFCE-CLIC-PASA; xdotool key Escape
sleep 32; pgrep -f "mpv --title=noras-fondo" >/dev/null || echo XFCE-REVIERTE-OK
noras-fondo-animado aplicar $V; sleep 10; noras-fondo-animado quitar; sleep 3; pgrep -f "mpv --title=noras-fondo" >/dev/null || echo XFCE-QUITAR-OK
echo "== GNOME"; printf "[Seat:*]\nautologin-user=$USER\nautologin-session=ubuntu\n" | sudo tee /etc/lightdm/lightdm.conf.d/99-prueba.conf >/dev/null; sudo systemctl restart lightdm
for i in $(seq 60); do pgrep -x gnome-shell >/dev/null && break; sleep 5; done; sleep 60; P=$(pgrep -x gnome-shell | head -1)
eval "$(tr "\0" "\n" < /proc/$P/environ | grep -E "^(WAYLAND_DISPLAY|DISPLAY|XDG_RUNTIME_DIR|DBUS_SESSION_BUS_ADDRESS|XDG_SESSION_TYPE|XDG_CURRENT_DESKTOP)=" | sed "s/^/export /")"
H=hanabi-extension@jeffshee.github.io; on(){ gnome-extensions info $H | grep -qiE "state: *(ENABLED|ACTIVE)"; }
gnome-extensions list --enabled | grep -q ubuntu-dock && echo GNOME-DOCK-OK
( noras-fondo-animado probar $V >/dev/null 2>&1 & ); sleep 15; on && echo GNOME-VIDEO-OK; pgrep -f 'hanabi.*renderer' >/dev/null && echo GNOME-RENDERER-OK; pgrep -f "yad.*hacer clic" >/dev/null && echo GNOME-PREGUNTA-OK
sleep 32; on || echo GNOME-REVIERTE-OK; sleep 3; pgrep -f 'hanabi.*renderer' >/dev/null || echo GNOME-RENDERER-CERRADO
noras-fondo-animado aplicar $V; sleep 12; on && noras-fondo-animado quitar; sleep 4; on || echo GNOME-QUITAR-OK
gsettings get org.gnome.settings-daemon.plugins.media-keys custom-keybindings | grep -q noras-fondo && echo GNOME-ATAJO-OK; gsettings get org.gnome.desktop.wm.preferences mouse-button-modifier | grep -q Super && echo GNOME-ALT-OK; gnome-extensions list --enabled | grep -q ding && echo GNOME-ICONOS-OK
( noras-ssn >/dev/null 2>&1 & ); for i in $(seq 80); do [ -x ~/.local/share/noras-build/ssn/SocialStreamNinja.AppImage ] && break; sleep 5; done; ls -la ~/.local/share/noras-build/ssn/; sleep 3; pkill -f "yad.*applications-multimedia"; sleep 5; pkill -f "bin/noras-ssn"; export WAYLAND_DISPLAY=${WAYLAND_DISPLAY:-wayland-0} DISPLAY=:0 XAUTHORITY=$(ls /run/user/$(id -u)/.mutter-Xwaylandauth.* 2>/dev/null | head -1); ls -la /tmp/.X11-unix/; echo "WD=$WAYLAND_DISPLAY D=$DISPLAY"; ( noras-ssn >/tmp/ssn.log 2>&1 & ); sleep 30; tail -5 /tmp/ssn.log
pgrep -af -i socialstream | grep -q ozone-platform=x11 && echo SSN-X11-OK; DISPLAY=${DISPLAY:-:0} xdotool search --name "Social Stream" >/dev/null 2>&1 && echo SSN-VENTANA-DECORADA; pkill -f SocialStreamNinja
[ -s /usr/share/noras-build/ssn-filtro.js ] && echo SSN-FILTRO-OK
timeout 10 noras-captura; [ $? = 124 ] && echo CAPTURA-ABRE; pgrep -af SocialStreamNinja | head -2 | cut -c1-150
journalctl --user -b --no-pager 2>/dev/null | grep -iE "hanabi|gst" | tail -8
echo "== FIN"
