#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="noras-build"
iso_label="NORAS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Nora's Build (basada en CachyOS)"
iso_application="Nora's Build Live"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
## GRUB
bootmodes=('bios.syslinux' 'uefi.grub')
## systemd-boot
#bootmodes=('bios.syslinux' 'uefi.systemd-boot')
arch="x86_64"
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
# zstd: se descomprime mucho más rápido que xz, así la instalación tarda menos.
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '19' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/etc/polkit-1/rules.d"]="0:0:750"
  ["/etc/sudoers.d"]="0:0:750"
  ["/etc/sudoers.d/g_wheel"]="0:0:440"
  ["/root/.automated_script.sh"]="0:0:755"
  ["/root/.gnupg"]="0:0:700"
  ["/usr/local/bin/choose-mirror"]="0:0:755"
  ["/usr/local/bin/dmcheck"]="0:0:755"
  ["/usr/local/bin/calamares-online.sh"]="0:0:755"
  ["/usr/local/bin/remove-nvidia"]="0:0:755"
  ["/usr/local/bin/removeun"]="0:0:755"
  ["/usr/local/bin/removeun-online"]="0:0:755"
  ["/usr/local/bin/prepare-live-desktop.sh"]="0:0:755"
  ["/usr/local/bin/nvidia-module-loader"]="0:0:755"
  ["/usr/local/bin/pkexec-wrapper"]="0:0:755"
  ["/usr/local/bin/noras-instalar"]="0:0:755"
  ["/usr/local/bin/noras-preparar-destino"]="0:0:755"
  ["/usr/local/bin/noras-proteger-windows"]="0:0:755"
  ["/usr/local/bin/noras-ajustes-finales"]="0:0:755"
  ["/root/customize_airootfs.sh"]="0:0:755"
  ["/usr/bin/noras-modo"]="0:0:755"
  ["/usr/bin/noras-estirada"]="0:0:755"
  ["/usr/lib/noras-build/noras-edid"]="0:0:755"
  ["/usr/lib/noras-build/noras-gpu-dedicada"]="0:0:755"
  ["/usr/bin/preparar-fortnite"]="0:0:755"
  ["/usr/bin/noras-build-primer-inicio"]="0:0:755"
  ["/usr/bin/noras-marca"]="0:0:755"
  ["/usr/bin/noras-secureboot"]="0:0:755"
)
