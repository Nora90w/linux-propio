# Nora's Build

**Mi propia distro Linux**, basada en **Bazzite KDE**, construida con **BlueBuild**.

- Escritorio KDE Plasma con barra inferior centrada al estilo Windows 11.
- Lista para **Fortnite** (Epic Games Launcher + Proton + Easy Anti-Cheat Linux v2).
- Pensada para no calentar el equipo: modos de energía con un comando.
- **Cualquier idioma**: se elige en el instalador o en Configuración > Región e idioma. Los textos propios (bienvenida, asistente de Fortnite) están en español e inglés.
- Dos variantes: `noras-build` (AMD/Intel) y `noras-build-nvidia` (NVIDIA GTX 16xx/RTX o más nuevas).

## Regla de oro: no tocar el kernel

Fortnite exige Secure Boot con una llave que Epic reconozca. Epic reconoce la llave de
Universal Blue, que firma el kernel de Bazzite. Si esta imagen cambia o recompila el kernel,
o agrega módulos DKMS sin firmar, **Fortnite deja de funcionar**.

## Primer arranque: Fortnite

Al iniciar sesión por primera vez se abre el asistente **Preparar Fortnite**. Hace esto:

1. `mokutil --sb-state`: revisa Secure Boot.
2. `ujust enroll-secure-boot-key`: registra la llave si falta (luego reinicias y la confirmas en la pantalla azul MOK).
3. `ujust check-anticheat --set-kargs`: aplica los parámetros de kernel del anticheat.
4. `rpm-ostree kargs`: muestra los parámetros activos.
5. Abre la página del Epic Games Launcher para Linux.

En la BIOS/UEFI también hay que activar **Secure Boot** y **TPM 2.0**.
Puedes volver a abrirlo desde el menú o con `ujust preparar-fortnite`.

## Temperatura y rendimiento

| Comando | Qué hace |
|---|---|
| `ujust modo-fresco` | CPU en ahorro y GPU limitada al 70% de su potencia |
| `ujust modo-equilibrado` | CPU equilibrada y GPU limitada al 85% (**por defecto**) |
| `ujust modo-rendimiento` | Todo al máximo, el equipo se calienta más |
| `ujust estado-temperatura` | Muestra modo, límites y temperaturas |

El modo elegido se guarda y se vuelve a aplicar en cada arranque (servicio `noras-modo`).
El límite de GPU funciona en AMD y en la mayoría de NVIDIA de escritorio; algunas NVIDIA de notebook no lo permiten.

El mayor ahorro de calor en juegos es **limitar los FPS** a la frecuencia del monitor (en Fortnite: Configuración > Video > Límite de FPS).

## Cómo se construye

1. Cada cambio en `main` (y cada lunes) GitHub Actions construye las dos imágenes y las publica en
   `ghcr.io/<usuario>/noras-build` y `ghcr.io/<usuario>/noras-build-nvidia`.
2. Para la ISO: pestaña **Actions** > **Build ISO** > **Run workflow**, elige la variante y descarga el artefacto.
   Es una ISO live con el instalador de Bazzite; trae todo adentro y se instala sin internet.
3. Graba la ISO en un USB con Fedora Media Writer o Ventoy e instala.

### Configuración única

- Secreto `SIGNING_SECRET` con la llave privada de cosign (la pública está en `cosign.pub`).
- Para que los equipos instalados reciban actualizaciones, el paquete de GHCR debe ser **público**
  (GitHub > tu perfil > Packages > noras-build > Package settings > Change visibility).

### Pasar un equipo con Bazzite a esta imagen

```bash
rpm-ostree rebase ostree-unverified-registry:ghcr.io/<usuario>/noras-build:latest
systemctl reboot
rpm-ostree rebase ostree-image-signed:docker://ghcr.io/<usuario>/noras-build:latest
systemctl reboot
```

Si algo sale mal, en el menú de arranque elige la entrada anterior, o ejecuta `rpm-ostree rollback`.

## Estructura

```
recipes/            recetas BlueBuild (common.yml + una por variante)
files/system/       archivos copiados tal cual a la raíz de la imagen
files/justfiles/    comandos ujust propios
files/scripts/      scripts que corren al construir
installer/          instalador de la ISO (basado en el oficial de Bazzite)
```
