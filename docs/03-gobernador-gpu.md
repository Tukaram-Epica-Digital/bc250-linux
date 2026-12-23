# 3. Gobernador de la GPU

**Riesgo: bajo** con los valores por defecto. Medio si subes frecuencia o cambias voltajes.

## Por qué hace falta

De serie la GPU funciona siempre a 1500 MHz, haga falta o no. Un gobernador es un servicio
que sube y baja la frecuencia y el voltaje según la carga. Sin él la placa consume y se
calienta más en reposo y no puede pasar de 1500 MHz.

Es el primer ajuste que hay que instalar y **es requisito para el desbloqueo de 40 CU**.

## Cuál

**Cyan Skillfish Governor, variante SMU** (`cyan-skillfish-governor-smu`). Habla con el
firmware de gestión del chip, así que no necesita parchear el kernel.

El gobernador anterior (Oberon Governor) sigue apareciendo en guías antiguas. La
documentación actual lo considera superado.

## Instalación en CachyOS / Arch

```bash
yay -S cyan-skillfish-governor-smu
sudo systemctl enable --now cyan-skillfish-governor-smu.service
```

## Configuración

Archivo: `/etc/cyan-skillfish-governor-smu/config.toml`. Tras cambiarlo:

```bash
sudo systemctl restart cyan-skillfish-governor-smu
```

Valores por defecto del paquete:

| Ajuste | Valor |
|---|---|
| Rango de frecuencia | 1000 a 1850 MHz |
| Objetivo de carga | Sube por encima del 65 %, baja por debajo del 50 % |
| Límite térmico | Reduce a 85 °C, recupera a 75 °C |

Puntos de frecuencia y voltaje que trae el paquete:

| Frecuencia | Voltaje |
|---|---|
| 500 MHz | 700 mV |
| 1000 MHz | 800 mV |
| 1175 MHz | 850 mV |
| 1500 MHz | 900 mV |
| 1600 MHz | 910 mV |
| 1700 MHz | 920 mV |
| 1850 MHz | 930 mV |
| 2000 MHz | 960 mV |

Hay una copia comentada y conservadora en
[config/cyan-skillfish-governor-smu/config.toml](../config/cyan-skillfish-governor-smu/config.toml).
**Empieza con el máximo en 1500 MHz** hasta haber pasado la línea base de estabilidad, y
vuelve a 1500 MHz cuando actives las 40 CU.

## Límites

- **Nunca menos de 700 mV.** Por debajo, la GPU se queda bloqueada a 1500 MHz.
- **No superar 1129 mV.**
- Por encima de 2000 MHz depende de cada placa. Sube de 25 en 25 MHz y valida cada escalón
  ([08-estabilidad.md](08-estabilidad.md)).

## Advertencias

- **Para el gobernador antes de usar herramientas que hablan con el firmware** (desbloqueo
  de núcleos, ajuste de CPU). Comparten el mismo canal y se pisan:

  ```bash
  sudo systemctl stop cyan-skillfish-governor-smu
  ```

- Si un juego provoca un reinicio de la GPU con el gobernador en marcha, la pantalla puede
  quedarse en negro. Con juegos que sepas inestables, páralo antes.
- No uses dos gobernadores o herramientas de frecuencia a la vez.

## Comprobación

```bash
systemctl is-active cyan-skillfish-governor-smu
cat /sys/class/drm/card*/device/pp_dpm_sclk
```

La segunda orden lista las frecuencias; el asterisco marca la activa. En reposo debe estar
por debajo de 1500 MHz y subir al lanzar algo gráfico.

Tras el desbloqueo de 8 núcleos esa lectura puede mostrar valores absurdos. Es un fallo
conocido de la lectura, no del gobernador.

`./scripts/bc250-doctor.sh` lo comprueba como `gobernador`.
