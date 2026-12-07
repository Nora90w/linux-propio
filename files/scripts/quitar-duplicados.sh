#!/usr/bin/env bash
# Quita apps duplicadas de Bazzite KDE. Bazzite ya quita por su cuenta Firefox RPM
# (queda el Flatpak), htop (queda btop), toolbox (queda distrobox), Discover (queda Bazaar)
# y el gestor de particiones de KDE.
# Aquí solo se quita lo que tiene un reemplazo ya instalado, y solo si ningún
# otro paquete depende de ello. Steam, herramientas de Steam Deck y Waydroid se conservan.
set -euo pipefail

declare -A DUPLICADOS=(
    [plasma-oxygen]="tema Oxygen antiguo (se usa Breeze)"
    [oxygen-icon-theme]="iconos Oxygen antiguos (se usan Breeze)"
    [msedit]="tercer editor de texto (quedan KWrite y vim)"
)

quitar=()
# Orden fijo: primero el tema, después sus iconos (los iconos dependen del tema).
for pkg in plasma-oxygen oxygen-icon-theme msedit; do
    if ! rpm -q "$pkg" >/dev/null 2>&1; then
        echo "No instalado: $pkg"
        continue
    fi
    # ¿Algún otro paquete instalado lo necesita?
    caps=$(rpm -q --provides "$pkg" | awk '{print $1}')
    dependientes=$(for c in $pkg $caps; do rpm -q --whatrequires "$c" 2>/dev/null; done \
        | grep -v '^no package' | grep -v "^$pkg-" | sort -u || true)
    # Ignorar dependientes que también se van a quitar
    for q in "${quitar[@]}"; do
        dependientes=$(grep -v "^$q-[0-9]" <<<"$dependientes" || true)
    done
    if [[ -n "$dependientes" ]]; then
        echo "Se conserva $pkg, lo necesitan: $dependientes"
        continue
    fi
    echo "Quitando $pkg: ${DUPLICADOS[$pkg]}"
    quitar+=("$pkg")
done

if (( ${#quitar[@]} )); then
    dnf5 -y remove --no-autoremove "${quitar[@]}" 2>/dev/null || dnf5 -y remove "${quitar[@]}"
fi
