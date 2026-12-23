# 4. Sensores y ventiladores

**Riesgo: bajo.**

Sin sensores no sabes si la placa se está cociendo, y sin esa información no tiene sentido
desbloquear ni subir nada. Este paso va antes que cualquier ajuste de rendimiento.

## Lectura de sensores

El chip de sensores de la placa es un Nuvoton NCT6686D. El módulo del kernel no lo
reconoce solo; hay que forzarlo.

```bash
sudo pacman -S --needed lm_sensors
echo 'options nct6683 force=true' | sudo tee /etc/modprobe.d/sensors.conf
echo 'nct6683'                    | sudo tee /etc/modules-load.d/99-sensors.conf
sudo modprobe nct6683 force=true
sensors
```

Los mismos archivos están en [config/](../config/).

Sin instalar nada también se puede leer la GPU directamente:

```bash
cat /sys/class/drm/card*/device/hwmon/hwmon*/temp1_input      # milésimas de grado
cat /sys/class/drm/card*/device/hwmon/hwmon*/power1_average   # microvatios
```

La temperatura de CPU aparece como `Tctl` en el sensor `k10temp`.

## Control de ventiladores

El módulo `nct6683` solo lee. Para **controlar** las revoluciones hace falta `nct6687`,
que se compila aparte:

```bash
git clone https://github.com/Fred78290/nct6687d.git
cd nct6687d && make && sudo make install
```

Después, en `/etc/modprobe.d/sensors.conf`:

```
blacklist nct6683
options nct6687 force=true
```

y `nct6687` en `/etc/modules-load.d/99-sensors.conf`. Regenera la imagen de arranque
(`sudo mkinitcpio -P`) y reinicia.

Dos cosas a tener en cuenta:

- **Hay que recompilarlo tras cada actualización del kernel.**
- Los valores de PWM se pierden al reiniciar. Para fijar una curva usa CoolerControl:
  dispositivo `nct6686`, curva sobre `pwm2` y `Tctl` de `k10temp` como temperatura de
  referencia. No lo combines con el modo de ventilador personalizado de la BIOS.

Si no quieres mantener un módulo externo, una alternativa sencilla es dejar los
ventiladores a velocidad fija alta. Hace más ruido y no falla.

## Monitorización mientras juegas

```bash
sudo pacman -S --needed mangohud nvtop
```

MangoHud muestra en pantalla FPS, tiempo por fotograma, carga y temperaturas. Hay una
configuración de ejemplo en [config/MangoHud.conf](../config/MangoHud.conf) y el método de
medición está en [10-medicion.md](10-medicion.md).

Para dejar un registro durante una prueba larga:

```bash
./scripts/bc250-watch.sh registro.csv
```

Escribe cada pocos segundos temperaturas, frecuencia de GPU y potencia, y avisa si aparece
un error nuevo en el diario del kernel.

## Temperaturas de referencia

| | Mantener por debajo de | Parar por encima de |
|---|---|---|
| GPU | 85 °C | 90 °C |
| CPU (`Tctl`) | 85 °C | 95 °C |

Los límites de GPU son los de la documentación de la comunidad. Los de CPU son nuestro
criterio prudente: el chip corta a 100 °C. En nuestra unidad detuvimos una sesión al
llegar la GPU a 81 °C.

## Comprobación

`./scripts/bc250-doctor.sh` debe dar `PASS` en `sensores` y `temperatura`.
