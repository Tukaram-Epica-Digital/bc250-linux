# Nuestra unidad

Estado de la BC-250 con la que se ha escrito esta guía. Cada dato lleva su procedencia,
para que nadie tome por comprobado lo que solo está contado.

- **Registrado**: figura en registros o salidas de la máquina.
- **Declarado**: lo sabemos por quien la montó; no hay registro que lo acredite.
- **Deducido**: se infiere de un dato registrado. Puede estar mal.
- **Pendiente**: no lo tenemos. Hay que capturarlo de la máquina.

Última revisión de los registros: 18 de diciembre de 2026.

## Hardware

| Elemento | Valor | Procedencia |
|---|---|---|
| Placa | ASRock BC-250, comprada de segunda mano en agosto de 2026 | Declarado |
| Fuente | ATX de 550 W | Declarado |
| Alimentación | Entrada principal de 8 pines y entradas auxiliares cableadas | Declarado |
| Consumo en el enchufe | Sin medir | Pendiente |
| Almacenamiento | NVMe de 1 TB, PCIe 3.0 (la ranura lo limita a PCIe 2.0 ×2) | Declarado |
| Sistema de archivos | Btrfs, datos en perfil `single` | Registrado |
| Ventilador del disipador | 120 mm, alta presión, hasta 3000 rpm; modelo exacto sin confirmar | Declarado |
| Ventiladores de caja | Dos de 120 mm | Declarado |
| Disipador | Aletas abiertas en el centro para alojar el ventilador | Declarado |
| Material térmico del chip | Renovado; hay dos versiones sobre cuál se usó | Pendiente |
| Material en holguras | Masilla térmica | Declarado |
| Caja | Impresa en 3D, USB al frontal, botón de encendido | Declarado |
| Diseño de la caja | Enlace y licencia del modelo | Pendiente |

## Firmware y sistema

| Elemento | Valor | Procedencia |
|---|---|---|
| BIOS | Modificada, basada en la P3.00, con desbloqueo de 8 núcleos integrado | Declarado |
| Variante exacta y suma de la BIOS | Una de las dos de [05-8-nucleos.md](05-8-nucleos.md#método-alternativo-por-bios). La más probable es el menú de firmware de Forbidden-Darkness; se confirma mirando el menú `Advanced` de la BIOS | Pendiente |
| Ajustes de BIOS aplicados | | Pendiente |
| Distribución | CachyOS | Registrado |
| Kernel | `7.3.4-1.425-cachyos-bc250` | Registrado |
| Origen del kernel | Variante de CachyOS adaptada a la BC-250 | Deducido del nombre |
| Versión de Mesa | | Pendiente |
| Gestor de arranque y línea del kernel | | Pendiente |
| Archivos de `/etc/modprobe.d` | | Pendiente |

## CPU

| Elemento | Valor | Procedencia |
|---|---|---|
| Núcleos e hilos visibles | 8 y 16 | Registrado |
| Método de desbloqueo de núcleos | Por BIOS: los 8 núcleos están activos en cada arranque, también en frío | Declarado |
| Ajuste probado | 3700 MHz, escala de curva −17, como servicio de arranque | Registrado |
| Herramienta del ajuste | `bc250_smu_oc` | Deducido: los parámetros coinciden con los suyos |
| Estado del ajuste | Asociado a inestabilidad; el servicio no se ejecutó en el arranque del día siguiente | Registrado |
| Ajuste de CPU vigente | | Pendiente |

## GPU

| Elemento | Valor | Procedencia |
|---|---|---|
| CU activas | 40, en 4 grupos de 10, vistas por `amdgpu` y por KFD desde el arranque | Registrado |
| Antes | El arranque enumeraba 24 y un gestor en caliente activaba 40 después | Registrado |
| Gestor en caliente | Enmascarado e inactivo | Registrado |
| Método actual | Parámetros de arranque del kernel adaptado | Deducido |
| Máscara por grupo | | Pendiente |
| CWSR (guardado de contexto de cómputo) | Desactivado (0) | Registrado |
| Gobernador y su configuración | | Pendiente |
| Frecuencia y voltaje máximos | | Pendiente |
| Prueba por grupos de las 40 CU | | Pendiente |

## Medidas que tenemos

**Cómputo sintético con Vulkan**, 480 grupos de trabajo, limitando las CU con una máscara:

| Tamaño | Máscara `0x3f` | Máscara `0xff` | Sin máscara |
|---|---|---|---|
| 64 KiB | 11,040 ms | 9,230 ms | 5,620 ms |
| 32 KiB | 6,135 ms | 5,120 ms | 3,155 ms |

Sin máscara, el tiempo baja un 39 % frente a `0xff` con 64 KiB (5,62 / 9,23) y un 38 % con
32 KiB. Las CU adicionales trabajan en cómputo. No tenemos el método completo de esta
prueba publicado aquí, así que tómalo como indicio y no como referencia.

**Temperatura:** una sesión de juego a 60 FPS se detuvo al llegar la GPU a 81 °C.

**Lo que no tenemos:** ninguna comparación válida de 24 contra 40 CU en un juego, ningún
registro por fotograma publicable y ninguna medida de consumo. La pregunta «¿cuántos FPS
más dan las 40 CU?» sigue sin respuesta medida en esta unidad.

## Incidencias

Detalladas en [07-cpu-oc-undervolt.md](07-cpu-oc-undervolt.md).

| Hecho | Estado |
|---|---|
| Error de memoria transitorio (dos bits vecinos, una vez) | Registrado. Causa sin confirmar |
| Fallo del kernel por tabla de páginas corrupta | Registrado. Causa sin confirmar |
| Fallo −110 al inicializar la GPU | Registrado. Sin relación establecida con lo demás |
| Cuatro avisos de suma incorrecta en Btrfs, mismo bloque de un mismo archivo | Registrado |
| SSD sin errores de medio en SMART; un apagado inseguro más | Registrado |
| Prueba de memoria fuera del sistema a valores de fábrica | Pendiente |
| Comprobación completa del disco | Pendiente |

Hasta cerrar las dos últimas filas, esta unidad **no está validada como estable**.

## Cómo completar esta página

En la propia BC-250, desde la carpeta del repositorio:

```bash
./scripts/bc250-capture.sh
```

Genera una carpeta `captura/` con la configuración real (kernel, parámetros, módulos,
servicios, gobernador, versiones) y sustituye el nombre de usuario, el del equipo,
números de serie e identificadores. **Revísala antes de publicarla.** Con esa captura se
rellenan las filas pendientes y se añaden a `config/` los archivos reales.
