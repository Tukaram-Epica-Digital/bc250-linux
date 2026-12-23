# 7. Overclock y undervolt

**Riesgo: alto.** Es el único paso de esta guía que a nosotros nos costó datos. Es
opcional y va el último.

**Requisitos:** todo lo anterior funcionando y validado a valores de fábrica, incluidos
los 8 núcleos y las 40 CU si los usas.

## Lo que nos pasó

Contamos esto primero porque es la razón de cómo está escrito el resto.

Dejamos una noche a un asistente buscando el mejor punto de la CPU. Se quedó con
**3700 MHz y una escala de curva de voltaje de −17**, instalado como servicio de arranque.
Con ese ajuste activo, y en las horas siguientes, registramos:

- **Un error de memoria transitorio.** En una prueba de comparación, un byte que debía
  valer 255 se leyó como 243: dos bits vecinos cambiados, una sola vez. Después volvió a
  leerse bien.
- **Un fallo del kernel**: «Corrupted page table» y «Oops: Bad pagetable», con pantalla
  en negro.
- **Un archivo corrupto en disco.** Btrfs empezó a rechazar siempre el mismo bloque de un
  mismo archivo por suma de comprobación incorrecta. El SSD no reportaba ningún error.
- **Un apagado inseguro** más en el contador del SSD, sin causa identificada.
- Aparte, un fallo de inicialización de la GPU (error −110) cuya relación con lo anterior
  no está establecida.

Nuestra **hipótesis**, sin confirmar: el ajuste dejó el equipo al borde de la
inestabilidad. Un fallo de dos bits que aparece una vez y desaparece encaja mejor con
inestabilidad eléctrica o térmica que con una memoria rota. Y un archivo que se escribe
mientras la memoria falla queda mal en disco para siempre, aunque el disco esté sano.

Lo que cambiamos a raíz de aquello:

- El ajuste de CPU **no se instala como servicio** hasta pasar la validación completa.
- La validación incluye **prueba de memoria fuera del sistema**, no solo carga de CPU.
- Una búsqueda automática de «punto dulce» encuentra el punto donde la prueba deja de
  fallar. Eso no es lo mismo que estable. Hay que dejar margen.

## GPU

Se hace desde el gobernador ([03-gobernador-gpu.md](03-gobernador-gpu.md)), subiendo el
máximo del rango.

Puntos de partida de la comunidad:

| Frecuencia | Voltaje | Refrigeración |
|---|---|---|
| 2000 MHz | 1000 mV | Punto de partida seguro |
| 2100–2175 MHz | 1025–1050 mV | Aire |
| 2230 MHz | 1060 mV | Aire, conservador |
| 2300 MHz | 1075 mV | Buen aire |

Límites: **nunca menos de 700 mV, no superar 1129 mV**. Mantén la GPU por debajo de
85 °C y detén la prueba si pasa de 90 °C.

Con **40 CU** el margen es menor: más CU activas, más consumo y más calor a la misma
frecuencia. Valida cada frecuencia de nuevo con las 40 activas. El punto recomendado con
40 CU y disipador de serie sigue siendo 1500 MHz.

Para probar un punto sin dejarlo fijo (se pierde al reiniciar):

```bash
echo "vc 0 2000 1000" | sudo tee /sys/class/drm/card0/device/pp_od_clk_voltage
echo "c"              | sudo tee /sys/class/drm/card0/device/pp_od_clk_voltage
```

Para el gobernador antes de hacerlo.

## CPU

Herramienta: `bc250_smu_oc` de bc250-collective ([fuentes](fuentes.md)). Necesita el
paquete `stress`.

```bash
sudo systemctl stop cyan-skillfish-governor-smu
bc250-detect --frequency <MHz> --vid <mV> --keep
sudo systemctl start cyan-skillfish-governor-smu
```

El ejemplo de la documentación usa `--frequency 4000 --vid 1275`. Lee el README de la
herramienta antes de elegir valores y empieza por un objetivo modesto: nuestro problema
apareció a 3700 MHz.

`--keep` guarda el resultado en `overclock.conf` en la carpeta actual. `bc250-apply` no
hace nada sin `--apply` o `--install`.

Límites de la herramienta: 3500 a 4500 MHz, Vid de 950 a 1325 mV, escala de curva de
−50 a 0.

**Avisos, por orden de gravedad:**

1. **Subir frecuencia sin controlar el voltaje puede destruir la placa.** Uno de los
   autores de la herramienta cuenta que inutilizó una BC-250 así. El Vid no debe pasar
   nunca de 1,325 V; mantente por debajo de 1300 mV.
2. **No esperes mucho.** La frecuencia de CPU alcanzable depende sobre todo de la
   temperatura, y el margen sobre los 3,5 GHz de serie es pequeño.
3. **Con 8 núcleos hay que empezar de cero.** Un ajuste validado con 6 no vale con 8.

## Cómo hacerlo con margen

1. **Un cambio cada vez.** Primero frecuencia a voltaje de fábrica, o primero voltaje a
   frecuencia de fábrica. Nunca los dos a la vez.
2. **Aplica sin instalar** (`--apply`). Si el equipo se cuelga, al reiniciar vuelve a
   valores de fábrica.
3. **Valida** con [08-estabilidad.md](08-estabilidad.md) completo, incluida la prueba de
   memoria fuera del sistema.
4. **Retrocede un escalón** desde el último punto que pasó. Si la búsqueda dice que −17
   aguanta, quédate en −12 o −10.
5. **Usa el equipo unos días** así antes de instalarlo como servicio.
6. **Guarda qué valores tienes** y cómo se quitan.

## Deshacer

- GPU: devuelve el máximo del gobernador a 1500 MHz y reinicia el servicio.
- CPU, si lo instalaste:

  ```bash
  sudo systemctl disable --now bc250-smu-oc
  ```

  y reinicia. La opción `--uninstall` de la herramienta no desactiva el servicio por sí sola.

## Comprobación

No hay una comprobación automática que diga «tu overclock es estable». Lo que hay es
[08-estabilidad.md](08-estabilidad.md) y tiempo de uso sin errores.
`./scripts/bc250-doctor.sh` avisa si encuentra errores en el diario del kernel o en los
contadores de Btrfs (`diario`, `btrfs`).
