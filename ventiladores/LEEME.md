# Nora's Ventiladores

Controla el ventilador (Automático / Siempre encendido / Máximo) en notebooks, PC de escritorio y all-in-one,
**con Secure Boot y lockdown activos** (solo drivers firmados, nada se inyecta en juegos → sin riesgo EAC).
No toca el ventilador de la tarjeta de video.

Detecta por capacidad, no por nombre de modelo:

| Equipo | Cómo |
|---|---|
| PC de escritorio / placas madre (ASUS, MSI, ASRock, Gigabyte…) | hwmon pwm de nct6775, it87 (incluye it87 actualizado firmado), f71882fg, w83627ehf |
| Coolers AIO/controladoras USB (NZXT, Corsair, Aquacomputer) | hwmon pwm del kernel |
| HP Omen/Victus, ASUS, Dell (incl. all-in-one) | hp-wmi, asus-wmi, dell_smm_hwmon |
| ThinkPad | thinkpad_acpi (fan_control=1) |
| MSI notebooks | msi-ec (cooler_boost) |
| Lenovo Y520/Y720/Legion antiguas | módulo propio noras_ventilador (EC 0xBD, Extreme Cooling) |
| ~330 notebooks más (HP, Acer, ASUS, Lenovo…) | NBFC-Linux + acpi_ec firmado, solo si hay config exacta del modelo |
| IdeaPad | ideapad_laptop fan_mode |

Instalar en un Nora's Build ya instalado:
`curl -fsSL https://raw.githubusercontent.com/nora90w/linux-propio/claude/project-thread-np6f91/ventiladores/instalar.sh | sudo bash`
