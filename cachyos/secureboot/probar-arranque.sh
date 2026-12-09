#!/usr/bin/env bash
# Prueba la ISO en una máquina virtual UEFI con Secure Boot ACTIVADO y las llaves de
# Microsoft (como un PC real). Falla si shim, GRUB o el kernel son rechazados, o si
# el sistema en vivo no llega a arrancar.
#   $1 = ISO   $2 = certificado del USB (.crt) que el usuario registra en MokManager
set -uo pipefail
ISO="$1"; CRT="${2:-}"; W=$(mktemp -d)
CODE=$(ls /usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd /usr/share/edk2-ovmf/x64/OVMF_CODE.secboot.fd 2>/dev/null | head -1)
VARS=$(ls /usr/share/edk2/x64/OVMF_VARS.4m.fd /usr/share/edk2-ovmf/x64/OVMF_VARS.fd 2>/dev/null | head -1)
[[ -n "$CODE" && -n "$VARS" ]] || { echo "Falta OVMF"; exit 1; }
# Llaves de Microsoft (como cualquier PC con Windows) + la llave del USB, que en un PC real
# queda en MOK tras "Enroll key from disk" (shim acepta igual db y MOK).
# Sin $2: solo llaves de fábrica (lo que trae cualquier PC con Windows).
extra=(); [[ -n "$CRT" ]] && extra=(--add-db 605dab50-e046-4300-abb6-3dd810dd8b23 "$CRT")
virt-fw-vars --input "$VARS" --output "$W/vars.fd" --secure-boot --enroll-redhat "${extra[@]}" || exit 1
virt-fw-vars --input "$W/vars.fd" --print | grep -iE "SecureBoot|PK|KEK|db" | head -20
KVM=(); [[ -w /dev/kvm ]] && KVM=(-enable-kvm -cpu host)
echo "KVM: ${KVM[*]:-no (lento)}"
qemu-system-x86_64 "${KVM[@]}" -machine q35,smm=on -m 8192 -smp 4 \
    -global driver=cfi.pflash01,property=secure,value=on \
    -drive if=pflash,format=raw,unit=0,file="$CODE",readonly=on \
    -drive if=pflash,format=raw,unit=1,file="$W/vars.fd" \
    -drive file="$ISO",media=cdrom,readonly=on -boot d \
    -display none -serial file:"$W/serie.log" -no-reboot &
QPID=$!
fin=$(( SECONDS + ${PRUEBA_MINUTOS:-25} * 60 )); r=1
while (( SECONDS < fin )); do
    sleep 10
    if grep -aqiE "Security Violation|Verification failed|bad shim signature|prohibited by secure boot|Kernel panic" "$W/serie.log"; then
        echo "ERROR de arranque seguro"; r=2; break
    fi
    if grep -aqE "Hostname set to|Started .*Hostname Service|login: " "$W/serie.log"; then echo "OK: el sistema en vivo arrancó con Secure Boot"; r=0; break; fi
    kill -0 $QPID 2>/dev/null || { echo "QEMU terminó"; break; }
done
kill $QPID 2>/dev/null
echo "----- consola serie (filtrada) -----"
tr -d '\r' < "$W/serie.log" | grep -aE "Nora|shim|Secure|secureboot|Linux version|Lockdown|Run /init|Hostname|error|Verification|Violation|Kernel panic|SBAT" | head -60
echo "----- final -----"; tr -d '\r' < "$W/serie.log" | tail -25
exit $r
