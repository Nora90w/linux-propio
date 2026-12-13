#!/bin/bash
# Nora's Build: instala Aitum Vertical, Aitum Multistream y Composite Blur en OBS (.deb).
# Uso: curl -fsSL <url>/instalar-aitum.sh | sudo bash
set -e
export DEBIAN_FRONTEND=noninteractive
U=${SUDO_USER:-$USER}; H=$(getent passwd "$U" | cut -d: -f6)
ver() { obs --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | head -1; }
need=1; v=$(ver); [ -n "$v" ] && [ "$(printf '%s\n32.2\n' "$v" | sort -V | head -1)" = "32.2" ] && need=0
if [ $need = 1 ]; then
  echo "OBS ${v:-no instalado} -> instalando OBS oficial (PPA obsproject)..."
  . /etc/os-release
  install -d /etc/apt/keyrings
  curl -fsSL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0xBC7345F522079769F5BBE987EFC71127F425E228" | gpg --dearmor --yes -o /etc/apt/keyrings/obs-ppa.gpg
  printf 'Types: deb\nURIs: https://ppa.launchpadcontent.net/obsproject/obs-studio/ubuntu\nSuites: %s\nComponents: main\nSigned-By: /etc/apt/keyrings/obs-ppa.gpg\n' "$VERSION_CODENAME" > /etc/apt/sources.list.d/obs-ppa.sources
  apt-get update -qq && apt-get install -y obs-studio >/dev/null
fi
. /etc/os-release
T=$(mktemp -d); cd "$T"
get() { curl -fsSL "https://api.github.com/repos/$1/releases/latest" | grep -oE "https://[^\"]+$2" | head -1; }
P="$H/.config/obs-studio/plugins"
pon() { # $1 nombre, $2 url .deb
  rm -rf x; mkdir x; curl -fsSL "$2" -o p.deb; dpkg-deb -x p.deb x
  mkdir -p "$P/$1/bin/64bit" "$P/$1/data"
  cp -f "$(find x -name '*.so' | sort | head -1)" "$P/$1/bin/64bit/"
  d=$(find x/usr/share/obs -mindepth 2 -maxdepth 3 -type d -path "*plugins/*" | head -1)
  [ -n "$d" ] && cp -r "$d/." "$P/$1/data/"
  echo "OK $1"
}
VC=$(get Aitum/obs-vertical-canvas "ubuntu-${VERSION_ID:-x}\\.deb"); [ -n "$VC" ] || VC=$(get Aitum/obs-vertical-canvas 'linux-gnu\.deb')
pon vertical-canvas "$VC"
pon aitum-multistream "$(get Aitum/obs-aitum-multistream 'linux-gnu\.deb')"
pon obs-composite-blur "$(get FiniteSingularity/obs-composite-blur 'x86_64-linux-gnu\.deb')"
chown -R "$U:" "$H/.config/obs-studio"
rm -rf "$T"
echo "LISTO: abre OBS (si estaba abierto, cierralo y abrelo de nuevo). OBS $(ver)"
