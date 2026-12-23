# BC-250 en Linux: de placa de minería a máquina de juegos

Guía reproducible para montar una **ASRock / AMD BC-250** con Linux, desbloquear los
8 núcleos y las 40 unidades de cómputo (CU) de la GPU y dejarla estable para jugar.
Está escrita para que la siga una persona o un agente de IA paso a paso.

> **Qué hay aquí:** hardware, BIOS, sistema, parámetros, comprobaciones y método de medición.
> **Qué no hay:** juegos, archivos de juegos, ni instrucciones para conseguirlos. La guía
> sirve para cualquier título que ya tengas y que funcione en Linux (nativo o con Proton).

## Antes de empezar

- **Es un proyecto, no un producto.** Cada placa sale distinta: unas aguantan las 40 CU,
  otras 32 o 36, y otras solo las 24 de serie. Lo mismo con la frecuencia y el voltaje.
- **Hay pasos que pueden estropear la placa**: flashear la BIOS sin copia, equivocarse con
  los pines de alimentación, o subir frecuencia sin controlar el voltaje. Cada documento
  marca su riesgo.
- **Nosotros también rompimos cosas.** Un ajuste de CPU demasiado agresivo coincidió con
  errores de memoria, un fallo del kernel y un archivo corrupto en disco. Está contado en
  [docs/07-cpu-oc-undervolt.md](docs/07-cpu-oc-undervolt.md) para que no lo repitas.
- Las versiones citadas (kernel, Mesa, herramientas) son las de **diciembre de 2026**.
  La documentación de la comunidad enlazada en [docs/fuentes.md](docs/fuentes.md) manda
  sobre esta guía si algo ha cambiado.

## La máquina de referencia

| Pieza | Nuestra unidad |
|---|---|
| Placa | ASRock BC-250 (APU AMD «Cyan Skillfish», Zen 2 + RDNA 2, 16 GB GDDR6 compartidos) |
| De serie | 6 núcleos / 12 hilos, 24 CU, GPU fija a 1500 MHz |
| BIOS | Modificada, basada en la P3.00, con los 8 núcleos desbloqueados desde el arranque |
| Tras el desbloqueo | 8 núcleos / 16 hilos, 40 CU (4 grupos de 10) |
| Sistema | CachyOS con kernel `cachyos-bc250` (serie 7.3) |
| Almacenamiento | NVMe de 1 TB (la ranura M.2 es PCIe 2.0 ×2, techo cercano a 1 GB/s) |
| Fuente | ATX de 550 W |
| Refrigeración | Ventilador industrial de 120 mm sobre el disipador, dos más en la caja, pasta nueva en el chip y masilla térmica en las holguras |

El detalle, con lo que está comprobado y lo que falta por documentar, está en
[docs/nuestra-unidad.md](docs/nuestra-unidad.md).

## Recorrido

Sigue el orden. Cada paso termina con una comprobación; no pases al siguiente si falla.

| # | Paso | Riesgo | Documento |
|---|---|---|---|
| 0 | Hardware, alimentación y refrigeración | Alto (eléctrico) | [00-hardware.md](docs/00-hardware.md) |
| 1 | BIOS modificada y ajustes | Alto (puede inutilizar la placa) | [01-bios.md](docs/01-bios.md) |
| 2 | Sistema: CachyOS, kernel, Mesa, memoria | Bajo | [02-sistema.md](docs/02-sistema.md) |
| 3 | Gobernador de la GPU | Bajo | [03-gobernador-gpu.md](docs/03-gobernador-gpu.md) |
| 4 | Sensores y ventiladores | Bajo | [04-sensores-ventiladores.md](docs/04-sensores-ventiladores.md) |
| 5 | **Línea base de estabilidad** (antes de desbloquear nada) | Bajo | [08-estabilidad.md](docs/08-estabilidad.md) |
| 6 | Desbloqueo de 8 núcleos | Medio | [05-8-nucleos.md](docs/05-8-nucleos.md) |
| 7 | Desbloqueo de 40 CU | Medio | [06-40-cu.md](docs/06-40-cu.md) |
| 8 | Overclock y undervolt (opcional, lo último) | Alto | [07-cpu-oc-undervolt.md](docs/07-cpu-oc-undervolt.md) |
| 9 | Jugar y medir | Bajo | [09-juegos.md](docs/09-juegos.md), [10-medicion.md](docs/10-medicion.md) |

Después de cada cambio de los pasos 6 a 8 se repite el paso 5. Es la parte aburrida y la
que evita perder datos.

## Comprobación rápida

Con el sistema ya instalado, desde la carpeta del repositorio:

```bash
./scripts/bc250-doctor.sh
```

No cambia nada en el equipo. Revisa kernel, Mesa, núcleos, CU, gobernador, sensores,
temperaturas, errores del kernel y contadores de Btrfs, y devuelve una línea por
comprobación (`PASS`, `WARN`, `FAIL` o `SKIP`). Para exigir el estado desbloqueado:

```bash
./scripts/bc250-doctor.sh --expect-cores 8 --expect-cu 40
```

## Contenido del repositorio

```
README.md            Esta página
AGENTS.md            Reglas y procedimiento para agentes de IA
pasos.yaml           Los mismos pasos en formato legible por máquina
docs/                Un documento por paso, más el estado de nuestra unidad y las fuentes
config/              Archivos de configuración de ejemplo, comentados
scripts/
  bc250-doctor.sh    Comprobación de solo lectura del estado del equipo
  bc250-capture.sh   Vuelca la configuración real de una BC-250 a una carpeta, sin datos personales
  bc250-watch.sh     Registra temperaturas, frecuencias y errores mientras pruebas
  frametime-stats.py Calcula FPS medios, P99 y pausa máxima a partir de un registro por fotograma
tests/run.sh         Pruebas de los scripts con un sistema simulado (no necesita una BC-250)
```

## Estado de esta guía

- Los **scripts** están probados con un sistema simulado (`./tests/run.sh`). Todavía no se
  han ejecutado en la BC-250 real: la primera pasada allí puede descubrir diferencias.
- Los **pasos** proceden de la documentación de la comunidad y de los registros de nuestra
  unidad. Lo que falta por documentar de nuestra máquina (qué BIOS exacta, línea del
  kernel, configuración del gobernador) está marcado como pendiente en
  [docs/nuestra-unidad.md](docs/nuestra-unidad.md) y se completa con
  `./scripts/bc250-capture.sh`.

## Si usas un agente de IA

Dale este repositorio y pídele que lea [AGENTS.md](AGENTS.md) antes de tocar nada. Ahí
están las reglas que nos habría gustado tener desde el primer día: un cambio cada vez,
prueba antes y después, todo reversible y parar al primer error de memoria, del kernel
o del disco.

## Créditos

Casi todo lo que hace posible esta máquina es trabajo de la comunidad de la BC-250:
la documentación, la BIOS modificada, los gobernadores, el desbloqueo de núcleos y de CU
y el kernel adaptado. Los proyectos y sus autores están en [docs/fuentes.md](docs/fuentes.md).
Este repositorio solo ordena ese trabajo, añade lo que aprendimos con nuestra unidad y
aporta scripts de comprobación.

## Licencia

Scripts y configuración bajo licencia MIT. Ver [LICENSE](LICENSE).
