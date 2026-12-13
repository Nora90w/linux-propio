#!/bin/bash
# Nora's Ventiladores: instala la app y todos los drivers de ventilador compatibles con Secure Boot.
# Sirve para notebooks, PC de escritorio y all-in-one. Detecta por capacidad, no por nombre de modelo.
set -e
export DEBIAN_FRONTEND=noninteractive
RAMA=${RAMA:-claude/project-thread-np6f91}
RAW=https://raw.githubusercontent.com/nora90w/linux-propio/$RAMA
T=$(mktemp -d); cd "$T"
echo "1/5 Paquetes..."
apt-get install -y dkms build-essential "linux-headers-$(uname -r)" mokutil git zenity \
  autoconf automake libcurl4-openssl-dev libssl-dev >/dev/null

dk(){ # dk nombre version carpeta : instala con DKMS (firma automática con la MOK de Ubuntu)
  dkms remove "$1/$2" --all >/dev/null 2>&1 || true
  rm -rf "/usr/src/$1-$2"; cp -r "$3" "/usr/src/$1-$2"
  dkms install "$1/$2" </dev/null >/dev/null && echo "   $1 OK" || echo "   $1 no compiló (se omite)"
}
echo "2/5 Drivers firmados..."
# a) Lenovo Y/Legion antiguas: Extreme Cooling
if grep -q LENOVO /sys/class/dmi/id/sys_vendor; then
  mkdir nv; for f in noras_ventilador.c Makefile dkms.conf; do curl -fsSL $RAW/lenovo/$f -o nv/$f; done
  dk noras-ventilador 1.0 nv; echo noras_ventilador > /etc/modules-load.d/noras-ventilador.conf
fi
# b) acpi_ec: acceso al EC que permite NBFC con Secure Boot y lockdown (notebooks de ~300 modelos)
git clone -q --depth 1 https://github.com/MusiKid/acpi_ec.git aec
mkdir ae; cp aec/src/acpi_ec.c ae/; echo 'obj-m := acpi_ec.o' > ae/Kbuild
printf 'PACKAGE_NAME="acpi_ec"\nPACKAGE_VERSION="1.0.4"\nBUILT_MODULE_NAME[0]="acpi_ec"\nDEST_MODULE_LOCATION[0]="/updates/dkms"\nMAKE[0]="make -C ${kernel_source_dir} M=${dkms_tree}/acpi_ec/1.0.4/build modules"\nAUTOINSTALL="yes"\n' > ae/dkms.conf
dk acpi_ec 1.0.4 ae
# c) it87 actualizado: placas madre Gigabyte/ITE nuevas (escritorio)
if [ "$(cat /sys/class/dmi/id/chassis_type)" -le 7 ] || [ "$(cat /sys/class/dmi/id/chassis_type)" -ge 13 ]; then
  git clone -q --depth 1 https://github.com/frankcrawford/it87.git it87
  mkdir i8; cp it87/it87.c it87/compat.h i8/; echo 'obj-m := it87.o' > i8/Kbuild
  printf 'PACKAGE_NAME="it87"\nPACKAGE_VERSION="1.0"\nBUILT_MODULE_NAME[0]="it87"\nDEST_MODULE_LOCATION[0]="/updates/dkms"\nMAKE[0]="make -C ${kernel_source_dir} M=${dkms_tree}/it87/1.0/build modules"\nAUTOINSTALL="yes"\n' > i8/dkms.conf
  dk it87 1.0 i8
fi
echo "3/5 NBFC (configuraciones de notebooks)..."
if [ ! -x /usr/bin/nbfc ]; then
  git clone -q --depth 1 -b 0.5.6 https://github.com/nbfc-linux/nbfc-linux.git nbfc
  (cd nbfc && ./autogen.sh && ./configure --prefix=/usr --sysconfdir=/etc && make -j"$(nproc)" && make install) >/dev/null 2>&1 \
    && echo "   NBFC OK" || echo "   NBFC no compiló (se omite)"
fi
echo "4/5 App..."
for f in noras-ventiladores:/usr/bin/noras-ventiladores noras-ventiladores.service:/etc/systemd/system/noras-ventiladores.service \
         noras-ventiladores.desktop:/usr/share/applications/noras-ventiladores.desktop modprobe-ventiladores.conf:/etc/modprobe.d/noras-ventiladores.conf; do
  curl -fsSL "$RAW/ventiladores/${f%%:*}" -o "${f#*:}"; done
chmod 755 /usr/bin/noras-ventiladores
echo "5/5 Llave de Secure Boot..."
K=/var/lib/shim-signed/mok/MOK.der
if [ -f $K ] && ! mokutil --test-key $K 2>&1 | grep -q "already enrolled"; then
  printf '12345678\n12345678\n' | mokutil --import $K
  echo "FALTA 1 PASO: reinicia. Pantalla azul: Enroll MOK > Continue > Yes > 12345678 > Reboot. (NO elijas 'Change Secure Boot state')"
fi
systemctl daemon-reload; systemctl enable --now noras-ventiladores >/dev/null 2>&1
/usr/bin/noras-ventiladores preparar
echo "Detectado:"; /usr/bin/noras-ventiladores detectar | sed 's/^/   /'
echo "LISTO: abre 'Nora's Ventiladores' en el menú."
rm -rf "$T"
