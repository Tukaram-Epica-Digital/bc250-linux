# 8. Estabilidad

**Riesgo: bajo.** Son pruebas de carga y lecturas. Lo único que hay que vigilar es la
temperatura.

Este documento se usa varias veces: una como **línea base** con la placa de serie, y otra
después de **cada** desbloqueo o ajuste. Sin línea base no puedes saber si un fallo es del
cambio que acabas de hacer o venía de antes.

## Orden

La memoria va primero. Si la memoria falla, todo lo que se escriba en disco mientras tanto
puede quedar dañado, así que no tiene sentido probar nada más.

| # | Prueba | Duración orientativa | Pasa si |
|---|---|---|---|
| 1 | Memoria, fuera del sistema | 4 pasadas completas | Cero errores |
| 2 | CPU, todos los hilos | 30 minutos | Sin errores de verificación ni del kernel, temperatura bajo límite |
| 3 | GPU | 30 minutos en bucle | Sin artefactos, sin reinicios de GPU, bajo 85 °C |
| 4 | Combinada, CPU y GPU a la vez | 30 minutos | Lo mismo. Es la que más exige a la fuente |
| 5 | Disco | Lo que tarde | Cero errores nuevos |
| 6 | Uso real | Sesión de juego de más de una hora | Sin cuelgues ni defectos de imagen |

Durante las pruebas 2 a 6, deja registrando en otra terminal:

```bash
./scripts/bc250-watch.sh estabilidad.csv
```

## 1. Memoria

Con **Memtest86+ arrancado desde un USB**, no con una herramienta dentro de Linux. Una
prueba desde el sistema no puede comprobar la memoria que el propio sistema está usando.

- Mínimo 4 pasadas completas.
- **Con un solo error, para.** No sigas con el resto ni uses el disco hasta resolverlo.

Para validar un overclock o undervolt de CPU, la prueba se hace **con el ajuste activo**.
Como Memtest86+ arranca fuera de Linux y no carga tu servicio de ajuste, esto solo es
posible si el ajuste está en la BIOS. Si lo aplicas desde Linux, complementa con una
prueba de memoria dentro del sistema, sabiendo que es menos exhaustiva:

```bash
sudo pacman -S --needed stress-ng
stress-ng --vm 1 --vm-bytes 60% --vm-method all --verify --timeout 60m --metrics-brief
```

## 2. CPU

```bash
stress-ng --cpu 0 --cpu-method all --verify --timeout 30m --metrics-brief
```

`--verify` comprueba los resultados de los cálculos. Un equipo inestable puede no
colgarse y aun así calcular mal, y esa es la clase de fallo que corrompe datos.

## 3. GPU

Una prueba gráfica exigente en bucle. La comunidad usa Unigine Superposition en 1080p
Extreme durante 30 minutos o más. Mira la imagen: los artefactos no salen en ningún registro.

Con 40 CU, además, la prueba por grupos de [06-40-cu.md](06-40-cu.md).

## 4. Combinada

Las pruebas 2 y 3 a la vez. Es el peor caso para la fuente y la refrigeración, y el que
más se parece a un juego exigente.

## 5. Disco

```bash
sudo btrfs scrub start -Bd /
sudo btrfs device stats /
sudo smartctl -a /dev/nvme0
```

Los contadores de `btrfs device stats` deben estar a cero o, si ya había errores antiguos,
**no aumentar**. Anota los valores antes y después.

## 6. Uso real

Una sesión larga del juego que más uses. Ninguna prueba sintética sustituye a esto.

## Criterios de parada

Detén la prueba y vuelve al último estado bueno si aparece cualquiera de estos:

- `Oops`, `BUG`, «Corrupted page table» o error de comprobación de máquina (`mce`) en el
  diario del kernel.
- Reinicio de la GPU o errores del controlador `amdgpu`.
- Un error de memoria o un fallo de verificación de `stress-ng`.
- Un contador de Btrfs que sube, o un aviso de suma de comprobación incorrecta.
- GPU por encima de 90 °C, o CPU por encima de 95 °C.
- Un apagado o reinicio que no has pedido.

Para ver el diario del arranque actual:

```bash
journalctl -k -b --no-pager | grep -Ei 'oops|bug:|page table|mce|amdgpu.*error|csum failed'
```

## Si ya hubo un fallo

Esto es lo que seguimos tras el incidente de [07-cpu-oc-undervolt.md](07-cpu-oc-undervolt.md).
El orden importa.

1. **Deja de escribir en el disco** todo lo que puedas.
2. **Copia externa** de lo importante y del historial de errores, verificada.
3. **Todo a valores de fábrica**: BIOS, CPU y GPU. Servicios de ajuste desactivados.
4. **Memtest86+**, 4 pasadas. Si falla a valores de fábrica, el problema es de la memoria
   o de la placa, no del ajuste.
5. Con la memoria limpia, **comprobación del disco en solo lectura**:

   ```bash
   sudo btrfs scrub start -Bdr /
   ```

   La `r` hace que no intente reparar nada. Guarda la salida.

6. **Restaura los archivos dañados desde su origen** (reinstalar el paquete, volver a
   descargar, copia de seguridad). Si los datos están en perfil `single`, que es lo normal
   con un solo disco, Btrfs detecta el daño pero no puede repararlo.
7. Lee los archivos restaurados enteros y confirma que no aparecen avisos nuevos.

**No hagas esto:**

- `btrfs check --repair`. Puede empeorar un sistema de archivos que solo tenía un archivo dañado.
- Borrar los contadores de errores. Son la única prueba de qué pasó y cuándo.
- Reintentar en bucle una lectura que falla.
- Volver a activar el ajuste «para ver si era eso» antes de tener la copia hecha.

## Qué apuntar

Para cada tanda: fecha, kernel, qué cambió respecto a la anterior, duración de cada
prueba, temperatura máxima de CPU y GPU, y resultado. Guarda el CSV de `bc250-watch.sh`.
Cuando algo falle dentro de un mes, esa hoja es lo que te dirá desde cuándo.
