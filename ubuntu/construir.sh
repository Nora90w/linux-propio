#!/bin/bash
# Arma la ISO de Nora's Build sobre Ubuntu 26.04 LTS. Corre como root en un contenedor ubuntu:26.04.
#   $1 = carpeta de trabajo (mucho espacio)   $2 = carpeta con .deb de terceros (Epic, Discord...)
set -euxo pipefail
R=$(cd "$(dirname "$0")" && pwd); W=$1; DEBS=$2
CH=$W/chroot; ISO=$W/iso; FECHA=${FECHA:-$(date -u +%Y%m%d)}
export DEBIAN_FRONTEND=noninteractive
rm -rf "$CH" "$ISO"; mkdir -p "$CH" "$ISO"/{casper,.disk,boot/grub,EFI/boot}

debootstrap --variant=minbase --arch=amd64 --components=main,restricted,universe,multiverse resolute "$CH" http://archive.ubuntu.com/ubuntu
for d in proc sys dev dev/pts run; do mount --bind /$d "$CH/$d"; done
trap 'for d in run dev/pts dev sys proc; do umount -lf "$CH/$d" 2>/dev/null || true; done' EXIT
en() { chroot "$CH" env DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 "$@"; }

# Ajustes antes de instalar: sin docs/idiomas extra, sin recomendados, sin arrancar servicios
cp "$R"/sistema/etc/dpkg/dpkg.cfg.d/* "$CH/etc/dpkg/dpkg.cfg.d/"
cp "$R"/sistema/etc/apt/apt.conf.d/* "$CH/etc/apt/apt.conf.d/"
printf '#!/bin/sh\nexit 101\n' > "$CH/usr/sbin/policy-rc.d"; chmod +x "$CH/usr/sbin/policy-rc.d"
cat > "$CH/etc/apt/sources.list.d/ubuntu.sources" <<F
Types: deb
URIs: http://archive.ubuntu.com/ubuntu
Suites: resolute resolute-updates resolute-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
F
rm -f "$CH/etc/apt/sources.list"
en dpkg --add-architecture i386
# Mientras se instala no se arman initramfs (fallarían por el kernel del anfitrión); se hace al final
en dpkg-divert --local --rename --add /usr/sbin/update-initramfs
printf '#!/bin/sh\nexit 0\n' > "$CH/usr/sbin/update-initramfs"; chmod +x "$CH/usr/sbin/update-initramfs"
en apt-get update
echo "steam steam/question select I AGREE" | en debconf-set-selections
echo "steam steam/license note ''" | en debconf-set-selections
lista() { grep -hv '^#' "$@" | xargs; }
en apt-get install -y $(lista "$R"/paquetes/base.txt "$R"/paquetes/xfce.txt "$R"/paquetes/plasma.txt "$R"/paquetes/gnome.txt)
# Privacidad: nada de telemetría ni reportes (si algún paquete lo arrastró, fuera)
en apt-get purge -y whoopsie apport apport-gtk ubuntu-report ubuntu-insights popularity-contest 2>/dev/null || true
# Mezclador de audio: copia de los perfiles ACP con el "Mic Boost" en cero (la voz por jack no satura)
en bash -c 'A=/usr/share/noras-build/acp-paths; mkdir -p $A && cp -a /usr/share/alsa-card-profile/mixer/paths/. $A/ && for f in $A/analog-input*.conf; do awk "/^\[Element /{b=(\$0 ~ /Boost/)} b && /^volume *=/{\$0=\"volume = zero\"} {print}" "$f" > "$f.t" && mv "$f.t" "$f"; done; grep -l "volume = zero" $A/analog-input*.conf | wc -l'
rm -f "$CH/etc/resolv.conf"; cp /etc/resolv.conf "$CH/etc/resolv.conf"   # DNS para seguir armando

if [[ -z "${SALTAR_TERCEROS:-}" ]]; then
  # Spotify: .deb (liviano). Solo si su repositorio no se pudo verificar, va por Flatpak (~0,55 GB más)
  [[ -s "$DEBS/spotify.gpg" ]] || { { command -v flatpak >/dev/null || apt-get install -y -qq flatpak >/dev/null; } && export FLATPAK_SYSTEM_DIR="$CH/var/lib/flatpak" && \
    flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo && \
    flatpak install --system -y --noninteractive flathub com.spotify.Client; unset FLATPAK_SYSTEM_DIR; }
# Apps de terceros: Brave y Spotify con su repositorio (se actualizan solas); Epic y Discord .deb
install -d "$CH/etc/apt/keyrings"
cp "$DEBS"/brave.gpg "$CH/usr/share/keyrings/brave-browser-archive-keyring.gpg"
echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg] https://brave-browser-apt-release.s3.brave.com/ stable main" > "$CH/etc/apt/sources.list.d/brave-browser-release.list"
SP=""; if [[ -s "$DEBS/spotify.gpg" ]]; then
  cp "$DEBS"/spotify.gpg "$CH/etc/apt/keyrings/spotify.gpg"; SP=spotify-client
  echo "deb [signed-by=/etc/apt/keyrings/spotify.gpg] https://repository.spotify.com stable non-free" > "$CH/etc/apt/sources.list.d/spotify.list"
fi
mkdir -p "$CH/tmp/debs"; cp "$DEBS"/*.deb "$CH/tmp/debs/"
en apt-get update
en bash -c "apt-get install -y brave-browser $SP /tmp/debs/*.deb"
rm -rf "$CH/tmp/debs"
# EA app: solo umu-launcher (zipapp oficial, pocos MB); Proton y la EA app se descargan al primer uso (ISO ~2 GB)
mkdir -p "$CH/usr/lib/noras-build/umu"; command -v curl >/dev/null || apt-get install -y -qq curl ca-certificates >/dev/null
U=$(curl -fsSL https://api.github.com/repos/Open-Wine-Components/umu-launcher/releases/latest | grep -oE 'https://[^"]*zipapp\.tar' | head -1)
[[ -n $U ]] && curl -fsSL "$U" | tar -x -C "$CH/usr/lib/noras-build/umu" --strip-components=1 || echo "AVISO: umu-launcher no se descargó"
[[ -n $U ]] && basename "$(dirname "$U")" > "$CH/usr/lib/noras-build/umu/VERSION"
ls -la "$CH/usr/lib/noras-build/umu" || true

fi

# Drivers NVIDIA cerrados (GTX 900/10) guardados para el instalador, sin internet
KV=$(ls "$CH"/boot/vmlinuz-* | sed "s|.*/vmlinuz-||" | sort -V | tail -1)
mkdir -p "$CH/usr/share/noras-build/nvidia-cerrado"
en bash -c "cd /usr/share/noras-build/nvidia-cerrado && apt-get download linux-modules-nvidia-580-generic linux-modules-nvidia-580-$KV linux-objects-nvidia-580-$KV"

# OBS 33 oficial (PPA obsproject): los plugins Aitum (Vertical, Multistream) y Composite Blur piden libobs 32.2+ (Ubuntu trae 32.1)
command -v gpg >/dev/null && command -v curl >/dev/null || apt-get install -y -qq gpg curl ca-certificates >/dev/null
install -d "$CH/etc/apt/keyrings"; curl -fsSL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0xBC7345F522079769F5BBE987EFC71127F425E228" | gpg --dearmor --yes -o "$CH/etc/apt/keyrings/obs-ppa.gpg"
printf 'Types: deb\nURIs: https://ppa.launchpadcontent.net/obsproject/obs-studio/ubuntu\nSuites: resolute\nComponents: main\nSigned-By: /etc/apt/keyrings/obs-ppa.gpg\n' > "$CH/etc/apt/sources.list.d/obs-ppa.sources"
en apt-get update -qq && en bash -c "DEBIAN_FRONTEND=noninteractive apt-get install -y obs-studio" || echo "AVISO: OBS del PPA no se instaló (queda el de Ubuntu)"
en obs --version || true
# Plugins Aitum + Composite Blur, para todos los usuarios (se extraen: sus .deb piden nombres Qt viejos que 26.04 no tiene)
gh_deb(){ curl -fsSL "https://api.github.com/repos/$1/releases/latest" | grep -oE "https://[^\"]+$2" | head -1; }
for x in "Aitum/obs-vertical-canvas|ubuntu-26\.04\.deb|linux-gnu\.deb" "Aitum/obs-aitum-multistream|linux-gnu\.deb|x" "FiniteSingularity/obs-composite-blur|x86_64-linux-gnu\.deb|x"; do
  IFS='|' read -r r a b <<< "$x"; u=$(gh_deb "$r" "$a"); [[ -n $u ]] || u=$(gh_deb "$r" "$b")
  [[ -n $u ]] && curl -fsSL "$u" -o /tmp/pl.deb && dpkg-deb -x /tmp/pl.deb "$CH" && echo "Plugin OBS: $r" || echo "AVISO: plugin $r no se instaló"; done
ls "$CH/usr/lib/x86_64-linux-gnu/obs-plugins/" | grep -iE "vertical|aitum|blur" || true

# OBS + NVIDIA: captura NvFBC (plugin obs-nvfbc + parche keylase que se aplica al instalar si hay NVIDIA).
# No toca el juego (no se inyecta como obs-vkcapture): el anticheat no lo ve.
if en bash -c 'set -e; apt-get install -y libobs-dev >/dev/null 2>&1 || true; apt-get install -y cmake gcc make libc6-dev libvulkan-dev libxcb-randr0-dev libegl-dev git >/dev/null
  cd /tmp && rm -rf obs-nvfbc && git clone -q --depth 1 https://github.com/PancakeTAS/obs-nvfbc-v30 obs-nvfbc && cd obs-nvfbc
  L=$(ls /usr/lib/x86_64-linux-gnu/libnvidia-fbc.so.1 | head -1); ln -sf "$L" /usr/lib/x86_64-linux-gnu/libnvidia-fbc.so
  cmake -B build -DCMAKE_BUILD_TYPE=Release >/dev/null && make -C build >/dev/null
  install -Dm644 build/libobs-nvfbc.so /usr/lib/x86_64-linux-gnu/obs-plugins/obs-nvfbc.so
  install -Dm644 build/libobs-nvfbc-pre.so /usr/lib/noras-build/libobs-nvfbc-pre.so
  curl -fsSL https://raw.githubusercontent.com/keylase/nvidia-patch/master/patch-fbc.sh -o /usr/lib/noras-build/patch-fbc.sh; chmod 755 /usr/lib/noras-build/patch-fbc.sh
  rm -rf /tmp/obs-nvfbc /usr/lib/x86_64-linux-gnu/libnvidia-fbc.so'; then echo "NvFBC: listo"; else echo "AVISO: NvFBC no se pudo armar, se sigue sin él"; fi
en apt-get purge -y cmake gcc make libc6-dev libobs-dev libvulkan-dev libxcb-randr0-dev libegl-dev git >/dev/null 2>&1 || true
en apt-get autoremove -y --purge >/dev/null 2>&1 || true

# Archivos de Nora's Build
cp -a "$R"/sistema/. "$CH/"; chmod 600 "$CH"/etc/netplan/*.yaml
# Atajos como en Windows (XFCE): Win=menú, Win+E explorador, Win+D escritorio, Win+L bloquear, Win+Shift+S recorte,
# Ctrl+Shift+Esc administrador de tareas, Win+Tab/Alt+Tab ventanas, Win+flechas acomodar, Win+I configuración
K="$CH/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml"
if [[ -f $K ]]; then en python3 - /etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml <<'PY'
import sys,re
k=sys.argv[1]; s=open(k).read()
C={"Super_L":"xfce4-popup-whiskermenu","&lt;Super&gt;e":"thunar","&lt;Super&gt;l":"xflock4","&lt;Super&gt;&lt;Shift&gt;s":"xfce4-screenshooter -r -c",
   "Print":"xfce4-screenshooter -f","&lt;Primary&gt;&lt;Shift&gt;Escape":"resources","&lt;Super&gt;i":"xfce4-settings-manager"}
W={"&lt;Super&gt;Tab":"cycle_windows_key","&lt;Super&gt;d":"show_desktop_key","&lt;Super&gt;Up":"maximize_window_key","&lt;Super&gt;Down":"hide_window_key",
   "&lt;Super&gt;Left":"tile_left_key","&lt;Super&gt;Right":"tile_right_key","&lt;Alt&gt;F4":"close_window_key"}
for n in list(C)+list(W): s=re.sub(r'\n\s*<property name="%s" type="string" value="[^"]*"(/>|>.*?</property>)'%re.escape(n),'',s,flags=re.S)
def add(sec,d):
    global s
    m=re.search(r'(<property name="%s" type="empty">.*?<property name="default" type="empty">)'%sec,s,re.S)
    s=s[:m.end()]+''.join('\n      <property name="%s" type="string" value="%s"/>'%(a,b) for a,b in d.items())+s[m.end():]
add("commands",C); add("xfwm4",W); open(k,'w').write(s)
PY
fi
cp "$R"/paquetes/xfce.txt "$R"/paquetes/plasma.txt "$R"/paquetes/gnome.txt "$CH/usr/share/noras-build/"
mkdir -p "$CH/usr/share/backgrounds/noras-build" "$CH/etc/calamares/modules" "$CH/usr/share/calamares/branding"
cp "$R"/marca/fondo-*.png "$CH/usr/share/backgrounds/noras-build/"
cp "$R"/calamares/settings.conf "$CH/etc/calamares/"; cp "$R"/calamares/modules/*.conf "$CH/etc/calamares/modules/"
cp -r "$R"/calamares/branding/norasbuild "$CH/usr/share/calamares/branding/"
cp -r "$R"/../files/system/usr/share/icons "$CH/usr/share/"
en dpkg-divert --local --rename --add /usr/share/plymouth/themes/spinner/watermark.png
cp "$R"/../files/system/usr/share/plymouth/themes/spinner/watermark.png "$CH/usr/share/plymouth/themes/spinner/watermark.png"
en gtk-update-icon-cache -f /usr/share/icons/hicolor || true

# GNOME: fondo animado (extensión Hanabi, se pausa sola al jugar con noras-juego-gnome). Si no hay versión para este GNOME, se sigue sin ella.
GV=$(en gnome-shell --version | grep -oE '[0-9]+' | head -1); HU=hanabi-extension@jeffshee.github.io; H=$CH/usr/share/gnome-shell/extensions/$HU
if curl -fsSL https://codeload.github.com/jeffshee/gnome-ext-hanabi/tar.gz/refs/heads/master -o /tmp/hanabi.tgz && rm -rf /tmp/hanabi && mkdir /tmp/hanabi && tar -xzf /tmp/hanabi.tgz -C /tmp/hanabi --strip-components=1; then
  ls /tmp/hanabi /tmp/hanabi/src | tr '\n' ' ' || true; M=$(ls /tmp/hanabi/src/metadata.json* 2>/dev/null | head -1)
  if [[ -n $M ]] && grep -q "\"$GV\"" "$M"; then rm -rf "$H"; cp -r /tmp/hanabi/src "$H"; [[ -f $H/metadata.json ]] || mv "$H/${M##*/}" "$H/metadata.json"
    sed -i "s|@[A-Za-z_]*VERSION@|1|g; s|@uuid@|$HU|g; s|@[a-z_]*@||g" "$H/metadata.json"; rm -f "$H"/meson.build
    [[ -d $H/schemas ]] && { cp "$H"/schemas/*.gschema.xml "$CH/usr/share/glib-2.0/schemas/"; en glib-compile-schemas "/usr/share/gnome-shell/extensions/$HU/schemas"; }
    en python3 -c "import json,sys;json.load(open(sys.argv[1]))" "/usr/share/gnome-shell/extensions/$HU/metadata.json" && echo "Hanabi: listo (GNOME $GV)" || { rm -rf "$H"; echo "AVISO: Hanabi metadata inválido"; }
  else echo "AVISO: Hanabi no soporta GNOME $GV todavía; en GNOME el fondo animado queda desactivado"; fi
else echo "AVISO: Hanabi no se descargó"; fi
rm -rf /tmp/hanabi /tmp/hanabi.tgz
en glib-compile-schemas /usr/share/glib-2.0/schemas

# Marca: Nora's Build por fuera; ID=ubuntu por dentro (anticheat, drivers y actualizaciones)
cp "$CH/usr/lib/os-release" "$CH/usr/lib/os-release.distrib"; en dpkg-divert --local --no-rename --divert /usr/lib/os-release.distrib --add /usr/lib/os-release
sed -e 's/^NAME=.*/NAME="Nora'"'"'s Build"/' -e 's/^PRETTY_NAME=.*/PRETTY_NAME="Nora'"'"'s Build 26.04 LTS"/' \
    "$CH/usr/lib/os-release.distrib" > "$CH/usr/lib/os-release"
echo "Nora's Build 26.04 LTS \\n \\l" > "$CH/etc/issue"

# Escritorio moderno de fábrica en XFCE: Orchis oscuro (si el paquete trae otro nombre, queda Greybird-dark)
for t in Orchis-Dark-Compact Orchis-Dark; do [[ -d $CH/usr/share/themes/$t ]] && { sed -i "s|\"ThemeName\" type=\"string\" value=\"[^\"]*\"|\"ThemeName\" type=\"string\" value=\"$t\"|" "$CH/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml"; echo "Tema XFCE: $t"; break; }; done
ls "$CH/usr/share/themes" | tr '\n' ' '; echo
# Contraseña como Windows: sudo la recuerda 30 min en todas las terminales (la opción "no pedir" se activa en la app Contraseña)
printf 'Defaults timestamp_type=global,timestamp_timeout=30\n' > "$CH/etc/sudoers.d/10-noras-tiempo"; chmod 440 "$CH/etc/sudoers.d/10-noras-tiempo"
# Terminal moderna: prompt simple con color (usuario · carpeta ❯)
printf '%s\n' "PS1='\\[\\e[38;5;111m\\]\\u\\[\\e[0m\\] \\[\\e[38;5;250m\\]\\w\\[\\e[0m\\] \\[\\e[38;5;141m\\]❯\\[\\e[0m\\] '" >> "$CH/etc/skel/.bashrc"
# Idioma y teclado por defecto: español latinoamericano (el instalador deja elegir)
printf 'es_CL.UTF-8 UTF-8\nes_ES.UTF-8 UTF-8\nen_US.UTF-8 UTF-8\nen_GB.UTF-8 UTF-8\n' > "$CH/etc/locale.gen"
en locale-gen; echo 'LANG=es_CL.UTF-8' > "$CH/etc/default/locale"
printf 'XKBMODEL="pc105"\nXKBLAYOUT="latam"\nXKBVARIANT=""\nXKBOPTIONS=""\n' > "$CH/etc/default/keyboard"
ln -sf /usr/share/zoneinfo/America/Santiago "$CH/etc/localtime"

# Servicios: modos de energía y GPU dedicada; fuera lo que gasta RAM/CPU sin aportar
en systemctl enable noras-modo.service noras-energia-hw.service noras-red-cable.service noras-ventiladores.service noras-control.service noras-gpu-dedicada.service noras-apt-listas.service
en systemctl disable apt-daily.timer apt-daily-upgrade.timer man-db.timer e2scrub_all.timer motd-news.timer 2>/dev/null || true
en update-alternatives --set x-terminal-emulator /usr/bin/xfce4-terminal.wrapper 2>/dev/null || true


# Limpieza y kernel del USB
rm -f "$CH/usr/sbin/policy-rc.d"
ln -sf ../run/systemd/resolve/stub-resolv.conf "$CH/etc/resolv.conf"   # DNS del sistema (systemd-resolved)
en apt-get clean; rm -rf "$CH"/var/lib/apt/lists/* "$CH"/var/cache/apt/*.bin "$CH"/var/log/*.log "$CH"/tmp/*
rm -f "$CH/usr/sbin/update-initramfs"; en dpkg-divert --local --rename --remove /usr/sbin/update-initramfs
en update-initramfs -c -k "$KV"
cp "$CH/boot/vmlinuz-$KV" "$ISO/casper/vmlinuz"; cp "$CH/boot/initrd.img-$KV" "$ISO/casper/initrd"
en dpkg-query -W --showformat='${Package} ${Version}\n' > "$ISO/casper/filesystem.manifest"
for d in run dev/pts dev sys proc; do umount -lf "$CH/$d"; done; trap - EXIT
rm -f "$CH"/etc/machine-id; touch "$CH/etc/machine-id"
# Privacidad: la ISO no lleva datos de nadie (cada PC genera los suyos)
rm -rf "$CH"/root/.bash_history "$CH"/root/.cache "$CH"/home/* "$CH"/etc/NetworkManager/system-connections/* "$CH"/etc/ssh/ssh_host_* "$CH"/var/lib/dbus/machine-id "$CH"/var/log/*.log "$CH"/tmp/* 2>/dev/null; true
mksquashfs "$CH" "$ISO/casper/filesystem.squashfs" -noappend -comp xz -b 1M -Xbcj x86 -Xdict-size 100% -e boot/efi
du -sx --block-size=1 "$CH" | cut -f1 > "$ISO/casper/filesystem.size"

# Arranque del USB: shim (Microsoft) -> GRUB -> kernel firmados por Canonical (Secure Boot sin tocar llaves)
echo "Nora's Build 26.04 LTS \"$FECHA\" - amd64 ($FECHA)" > "$ISO/.disk/info"
cat > "$ISO/boot/grub/grub.cfg" <<F
set timeout=5
set default=0
loadfont unicode
set menu_color_normal=white/black
set menu_color_highlight=black/light-gray
menuentry "Probar o instalar Nora's Build" {
  linux /casper/vmlinuz boot=casper noprompt quiet splash loglevel=3 rd.udev.log_level=3 systemd.show_status=auto rd.systemd.show_status=auto vt.global_cursor_default=0 plymouth.ignore-serial-consoles console=ttyS0,115200 console=tty0 ---
  initrd /casper/initrd
}
menuentry "Nora's Build (modo seguro de video)" {
  linux /casper/vmlinuz boot=casper noprompt nomodeset quiet splash loglevel=3 rd.udev.log_level=3 systemd.show_status=auto rd.systemd.show_status=auto vt.global_cursor_default=0 ---
  initrd /casper/initrd
}
F
cp /usr/lib/shim/shimx64.efi.dualsigned "$ISO/EFI/boot/bootx64.efi" 2>/dev/null || cp /usr/lib/shim/shimx64.efi.signed.latest "$ISO/EFI/boot/bootx64.efi"
cp /usr/lib/shim/mmx64.efi "$ISO/EFI/boot/mmx64.efi"
cp /usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed "$ISO/EFI/boot/grubx64.efi"
cp "$ISO/boot/grub/grub.cfg" "$ISO/EFI/boot/grub.cfg"
EFIIMG=$W/efi.img; rm -f "$EFIIMG"; mkfs.msdos -C "$EFIIMG" 10240 >/dev/null
mmd -i "$EFIIMG" ::/EFI ::/EFI/boot; mcopy -i "$EFIIMG" "$ISO"/EFI/boot/* ::/EFI/boot/
cp "$EFIIMG" "$ISO/boot/grub/efi.img"
# BIOS antiguo (sin Fortnite, pero el sistema funciona)
printf 'search --file --set=root /.disk/info\nset prefix=($root)/boot/grub\nconfigfile /boot/grub/grub.cfg\n' > "$W/bios.cfg"
grub-mkstandalone -O i386-pc --output="$W/core.img" --install-modules="linux normal iso9660 biosdisk search search_fs_file configfile echo all_video font gfxterm" \
  --modules="linux normal iso9660 biosdisk search" --locales="" --fonts="" "boot/grub/grub.cfg=$W/bios.cfg"
cat /usr/lib/grub/i386-pc/cdboot.img "$W/core.img" > "$ISO/boot/grub/bios.img"

OUT=$W/noras-build-ubuntu-$FECHA.iso
xorriso -as mkisofs -r -V "NORAS_BUILD" -J -joliet-long -l -iso-level 3 \
  -partition_offset 16 --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img \
  --mbr-force-bootable -append_partition 2 0xEF "$EFIIMG" -appended_part_as_gpt \
  -c boot.catalog -b boot/grub/bios.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
  -eltorito-alt-boot -e '--interval:appended_partition_2:all::' -no-emul-boot \
  -o "$OUT" "$ISO"
ls -la "$OUT"; echo "$OUT" > "$W/iso-salida"
