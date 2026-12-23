# 0. Hardware, alimentación y refrigeración

**Riesgo: alto.** Un error con los pines de 12 V puede quemar la placa. Esta página
describe qué hace falta y qué montamos nosotros. **No es una guía de cableado**: para los
pines, usa la documentación de la comunidad y compruébalos tú mismo con la placa delante.

## La placa

| | De serie | Con desbloqueo |
|---|---|---|
| CPU | Zen 2, 6 núcleos / 12 hilos, en torno a 3,5 GHz | 8 núcleos / 16 hilos |
| GPU | RDNA 2, 24 CU, fija a 1500 MHz sin gobernador | Hasta 40 CU, según el chip |
| Memoria | 16 GB GDDR6 compartidos entre CPU y GPU | Igual |
| Almacenamiento | 1 × M.2 2280, NVMe por PCIe 2.0 ×2 (unos 1 GB/s) | Igual |
| Vídeo | 1 × DisplayPort | Igual |
| USB y red | 2 × USB 3.0, 2 × USB 2.0, Ethernet Gigabit | Igual |
| Alimentación | 12 V por conector PCIe de 8 pines (J1000) | Igual |
| Consumo | TDP de 220 W; hasta unos 235 W a plena carga de serie | Más con overclock |

Como referencia, la GPU de una PS5 original tiene 36 CU. El número de CU no predice por sí
solo el rendimiento de dos sistemas distintos.

Cosas que conviene saber antes de comprar:

- **No trae** almacenamiento, fuente, caja ni soportes para ventiladores.
- **No tiene conector para botón de encendido.** Arranca sola al recibir 12 V, o hay que
  soldar un botón al de la placa o usar un adaptador de la comunidad.
- **La codificación y decodificación de vídeo por hardware no funciona** (falta el firmware).
- **No uses adaptadores de DisplayPort a HDMI** para entrar en la BIOS: suele dar pantalla negra.
- La memoria GDDR6 se calienta mucho. La refrigeración no es opcional.

## Alimentación

Lo que dice la documentación de la comunidad:

- Fuente con **al menos 300 W en la línea de 12 V** (20 A o más). Una de 180 W no sirve
  y una de 220 W va justa.
- Cable de **16 AWG como mínimo**. Hay casos de cables de 18 AWG derretidos.
- **Nada de adaptadores** SATA a PCIe ni Molex a PCIe, ni conectores de 6 pines.
- La placa tiene además dos entradas auxiliares (J2000 y J2001) con una asignación de
  pines **distinta** a la del conector PCIe.

Consumos medidos por la comunidad, como orden de magnitud:

| Situación | Potencia |
|---|---|
| Reposo sin gobernador (GPU fija a 1500 MHz) | 85–105 W |
| Reposo con gobernador | 65–85 W |
| Juego medio | 120–150 W |
| Juego exigente | 160–200 W |
| Carga máxima de serie | unos 235 W |
| 40 CU sostenidas a 2 GHz | 220–230 W |
| Prueba de estrés con overclock a 2230 MHz | unos 320 W |

**Nuestra unidad:** fuente ATX de 550 W y las entradas auxiliares cableadas además de la
principal. No hemos medido el consumo en el enchufe, así que no afirmamos que ese cableado
extra aporte nada medible. Ver [nuestra-unidad.md](nuestra-unidad.md).

Antes de dar corriente por primera vez: comprueba la polaridad del conector de 8 pines con
la página de pines de la comunidad ([fuentes](fuentes.md)). Invertirla daña la placa de
forma permanente.

## Almacenamiento

Cualquier NVMe M.2 2280 sirve. La ranura limita a unos 1 GB/s, así que un disco caro de
última generación no se aprovecha.

Si el disco viene de otro equipo con particiones de Windows, la placa puede no arrancar.
Bórralo antes desde otro ordenador.

## Refrigeración

El disipador de serie está pensado para ir dentro de un chasis de servidor con mucho
caudal de aire. Fuera de él hace falta ventilación forzada. Con 40 CU, más: la comunidad
ha medido 96–107 °C en la GPU con el disipador de serie y carga sostenida a 2 GHz.

Lo que hicimos en nuestra unidad:

1. **Pasta térmica nueva** en el chip.
2. **Masilla térmica** (tipo «putty») en las holguras de memorias y reguladores de
   tensión. No en el chip.
3. **Ventilador de 120 mm de alta presión** apoyado sobre el disipador, tras abrir hueco
   entre las aletas para que el aire las atraviese.
4. **Dos ventiladores más** para mover aire dentro de la caja.
5. **Caja impresa en 3D**, con los USB llevados al frontal y un botón de encendido.

La placa tiene dos conectores PWM de 4 pines para ventiladores. Cómo controlarlos está en
[04-sensores-ventiladores.md](04-sensores-ventiladores.md).

## Comprobación

Este paso es físico: lo valida una persona.

- [ ] Polaridad del conector de 8 pines verificada contra la documentación de pines.
- [ ] Fuente con 300 W o más en 12 V y cable de 16 AWG o más grueso.
- [ ] Todos los ventiladores giran al encender.
- [ ] La placa da imagen por DisplayPort directo.
