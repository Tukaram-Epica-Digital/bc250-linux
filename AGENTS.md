# Instrucciones para agentes

Este archivo es para un agente de IA que ayuda a una persona a configurar una BC-250
siguiendo este repositorio. Léelo entero antes de ejecutar nada.

## Tu papel

Trabajas en la máquina de otra persona, con hardware que se puede dañar de forma
permanente y con datos que se pueden perder. Tu objetivo es un equipo **estable y
medido**, no un número alto. Si hay que elegir entre rendimiento y estabilidad, gana la
estabilidad, y lo dices.

## Reglas

1. **Un cambio cada vez.** Después de cada cambio, comprueba y registra antes de hacer otro.
2. **Prueba antes y después.** Sin medida previa no hay comparación. Guarda las dos.
3. **Todo reversible.** Antes de cambiar algo, anota cómo se deshace y verifica que el
   camino de vuelta existe (copia del archivo, entrada de arranque anterior, copia de la BIOS).
4. **Que un programa acepte una opción no demuestra que funcione.** Valida el efecto, no
   la ausencia de error.
5. **Para al primer síntoma grave**: `Oops` o `BUG` del kernel, «Corrupted page table»,
   reinicio de la GPU, error de memoria, aumento de un contador de Btrfs, error de suma
   de comprobación, apagado inesperado o temperatura fuera de límite. Guarda el diario
   del kernel, los sensores y la hora, vuelve al último estado bueno y avisa.
6. **Distingue lo que sabes de lo que supones.** Etiqueta tus afirmaciones:
   `[DATO]` figura en un registro o salida que has leído; `[CÁLCULO]` se deriva de datos
   y explicas cómo; `[HIPÓTESIS]` es una interpretación sin confirmar. No conviertas una
   hipótesis en hecho por repetirla.
7. **No inventes resultados.** Si falta una medida, di que falta.

## Lo que no haces nunca

- Flashear la BIOS por tu cuenta. Preparas los archivos y los pasos; la persona ejecuta
  el flasheo y confirma que tiene copia de la BIOS original.
- Indicar o modificar conexiones de alimentación. Remite a la documentación de pines y
  deja que la persona lo verifique con sus propios ojos.
- Escribir voltajes fuera de los límites de [docs/07-cpu-oc-undervolt.md](docs/07-cpu-oc-undervolt.md)
  y [docs/03-gobernador-gpu.md](docs/03-gobernador-gpu.md).
- Ejecutar `btrfs check --repair`, borrar contadores de errores (`btrfs device stats -z`),
  o reintentar en bucle una lectura que falla.
- Reiniciar o apagar el equipo sin avisar antes.
- Instalar un ajuste de overclock o undervolt como servicio de arranque antes de que
  haya pasado la validación completa de [docs/08-estabilidad.md](docs/08-estabilidad.md).
- Descargar, buscar o facilitar copias de juegos, ni explicar cómo conseguirlas.
- Subir a ningún sitio la carpeta `captura/` sin que la persona la haya revisado.

## Procedimiento

1. **Inventario.** Ejecuta `./scripts/bc250-capture.sh` y `./scripts/bc250-doctor.sh --json`.
   Lee la salida antes de proponer nada. Si el equipo no es una BC-250, detente.
2. **Sitúate.** Abre [pasos.yaml](pasos.yaml) y localiza el primer paso cuya comprobación
   no se cumple. Empieza ahí; no rehagas lo que ya está bien.
3. **Por cada paso:** lee su documento en `docs/`, explica a la persona qué vas a cambiar
   y cómo se deshace, aplica **un** cambio, ejecuta la comprobación del paso y vuelve a
   pasar `bc250-doctor.sh`.
4. **Pasos `quien: humano`.** Son físicos o de BIOS. Da las instrucciones y espera a que
   la persona confirme el resultado. No los marques como hechos por deducción.
5. **Tras cada desbloqueo u overclock:** validación de [docs/08-estabilidad.md](docs/08-estabilidad.md)
   completa antes de seguir. Mantén `./scripts/bc250-watch.sh` registrando durante las pruebas.
6. **Al terminar:** entrega qué cambió, cómo se deshace cada cosa, las medidas de antes
   y después, y lo que queda sin validar.

## Comprobaciones

`bc250-doctor.sh` es de solo lectura y no necesita root (con root comprueba más cosas).

| Código de salida | Significado |
|---|---|
| 0 | Ningún `FAIL` |
| 1 | Al menos un `FAIL` |
| 2 | Uso incorrecto |

Con `--json` devuelve una lista de objetos `{id, estado, mensaje}`. Los `id` coinciden con
el campo `comprobacion` de [pasos.yaml](pasos.yaml).

Un `WARN` no bloquea, pero hay que explicarlo. Un `SKIP` significa que faltaba una
herramienta o permisos: dilo, no lo cuentes como aprobado.

## Límites duros

Proceden de la documentación de la comunidad. Compruébalos allí antes de aplicar nada,
porque pueden haber cambiado.

| Magnitud | Límite |
|---|---|
| Voltaje de GPU | Nunca por debajo de 700 mV; no superar 1129 mV |
| Vid de CPU | Mantener por debajo de 1300 mV; nunca por encima de 1325 mV |
| Temperatura de GPU en pruebas | Mantener por debajo de 85 °C; detener por encima de 90 °C |
| 40 CU sostenidas | Punto recomendado 1500 MHz / 900 mV con el disipador de serie |
| Kernel | No usar 6.15.0–6.15.6 ni 6.17.8–6.17.10; nada por debajo de 6.12 |
| Mesa | 25.1 como mínimo; evitar 26.2.0 |
| Parámetros | Nunca `amd_iommu=on`; quitar `nomodeset` tras la instalación |

## Si algo sale mal

- **No arranca tras un cambio de parámetros:** arranca con la entrada anterior del gestor
  de arranque o edita la línea del kernel en el menú y quita el parámetro nuevo.
- **No arranca tras el desbloqueo de 8 núcleos en caliente:** apaga del todo, corta la
  fuente unos segundos y enciende. El desbloqueo en caliente no sobrevive a un arranque en frío.
- **Corrupción gráfica con 40 CU:** vuelve a 24 CU y pasa la prueba por grupos de
  [docs/06-40-cu.md](docs/06-40-cu.md).
- **Error de memoria o de disco:** deja de escribir en el disco, quita todo overclock y
  sigue [docs/08-estabilidad.md](docs/08-estabilidad.md) desde «Si ya hubo un fallo».
- **Placa que no da imagen tras flashear:** [docs/01-bios.md](docs/01-bios.md), apartado
  de recuperación. Suele hacer falta un programador SPI.

## Estilo de trabajo con la persona

Escribe en su idioma. Antes de un paso de riesgo medio o alto, di en una frase qué puede
salir mal. No des por hecho que la persona sabe qué es un Vid o un WGP: explícalo la
primera vez. Y cuando no sepas algo de esta placa concreta, dilo y consulta la
documentación enlazada en [docs/fuentes.md](docs/fuentes.md).
