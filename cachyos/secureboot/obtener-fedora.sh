#!/usr/bin/env bash
# Baja de los paquetes oficiales de Fedora lo que necesita el USB para arrancar con Secure Boot
# en CUALQUIER PC sin registrar llaves (como Fedora/Bazzite):
#   shim (firmado por Microsoft) -> GRUB firmado por Fedora -> kernel firmado por Fedora.
# Ese kernel solo se usa en el USB en vivo; el sistema instalado usa los kernels de CachyOS.
#   $1 = carpeta para shimx64.efi, mmx64.efi y grubx64.efi
#   $2 = airootfs del perfil (ahí van boot/vmlinuz-fedora y usr/lib/modules/<versión>)
set -euo pipefail
dest="$1"; root="$2"; mkdir -p "$dest"
base=https://dl.fedoraproject.org/pub/fedora/linux
tmp=$(mktemp -d)
lista() { curl -fsSL --retry 3 "$1" 2>/dev/null | grep -oE "href=\"$2[^\"]*\.x86_64\.rpm\"" | sed 's/^href="//;s/"$//' | sort -uV || true; }
bajar() { echo "  $1"; curl -fsSL --retry 3 "$1" -o "$tmp/p.rpm"; bsdtar -xf "$tmp/p.rpm" -C "$tmp/x"; }
mkdir -p "$tmp/x"
for v in $(curl -fsSL "$base/releases/" | grep -oE 'href="[0-9]+/"' | grep -oE '[0-9]+' | sort -rn); do
  for r in "$base/updates/$v/Everything/x86_64/Packages" "$base/releases/$v/Everything/x86_64/os/Packages"; do
    shim=$(lista "$r/s/" 'shim-x64-[0-9]' | tail -1)
    grub=$(lista "$r/g/" 'grub2-efi-x64-[0-9]' | tail -1)
    core=$(lista "$r/k/" 'kernel-core-[0-9]' | tail -1)
    [[ -n "$shim" && -n "$grub" && -n "$core" ]] || continue
    kv=${core#kernel-core-}; kv=${kv%.rpm}
    for p in kernel-modules-core kernel-modules kernel-modules-extra; do
      curl -fsI "$r/k/$p-$kv.rpm" >/dev/null 2>&1 || { [[ $p == kernel-modules-extra ]] && continue; core=""; break; }
    done
    [[ -n "$core" ]] || continue
    echo "Fedora $v ($r)"
    bajar "$r/s/$shim"; bajar "$r/g/$grub"; bajar "$r/k/$core"
    for p in kernel-modules-core kernel-modules kernel-modules-extra; do
      curl -fsI "$r/k/$p-$kv.rpm" >/dev/null 2>&1 && bajar "$r/k/$p-$kv.rpm"
    done
    break 2
  done
done
[[ -n "${kv:-}" ]] || { echo "No se encontraron shim/grub/kernel de Fedora"; exit 1; }
install -m644 "$(find "$tmp/x" -name shimx64.efi | head -1)" "$dest/shimx64.efi"
install -m644 "$(find "$tmp/x" -name mmx64.efi | head -1)" "$dest/mmx64.efi"
install -m644 "$(find "$tmp/x" -path '*EFI/fedora/grubx64.efi' | head -1)" "$dest/grubx64.efi"
md=$(find "$tmp/x" -type d -path '*lib/modules/*' -prune -name '[0-9]*' | head -1)
kver=$(basename "$md")
echo "kernel Fedora: $kver"
mkdir -p "$root/usr/lib/modules" "$root/boot" "$root/etc/noras-build"
rm -rf "$root/usr/lib/modules/$kver"
cp -a "$md" "$root/usr/lib/modules/$kver"
install -m644 "$md/vmlinuz" "$root/boot/vmlinuz-fedora"
echo "$kver" > "$root/etc/noras-build/fedora-kver"
depmod -b "$root" "$kver" 2>/dev/null || depmod -b "$root/usr" "$kver" 2>/dev/null || true
for f in "$dest/shimx64.efi" "$dest/grubx64.efi" "$root/boot/vmlinuz-fedora"; do
  echo "== $f"; sbverify --list "$f" | grep -iE "subject:|issuer:" | head -4 || true
done
echo "SBAT grub Fedora:"; objcopy -O binary --only-section=.sbat "$dest/grubx64.efi" /dev/stdout | tr -d '\0' || true
du -sh "$root/usr/lib/modules/$kver"
rm -rf "$tmp"
