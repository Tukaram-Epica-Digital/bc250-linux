# 5. Desbloqueo de 8 núcleos

**Riesgo: medio.** El método en caliente no escribe nada permanente y se deshace con un
arranque en frío. El método por BIOS es permanente y tiene el riesgo de cualquier flasheo.

**Requisito:** haber pasado la línea base de [08-estabilidad.md](08-estabilidad.md) con
los 6 núcleos de serie.

## Qué se desbloquea

El chip tiene 8 núcleos Zen 2. La placa arranca con dos de ellos ocultos por una máscara
del firmware, no por un defecto físico comprobado. Quitando la máscara, el sistema ve
8 núcleos y 16 hilos.

En la placa que probó la comunidad, el trabajo en paralelo mejoró cerca de un 37 % con
16 hilos frente a 12. **Cada chip es distinto**: hay unidades en las que algún núcleo
oculto no es estable.

## Método recomendado: en caliente, desde Linux

Herramienta: `bc250-core-cu-unlock` de GabriWar ([fuentes](fuentes.md)). Necesita
`pciutils` y permisos de administrador.

1. Para el gobernador de la GPU. Comparten canal con el firmware:

   ```bash
   sudo systemctl stop cyan-skillfish-governor-smu
   ```

2. Mira el estado y aplica:

   ```bash
   sudo ./bc250-8core-unlock.sh status
   sudo ./bc250-8core-unlock.sh apply
   sudo reboot
   ```

   El desbloqueo se mantiene en un **reinicio en caliente** y se pierde al **apagar del
   todo**. Esa es la red de seguridad: si algo va mal, apaga, corta la fuente unos
   segundos y vuelve a encender con 6 núcleos.

3. Comprueba:

   ```bash
   lscpu | grep -E 'Core\(s\) per socket|^CPU\(s\)'
   ```

   Debe mostrar 8 núcleos y 16 CPU.

4. Valida los núcleos nuevos uno a uno con el script de pruebas que trae la herramienta
   (`test-cores.sh`) y después pasa la validación completa de
   [08-estabilidad.md](08-estabilidad.md).

5. Solo cuando todo haya pasado, instálalo para que se aplique en cada arranque:

   ```bash
   sudo ./bc250-8core-unlock.sh install
   ```

## Arreglo de ACPI

Las tablas de energía de la placa describen 6 núcleos. Tras el desbloqueo, los hilos
nuevos (CPU 12 a 15) se quedan sin estados de reposo y consumen de más. La comunidad
publica tablas corregidas en `bc250-acpi-fix`. Sigue sus instrucciones y comprueba con:

```bash
cpupower --cpu all idle-info --silent
```

## Método alternativo: por BIOS

Hay dos BIOS de la comunidad, las dos construidas sobre la P3.00 con menú de chipset, que
activan los 8 núcleos **antes de que arranque el sistema**. Así el desbloqueo sobrevive a
un arranque en frío y no depende de nada instalado en Linux.

| | Menú de firmware de Forbidden-Darkness | MeiMeiDXEv3 de RescueMei |
|---|---|---|
| Qué es | Imagen lista para flashear, con un menú guiado desde un USB | Parche que aplicas tú sobre `BC250_3.00_CHIPSETMENU.ROM` |
| Versiones | De la 0.1 a la 0.5 (diciembre de 2026) | «V3», sin versiones publicadas |
| Cómo se obtiene | Paquete de la página de versiones del proyecto | Script `ApplyDeltaPatch.sh`, que genera `BC250_3.00_MeiMeiDXEv3.ROM` |
| Cómo se flashea | Desde la consola EFI del USB, con su propio menú | Con el método que prefieras de [01-bios.md](01-bios.md) |
| Se puede desactivar desde la BIOS | Sí, salvo en la primera versión (0.1.0), que deja los 8 núcleos fijos | Sí |
| Dónde está el ajuste | `Advanced` → `CPU Configuration`, o `Advanced` → `DXE Driver Configuration`, según la versión | `Advanced` → `MeiMeiDXEv3 Menu` |
| Modos | Activado o desactivado | Desactivado, todos los núcleos o máscara por núcleo |
| Sumas publicadas | Ninguna | MD5 de la imagen de entrada, la de salida y el parche |
| Licencia | GPL-3.0 | MIT |

La documentación de la comunidad se refiere al primero como «MeiMeiDXE-T-v2» y lo
califica como la opción de más riesgo de su lista, porque reescribe el bloque de arranque.
Los dos proyectos están enlazados en [fuentes.md](fuentes.md).

Lo que hay que saber antes de elegir este camino:

- **Valida primero los 8 núcleos en caliente.** El propio autor del menú de firmware
  pide usarlo solo en placas en las que ya se ha comprobado, con el método original, que
  los 8 núcleos funcionan. No todas las placas pueden activar todos.
- **Ninguno publica una suma SHA-256 de la imagen desbloqueada.** No puedes comprobar el
  archivo contra una referencia independiente. Descárgalo solo del repositorio del autor.
- **Ten un camino de recuperación** antes de activar nada: copia de la BIOS y, a ser
  posible, un programador SPI.
- **Si un núcleo desbloqueado resulta inestable**, desactiva el ajuste en la BIOS. Si la
  placa no llega al menú, borra la CMOS: en el menú de firmware eso devuelve los núcleos a
  su estado de fábrica. Si tampoco, toca reprogramar el chip.
- **Bajar de 8 núcleos al estado de fábrica** provoca un corte de alimentación inmediato
  en el menú de firmware, y el otro proyecto puede pedir un arranque en frío. Es lo esperado.
- **No dupliques el arreglo de ACPI.** Estas BIOS pueden inyectar ya las tablas
  corregidas. Si además instalas las de `bc250-acpi-fix` desde Linux, desactiva la
  inyección en la BIOS, o al revés. Comprueba el resultado con la orden del apartado anterior.

Con este método no hace falta parar el gobernador ni instalar ningún servicio para el
desbloqueo: el sistema arranca ya con 8 núcleos y 16 hilos.

### Cómo saber cuál tienes

La versión que muestra `sudo dmidecode -t bios` no distingue una de otra, porque las dos
parten de la P3.00. Entra en la BIOS con `Supr` y mira el menú `Advanced`:

- Si hay una entrada **`MeiMeiDXEv3 Menu`**, es la de RescueMei.
- Si el ajuste de núcleos está en **`CPU Configuration`** o en **`DXE Driver Configuration`**,
  es el menú de firmware de Forbidden-Darkness.
- Si los 8 núcleos están activos y **no hay ningún ajuste** para desactivarlos, es la
  primera versión (0.1.0) del menú de firmware.

### Nuestra unidad

Lleva una BIOS 3.00 con el desbloqueo de 8 núcleos integrado. No tenemos apuntado cuál de
las dos. La más probable es el menú de firmware de Forbidden-Darkness, porque es la que
se distribuye lista para flashear y la única que la documentación describe como camino
por BIOS; está **sin confirmar** hasta mirarlo en el menú `Advanced`.

La flasheamos directamente, sin la fase previa en caliente. Si empezáramos hoy lo
haríamos en el orden de esta página: todas las pruebas, incluida la de memoria desde USB,
se hicieron ya con 8 núcleos, y no nos quedó una línea base con 6 con la que comparar
cuando apareció la inestabilidad de [07-cpu-oc-undervolt.md](07-cpu-oc-undervolt.md).

## Avisos

- **Cualquier overclock o undervolt anterior deja de valer.** Con 8 núcleos hay más
  consumo y más caída de tensión. Hay que volver a validar desde valores de fábrica.
- **Sube la temperatura.** La comunidad midió 82 °C de CPU a frecuencia de serie con los
  16 hilos cargados. Revisa la refrigeración antes.
- **Las lecturas de frecuencia de la GPU pueden salir absurdas** después del desbloqueo.
  Es un fallo de lectura conocido.
- No uses versiones antiguas de las herramientas que reinician solas: provocaron bucles
  de arranque.

## Comprobación

```bash
./scripts/bc250-doctor.sh --expect-cores 8
```

## Deshacer

- **En caliente, sin instalar:** apagar del todo y encender.
- **En caliente, instalado como servicio:** desactívalo con la propia herramienta y
  después apaga del todo.
- **Por BIOS:** desactiva el ajuste en el menú `Advanced` y guarda. Si no hay ajuste o la
  placa no llega al menú, borra la CMOS; como último recurso, flashea la P3.00 con menú
  de chipset sin desbloqueo.
