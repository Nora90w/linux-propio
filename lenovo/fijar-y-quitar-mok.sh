#!/bin/bash
# Deja Extreme Cooling (EC 0xBD=0x40) puesto y quita módulo + MOK SIN apagar el ventilador.
# El EC sigue con corriente de la batería, así que el valor puede durar aunque se apague el PC.
export DEBIAN_FRONTEND=noninteractive
if ! lsmod | grep -q noras_ventilador; then
  echo "El módulo no está cargado. Primero corre instalar-ventilador.sh (y enrola la MOK si lo pide)."; exit 1; fi
echo 1 > /sys/module/noras_ventilador/parameters/activo; sleep 6
rm -f /etc/modules-load.d/noras-ventilador.conf
# NO se descarga el módulo (al descargarlo apagaría el ventilador): solo se borra del disco
rm -rf /var/lib/dkms/noras-ventilador /usr/src/noras-ventilador-1.0 /lib/modules/*/updates/dkms/noras_ventilador.ko*
depmod -a
K=/var/lib/shim-signed/mok/MOK.der
printf '12345678\n12345678\n' | mokutil --delete $K
echo "LISTO. Reinicia: pantalla azul > Delete MOK > Continue > Yes > 12345678 > Reboot."
