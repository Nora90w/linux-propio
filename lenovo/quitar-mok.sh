#!/bin/bash
# Quita el módulo noras_ventilador y la llave MOK propia (EAC de Fortnite la rechaza).
export DEBIAN_FRONTEND=noninteractive
rm -f /etc/modules-load.d/noras-ventilador.conf
modprobe -r noras_ventilador 2>/dev/null
dkms remove noras-ventilador/1.0 --all >/dev/null 2>&1; rm -rf /usr/src/noras-ventilador-1.0
K=/var/lib/shim-signed/mok/MOK.der
if mokutil --test-key $K 2>&1 | grep -q "already enrolled"; then
  printf '12345678\n12345678\n' | mokutil --delete $K
  echo "FALTA 1 PASO: reinicia. Pantalla azul: Delete MOK > Continue > Yes > 12345678 > Reboot."
else echo "La llave ya no está enrolada."; fi
mokutil --list-new 2>/dev/null | grep -q . && mokutil --revoke-import 2>/dev/null
echo "Llaves que quedarán:"; mokutil --list-enrolled | grep -i 'CN=' | sed 's/^ */   /'
