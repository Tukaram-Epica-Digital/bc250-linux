# 2. Sistema: CachyOS, kernel, Mesa y memoria

**Riesgo: bajo.** Todo lo de esta página se deshace quitando un archivo o un parámetro.

## Distribución

Usamos **CachyOS** (basada en Arch, de actualización continua). Razones prácticas:

- Trae kernel y Mesa recientes, que es lo que esta placa necesita.
- No es inmutable, así que admite los ajustes de bajo nivel de los pasos siguientes. En
  distribuciones inmutables como Bazzite algunos desbloqueos no se pueden aplicar igual.

Fedora, Arch y Bazzite también funcionan según la documentación de la comunidad. Los
comandos de esta guía son los de Arch y CachyOS.

**Evita las imágenes «ya optimizadas» de terceros.** Suelen estar desactualizadas y no
sabes qué llevan dentro.

## Instalación

1. Arranca el instalador. Si no da imagen, añade `nomodeset` a la línea del kernel
   **solo para instalar**.
2. Instala de forma normal.
3. Actualiza todo:

   ```bash
   sudo pacman -Syu
   ```

4. Quita `nomodeset` si lo habías puesto. Con él no hay aceleración gráfica.

## Kernel

| | Versión |
|---|---|
| Mínimo | 6.12 |
| Recomendado | La última 7.3.x, o 6.18 LTS a partir de 6.18.20 |
| **No usar** | 6.15.0 a 6.15.6 y 6.17.8 a 6.17.10 (la gráfica no inicializa) |
| Tampoco | Versiones candidatas (`-rc`) ni `linux-next` |

Si un kernel nuevo no arranca, elige la entrada anterior en el gestor de arranque.
Mantén siempre instalado un kernel que sepas que funciona.

### El kernel `cachyos-bc250`

Existe un kernel de CachyOS adaptado a esta placa, mantenido por un tercero (MastaG). Lleva
integrados los parches del desbloqueo de 40 CU, que así se activa con parámetros de
arranque en lugar de recompilar el módulo en cada actualización.

Es el que usa **nuestra unidad** (serie 7.3). A cambio:

- Su repositorio pide relajar la verificación de firmas de paquetes. Es una decisión de
  confianza: instalas un kernel compilado por una persona, no por la distribución.
- Espera un firmware de gestión (SMU) parcheado para leer bien frecuencias, potencia y
  temperaturas. Sin él esas lecturas pueden salir sin sentido.

Si no quieres depender de él, el kernel normal de CachyOS sirve para todo lo demás, y las
40 CU se pueden activar en caliente ([06-40-cu.md](06-40-cu.md)).

## Mesa

| | Versión |
|---|---|
| Mínimo | 25.1.0 (primer soporte de la BC-250 en RADV) |
| Recomendado | 26.2.1 o posterior |
| Evitar | 26.2.0 (detecta mal la placa) |

```bash
sudo pacman -S --needed mesa vulkan-radeon vulkan-tools mesa-utils
vulkaninfo --summary | grep -E 'driverName|driverInfo|deviceName'
```

Debe aparecer `radv` como controlador y un nombre de dispositivo del estilo
`AMD Radeon Graphics (RADV GFX1013)`. Si sale `llvmpipe`, no hay aceleración: revisa que
no quede `nomodeset` en `/proc/cmdline` y que el módulo `amdgpu` esté cargado.

Con Mesa actual no hace falta ninguna variable de entorno para que funcione.

## Memoria compartida

De serie el controlador solo deja a la GPU usar unos 8 GB de los 16. Para que pueda usar
más, crea `/etc/modprobe.d/bc250-memoria.conf` con el contenido de
[config/modprobe.d/bc250-memoria.conf](../config/modprobe.d/bc250-memoria.conf):

```
options ttm pages_limit=3959290 page_pool_size=3959290
options amdgpu gttsize=14750
```

Regenera la imagen de arranque y reinicia:

```bash
sudo mkinitcpio -P
```

Para deshacerlo, borra el archivo y repite el comando.

## Parámetros del kernel

| Parámetro | Qué hacer |
|---|---|
| `nomodeset` | Solo durante la instalación. Quitarlo después |
| `amd_iommu=on` | **Nunca.** El IOMMU no funciona en esta placa |
| `mitigations=off` | Opcional. Da algo más de rendimiento a cambio de desactivar protecciones de seguridad. No lo recomendamos en un equipo con datos o cuentas que te importen |
| `amdgpu.sg_display=0` | Solo en kernels anteriores a 6.10 |

Dónde se editan depende del gestor de arranque de tu instalación (GRUB, systemd-boot o
Limine). Hay un ejemplo comentado en [config/kernel-cmdline.ejemplo](../config/kernel-cmdline.ejemplo).

## Intercambio

Con 16 GB compartidos entre sistema y gráfica, la memoria se acaba antes que en un PC con
gráfica dedicada. CachyOS activa memoria comprimida (zram) por defecto; déjala. La
comunidad recomienda además un espacio de intercambio amplio para que un juego que se pasa
de memoria se ralentice en lugar de cerrarse.

## Comprobación

```bash
./scripts/bc250-doctor.sh
```

Deben salir en `PASS`: `kernel`, `cmdline`, `mesa` y `memoria`.
