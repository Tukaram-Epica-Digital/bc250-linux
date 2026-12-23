# Fuentes y créditos

Consultadas el 23 de diciembre de 2026. Estas páginas se actualizan; si algo de esta guía
no coincide con ellas, **mandan ellas**.

## Documentación

| Recurso | Para qué |
|---|---|
| [Documentación comunitaria de la BC-250](https://elektricm.github.io/amd-bc250-docs/) | La referencia principal: hardware, BIOS, kernel, Mesa, gobernador, sensores, desbloqueos |
| [bc250-documentation](https://github.com/mothenjoyer69/bc250-documentation) | La guía original. Más breve y en parte superada, pero sigue siendo útil para el hardware |
| [Tom's Hardware: prueba de la BC-250 con 8 núcleos y 40 CU](https://www.tomshardware.com/pc-components/cpus/benchmarking-amds-bc-250-offering-steam-machine-like-performance-at-half-the-price-unlocking-40-cus-eight-zen-2-cores-on-the-repurposed-ps5-apu) | Recorrido completo de un tercero y variabilidad entre placas |

Páginas concretas de la documentación comunitaria:

- [Alimentación](https://elektricm.github.io/amd-bc250-docs/hardware/power/) y
  [pines](https://elektricm.github.io/amd-bc250-docs/hardware/pinouts/)
- [Flasheo de la BIOS](https://elektricm.github.io/amd-bc250-docs/bios/flashing/) y
  [recuperación](https://elektricm.github.io/amd-bc250-docs/bios/recovery/)
- [Kernel](https://elektricm.github.io/amd-bc250-docs/linux/kernel/) y
  [Mesa](https://elektricm.github.io/amd-bc250-docs/linux/mesa/)
- [Gobernador](https://elektricm.github.io/amd-bc250-docs/system/governor/)
- [Sensores](https://elektricm.github.io/amd-bc250-docs/system/sensors/)
- [Desbloqueo de 8 núcleos](https://elektricm.github.io/amd-bc250-docs/system/8core-unlock/)
- [Desbloqueo de 40 CU](https://elektricm.github.io/amd-bc250-docs/system/40cu-unlock/)
- [Overclock](https://elektricm.github.io/amd-bc250-docs/bios/overclocking/)
- [Cajas y fuentes](https://elektricm.github.io/amd-bc250-docs/community/cases/)

## Proyectos

| Proyecto | Autoría | Paso |
|---|---|---|
| [BIOS modificada con menú de chipset](https://gitlab.com/TuxThePenguin0/bc250-bios/) | TuxThePenguin0 | [1](01-bios.md) |
| [Paquete de actualización de BIOS por USB](https://github.com/kenavru/BC-250) | kenavru | [1](01-bios.md) |
| [cyan-skillfish-governor](https://github.com/filippor/cyan-skillfish-governor), rama `smu` ([AUR](https://aur.archlinux.org/packages/cyan-skillfish-governor-smu)) | filippor, Magnap | [3](03-gobernador-gpu.md) |
| [oberon-governor](https://gitlab.com/mothenjoyer69/oberon-governor) (anterior) | mothenjoyer69, TuxThePenguin0 | [3](03-gobernador-gpu.md) |
| [nct6687d](https://github.com/Fred78290/nct6687d) | Fred78290 | [4](04-sensores-ventiladores.md) |
| `bc250-core-cu-unlock` | GabriWar | [5](05-8-nucleos.md) |
| `bc250-acpi-fix` | e-tho | [5](05-8-nucleos.md) |
| [Menú de firmware UEFI con desbloqueo de 8 núcleos](https://github.com/Forbidden-Darkness/AMD-BC-250-UEFI-v2.2-Firmware-Menu-Script) | Forbidden-Darkness, con trabajo de rw-r-r-0644 y RescueMei | [5](05-8-nucleos.md) |
| [BC250-DXEv3-BIOSMOD](https://github.com/RescueMei/BC250-DXEv3-BIOSMOD) y [BC250-DXEv3-Core-Unlock](https://github.com/RescueMei/BC250-DXEv3-Core-Unlock) | RescueMei | [5](05-8-nucleos.md) |
| `bc250-40cu-unlock` (archivado) | duggasco | [6](06-40-cu.md) |
| [bc250-cu-live-manager](https://github.com/WinnieLV/bc250-cu-live-manager) | WinnieLV | [6](06-40-cu.md) |
| `linux-cachyos-bc250` | MastaG | [2](02-sistema.md), [6](06-40-cu.md) |
| `bc250_smu_oc` | bc250-collective (mrfrakes, dantistnfs, shinf1x) | [7](07-cpu-oc-undervolt.md) |
| [MangoHud](https://github.com/flightlessmango/MangoHud) | flightlessmango | [10](10-medicion.md) |
| [CachyOS](https://cachyos.org/) | CachyOS | [2](02-sistema.md) |

Los proyectos sin enlace se citan por el nombre con el que aparecen en la documentación
comunitaria. Búscalos desde allí para llegar al repositorio correcto y no a una copia.

## Sobre esta guía

- Los comandos y valores de los pasos 1 a 7 proceden de esas fuentes. **No los hemos
  verificado todos en nuestra unidad**; lo que sí está registrado en ella figura en
  [nuestra-unidad.md](nuestra-unidad.md).
- Las versiones de kernel y Mesa cambian cada pocas semanas. Las tablas de versiones
  buenas y malas son las de la fecha de consulta.
- Los límites de voltaje y temperatura son los que publica la comunidad. Cada chip es
  distinto y ningún límite garantiza nada.

## Aviso

Modificar la BIOS, la alimentación, las frecuencias o los voltajes de esta placa puede
dañarla de forma permanente y hacer perder datos. Todo lo que hagas siguiendo esta guía
es responsabilidad tuya.
