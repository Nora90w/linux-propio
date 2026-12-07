# Recetas propias. Se usan con: ujust <nombre>

# Asistente para dejar el equipo listo para Fortnite
preparar-fortnite:
    /usr/bin/preparar-fortnite

# Menos calor y ruido: perfil de energía ahorro + planificador scx_lavd si existe
modo-fresco:
    #!/usr/bin/bash
    powerprofilesctl set power-saver && echo "Perfil de energía: ahorro"
    if command -v scx_lavd >/dev/null; then
        sudo systemctl stop scx.service 2>/dev/null || true
        echo "Planificador scx_lavd en modo ahorro (hasta reiniciar). Para Fortnite, vuelve a modo-equilibrado si notas problemas con el anticheat."
        sudo systemd-run --unit=linux-propio-scx --collect scx_lavd --powersave
    fi

# Balance entre rendimiento y temperatura (por defecto)
modo-equilibrado:
    #!/usr/bin/bash
    sudo systemctl stop linux-propio-scx 2>/dev/null || true
    powerprofilesctl set balanced && echo "Perfil de energía: equilibrado"

# Máximo rendimiento (el equipo se calienta más)
modo-rendimiento:
    #!/usr/bin/bash
    sudo systemctl stop linux-propio-scx 2>/dev/null || true
    powerprofilesctl set performance && echo "Perfil de energía: rendimiento"

# Muestra temperatura y perfil de energía actuales
estado-temperatura:
    #!/usr/bin/bash
    echo "Perfil: $(powerprofilesctl get)"
    sensors 2>/dev/null | grep -Ei 'tctl|package|edge|junction|core 0|temp1' || echo "No se pudieron leer sensores"
