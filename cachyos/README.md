# Nora's Build (base CachyOS)

ISO propia de Nora's Build, armada con los scripts de
[CachyOS-Live-ISO](https://github.com/CachyOS/CachyOS-Live-ISO) (GPL-3.0, ver LICENSE)
y el instalador Calamares de CachyOS en modo **sin internet**.

- `archiso/` perfil de la ISO (paquetes, arranque, marca).
- `archiso/airootfs/` archivos propios: `noras-modo`, `preparar-fortnite`, `noras-marca`,
  instalador (`noras-instalar`, `noras-preparar-destino`) y su configuración.
- `marca/` imágenes (logo N, fondos, instalador).
- La ISO se arma y se sube a SourceForge con `.github/workflows/cachyos-iso.yml`.

Créditos: CachyOS, Arch Linux, archiso y Calamares.
