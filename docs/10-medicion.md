# 10. Medición

**Riesgo: bajo.**

Un contador que marca 60 no dice si el juego va fluido. Lo que importa es cuánto tarda
**cada** fotograma. Esta página explica cómo medirlo de forma que dos medidas se puedan
comparar.

## Conceptos

- **Tiempo por fotograma** (*frametime*): milisegundos que tarda en salir un fotograma. A
  60 FPS, cada uno dispone de 1000 / 60 = 16,67 ms.
- **Tirón**: un fotograma que tarda mucho más que sus vecinos. Una pausa de 100 ms a
  60 FPS son seis fotogramas que no llegan.
- **FPS medios**: `1000 × N / suma de los tiempos en ms`, con N el número de fotogramas.
- **P99 del tiempo por fotograma**: se ordenan los tiempos de menor a mayor y se toma el
  que ocupa la posición `0,99 × N` redondeada hacia arriba. El 99 % de los fotogramas
  tardó eso o menos. No es lo mismo que el «1 % low» que muestran algunos programas; no
  los mezcles.
- **Pausa máxima**: el fotograma más lento de la pasada.

Una media alta con un P99 malo se siente peor que una media más baja y regular.

## Registrar con MangoHud

Copia [config/MangoHud.conf](../config/MangoHud.conf) a `~/.config/MangoHud/MangoHud.conf`.
Con esa configuración, `Mayús izq. + F2` inicia y detiene el registro, y el CSV queda en
la carpeta indicada en `output_folder`.

**Hace falta una fila por fotograma.** Un registro que guarda una muestra cada cierto
tiempo no permite reconstruir la cadencia real: sirve para ver tendencias y no para
calcular P99 ni pausas. El script de análisis lo detecta y avisa.

## Analizar

```bash
./scripts/frametime-stats.py registro.csv
```

Devuelve fotogramas, duración, FPS medios, P99, pausa máxima y cuántos fotogramas pasaron
de 33,3 ms y de 100 ms. Con `--json` lo da en formato para máquina.

Para comparar dos pasadas en una gráfica, expórtalas al formato normalizado:

```bash
./scripts/frametime-stats.py antes.csv   --exportar comparativa.csv --pasada A
./scripts/frametime-stats.py despues.csv --exportar comparativa.csv --pasada B --anadir
```

### Formato normalizado

UTF-8, separado por comas, punto decimal y esta cabecera exacta:

```csv
pasada,t_ms,frametime_ms
```

- `pasada`: `A` o `B`.
- `t_ms`: instante del fotograma en milisegundos, estrictamente creciente dentro de cada
  pasada. El cero debe ser **el mismo gesto** en las dos (por ejemplo, el inicio de un
  giro de cámara). Se puede desplazar con `--t0`.
- `frametime_ms`: duración de ese fotograma, positiva.

## Protocolo para comparar dos configuraciones

1. **Una sola variable** entre A y B. Si cambias CU y frecuencia a la vez, no sabrás cuál
   de las dos fue.
2. **Comprueba que A y B son de verdad distintas.** Antes de cada pasada, verifica el
   estado con `bc250-doctor.sh`. A nosotros nos pasó: una comparación «24 contra 40 CU»
   en la que las dos pasadas terminaron con 40 activas.
3. **Mismo recorrido**, misma escena, misma hora del día en el juego y mismos ajustes.
4. **Tres pasadas por configuración, alternadas** (A, B, A, B, A, B). Así la deriva de
   temperatura no favorece a ninguna.
5. **La primera pasada tras arrancar, aparte.** Incluye compilación de sombreadores y
   cargas en frío.
6. **Movimiento real**: al menos 60 segundos desplazándose y girando la cámara. Un
   personaje quieto mirando una pared no mide nada.
7. **Sin limitador de FPS** y sin generación de fotogramas durante la medida.
8. **Vigila la temperatura.** Si una pasada se corta o el equipo reduce frecuencia por
   calor, no es comparable.

## Qué apuntar en cada pasada

Fecha y hora, kernel, versión de Mesa, número de CU y de núcleos, frecuencia máxima del
gobernador, resolución interna y de salida, escalado, ajustes gráficos, estado del
trazado de rayos y de la generación de fotogramas, temperatura máxima de CPU y GPU, y de
dónde sale cada cifra de potencia.

**No mezcles vatios de enchufe con potencia de la GPU.** Lo que da el sensor de la GPU es
solo una parte del consumo del equipo.

## Qué entregar

Para cada configuración: FPS medios, P99, pausa máxima, temperatura máxima y una captura
de la misma escena. La captura importa: **una cifra alta de FPS no valida la imagen**. Si
el juego va rápido porque no está dibujando parte de la escena, el número no significa nada.

## Errores habituales

- Deducir caídas del juego a partir de los fotogramas que perdió el programa de captura
  de vídeo. Son cosas distintas.
- Usar la media de un registro muestreado cada segundo como si fuese por fotograma.
- Comparar contra otra máquina con distinta escena, ajustes o versión del juego y
  declarar un ganador. Si las condiciones no son equivalentes, se cuenta la experiencia
  y no se da veredicto.
- Presentar el aumento del número de CU como si fuese aumento de FPS.
