# 1. BIOS modificada y ajustes

**Riesgo: alto.** La placa no tiene recuperación automática. Si se corta la luz durante la
escritura, queda inutilizada hasta reprogramar el chip con un programador SPI.

**Este paso lo ejecuta una persona.** Un agente puede preparar los archivos y explicar los
pasos, pero no flashea.

## Por qué hace falta

La BIOS de serie no enseña los menús necesarios. Con la BIOS modificada se puede:

- Forzar la gráfica integrada y fijar cuánta memoria se reserva para vídeo.
- Desactivar el IOMMU, que en esta placa provoca cuelgues y fallos de imagen.

Sin esos ajustes, Linux se cuelga al arrancar o va sin aceleración.

## Qué BIOS

La documentación de la comunidad recomienda la **P3.00 con menú de chipset**
(`BC250_3.00_CHIPSETMENU.ROM`), publicada en el repositorio de TuxThePenguin0
([fuentes](fuentes.md)). Comprueba la suma SHA-256 del archivo contra la que publica la
documentación antes de usarlo.

Existen otras variantes: dos que activan los 8 núcleos en cada arranque y otra que abre
todos los menús ocultos. Reescriben más partes del chip y tienen más riesgo. Para esta
guía no hacen falta: los 8 núcleos se pueden activar desde Linux sin tocar la BIOS. Las
dos opciones están comparadas en [05-8-nucleos.md](05-8-nucleos.md).

**No uses** herramientas genéricas para abrir menús ocultos de AMD (tipo Smokeless UMAF).
La documentación avisa de que pueden causar daños permanentes en esta placa.

> **Nuestra unidad** no siguió la recomendación de arriba: lleva una BIOS basada en la
> P3.00 que **desbloquea los 8 núcleos en cada arranque**. Funciona, pero es el camino de
> más riesgo, porque reescribe más partes del chip. Las dos BIOS que lo hacen, cómo
> distinguirlas y cómo se desactiva el desbloqueo están en
> [05-8-nucleos.md](05-8-nucleos.md#método-alternativo-por-bios). No tenemos registrada
> cuál de las dos es ni su suma de comprobación. Ver [nuestra-unidad.md](nuestra-unidad.md).

## Antes de flashear

- [ ] **Copia de la BIOS actual**, leída dos veces y con las dos lecturas idénticas.
- [ ] Suma SHA-256 del archivo nuevo comprobada.
- [ ] Alimentación estable. Si puedes, un SAI.
- [ ] Todos los discos desconectados.
- [ ] Sabes cómo recuperar la placa si falla (apartado de recuperación) y, a ser posible,
      tienes un programador SPI a mano.

## Métodos

La documentación describe tres. Síguelos allí, paso a paso; aquí va solo el resumen para
elegir.

| Método | Qué necesita | Cuándo |
|---|---|---|
| USB con consola EFI | Memoria USB en FAT32 y el paquete de actualización de la comunidad | El habitual. Hay que esperar al menos 15 minutos aunque parezca colgado |
| Programador SPI externo | Programador de 3,3 V (CH347 recomendado) y `flashrom` | El más seguro: permite copia previa y recuperación. Único camino si la placa ya no arranca |
| `flashrom` desde Linux | Sistema ya funcionando, Secure Boot desactivado | Avanzado. Escritura por regiones y verificación antes de reiniciar |

Con el programador externo:

- Usa uno de **3,3 V**. Los CH341A de placa negra pueden sacar 5 V en las líneas de datos.
- El chip correcto es el de BIOS de 16 MB. Hay otro chip pequeño de 512 KB junto a él que
  **no** se toca.
- Desenchufa la fuente de la pared y pulsa el botón de encendido para descargar la placa
  antes de conectar nada.

## Después de flashear

1. Apaga y **borra la CMOS**: quita la pila CR2032 al menos 60 segundos, o usa el puente
   de borrado 20 segundos. Los ajustes pueden no aplicarse hasta hacerlo.
2. Entra en la BIOS con `Supr`.
3. Aplica estos ajustes:

| Menú | Opción | Valor |
|---|---|---|
| Chipset → GFX Configuration | Integrated Graphics Controller | `Forced` |
| Chipset → GFX Configuration | UMA Mode | `UMA_SPECIFIED` |
| Chipset → GFX Configuration | UMA Frame Buffer Size | `512MB` |
| Advanced → CPU Configuration | IOMMU | `Disabled` |

   Con 512 MB el sistema reparte la memoria entre CPU y GPU de forma dinámica, que es lo
   más flexible para jugar.

4. Guarda con `F10`.

**No toques lo que no conozcas.** Muchas opciones de los menús nuevos no están probadas, y
cambiar tiempos de memoria puede dejar la placa sin arrancar incluso tras borrar la CMOS.

## Recuperación

Por orden:

1. **Borrar la CMOS.** Resuelve la mayoría de los casos de pantalla negra tras cambiar ajustes.
2. **Volver a flashear por USB**, si la placa aún llega a la consola EFI.
3. **Programador SPI** con la copia que hiciste al principio.

## Comprobación

Con Linux ya instalado:

```bash
sudo dmidecode -t bios     # versión de la BIOS
free -h                    # memoria total visible para el sistema
lspci | grep VGA           # la gráfica integrada aparece
ls /sys/class/iommu        # debe estar vacío si el IOMMU está desactivado
```

`./scripts/bc250-doctor.sh` comprueba el IOMMU y el reparto de memoria (`iommu`, `memoria`).
