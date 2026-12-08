#!/usr/bin/env bash
# Baja shim (firmado por Microsoft) y MokManager desde los paquetes oficiales de Fedora.
# Deja shimx64.efi y mmx64.efi en el directorio $1.
set -euo pipefail
dest="$1"; mkdir -p "$dest"
base=https://dl.fedoraproject.org/pub/fedora/linux
url=""
for v in $(curl -fsSL "$base/releases/" | grep -oE 'href="[0-9]+/"' | grep -oE '[0-9]+' | sort -rn); do
  for d in "$base/updates/$v/Everything/x86_64/Packages/s/" "$base/releases/$v/Everything/x86_64/os/Packages/s/"; do
    f=$(curl -fsSL "$d" 2>/dev/null | grep -oE 'shim-x64-[0-9][^"]*\.x86_64\.rpm' | sort -V | tail -1 || true)
    if [[ -n "$f" ]]; then url="$d$f"; break 2; fi
  done
done
[[ -n "$url" ]] || { echo "No se encontró shim-x64 en Fedora"; exit 1; }
echo "shim: $url"
tmp=$(mktemp -d)
curl -fsSL "$url" -o "$tmp/shim.rpm"
bsdtar -xf "$tmp/shim.rpm" -C "$tmp"
install -m644 "$(find "$tmp" -name shimx64.efi | head -1)" "$dest/shimx64.efi"
install -m644 "$(find "$tmp" -name mmx64.efi | head -1)" "$dest/mmx64.efi"
sbverify --list "$dest/shimx64.efi" | grep -i "subject\|issuer" || true
