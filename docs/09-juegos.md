# 9. Jugar

**Riesgo: bajo.**

Esta página vale para cualquier juego que tengas y que funcione en Linux, sea nativo o
mediante Proton. No trata de dónde conseguir juegos.

## Lo básico

```bash
sudo pacman -S --needed steam gamescope mangohud gamemode
```

- **Steam con Proton** cubre la mayor parte del catálogo de Windows. Activa Steam Play
  para todos los títulos en los ajustes de compatibilidad.
- **Gamescope** es un compositor mínimo que ejecuta el juego en su propia sesión, con
  resolución interna y de salida separadas, escalado y control de sincronización.
- **MangoHud** enseña y registra el rendimiento.

## Qué esperar de esta placa

Con 40 CU y 8 núcleos la máquina queda en la zona de una consola de la generación actual,
con tres diferencias que condicionan los ajustes:

1. **16 GB para todo.** Sistema, juego y texturas salen del mismo sitio. Las texturas al
   máximo son lo primero que hay que bajar si el juego se queda sin memoria.
2. **Disco a 1 GB/s.** Los juegos que cargan datos sobre la marcha pueden mostrar texturas
   tardías o pausas que no son culpa de la GPU.
3. **Trazado de rayos caro.** La GPU es RDNA 2 de primera hornada. Funciona, pero cuesta
   mucho para lo que aporta. Nuestra recomendación es dejarlo desactivado.

Como punto de partida: **1080p, ajustes medios o altos, sin trazado de rayos**. Sube desde
ahí midiendo.

## Opciones de lanzamiento

En Steam, en las propiedades del juego. Ejemplos:

Solo el contador:

```
mangohud %command%
```

Sesión de Gamescope a 1080p, a pantalla completa:

```
gamescope -W 1920 -H 1080 -f -- mangohud %command%
```

Resolución interna de 720p escalada a 1080p con FSR:

```
gamescope -w 1280 -h 720 -W 1920 -H 1080 -F fsr -f -- mangohud %command%
```

Si un juego muestra defectos gráficos, prueba:

```
RADV_DEBUG=nohiz %command%
```

Cambia **una** opción cada vez y anota el efecto. Una línea de lanzamiento con seis
variables copiadas de un foro no se puede depurar.

## Resolución interna y de salida

No son lo mismo y conviene no confundirlas al comparar:

- **Interna** (`-w`, `-h`): a la que el juego dibuja. Es la que determina la carga de la GPU.
- **De salida** (`-W`, `-H`): la que recibe el monitor.

Una captura a «1080p» que por dentro dibuja a 720p no es comparable con una que dibuja a
1080p. Apunta siempre las dos.

## Limitador, sincronización y generación de fotogramas

- **Para medir**, sin limitador de FPS ni generación de fotogramas. Con el limitador
  puesto mides el limitador.
- **Para jugar**, un límite estable (30, 40 o 60 según el juego) suele sentirse mejor que
  una cifra más alta que oscila.
- **Generación de fotogramas**: solo compensa si el juego ya mantiene una base estable.
  Con caídas, las amplifica.

## Cuando algo va mal

| Síntoma | Mira primero |
|---|---|
| El juego no arranca | Otra versión de Proton. El registro de Proton (`PROTON_LOG=1 %command%`) |
| Defectos gráficos | `RADV_DEBUG=nohiz`. Si tienes 40 CU, prueba con 24 ([06](06-40-cu.md)) |
| Texturas que tardan o faltan | Memoria libre y lectura de disco durante el defecto, antes de culpar a la GPU |
| Pausas largas aisladas | Compilación de sombreadores la primera vez. Si se repiten en el mismo sitio, disco o CPU |
| Pantalla negra tras un rato | Diario del kernel: reinicio de GPU. Para el gobernador y repite |
| Cuelgues del sistema | No es el juego. Vuelve a [08-estabilidad.md](08-estabilidad.md) |

Dos lecciones de nuestras sesiones:

- Tuvimos un defecto de imagen con FPS estables y memoria libre de sobra. **Un defecto
  visual no siempre es falta de rendimiento**; no lo arregles bajando ajustes sin comprobarlo.
- Tuvimos una pausa de dos segundos con la GPU al 0 % de uso. **Una pausa con la GPU
  parada es una espera fuera de la GPU**: sombreadores, un hilo de CPU bloqueado o el disco.
  Para distinguirlos hay que registrar CPU, GPU y disco varias veces por segundo.

## Comprobación

El juego arranca, MangoHud muestra `radv` como controlador y la sesión no deja errores
nuevos en el diario del kernel (`./scripts/bc250-doctor.sh`, comprobación `diario`).
