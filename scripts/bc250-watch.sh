#!/usr/bin/env bash
# bc250-watch.sh - Registra temperaturas, frecuencia y potencia de la GPU, memoria
# libre y errores nuevos del kernel mientras haces una prueba. Solo lee.
#
# Uso:
#   ./bc250-watch.sh [archivo.csv] [intervalo_en_segundos]
#
# Por defecto escribe en bc250-watch-FECHA.csv cada 5 segundos. Se detiene con Ctrl+C.
# Avisa por la salida de error si aparece un error nuevo del kernel o si la
# temperatura supera el límite de parada (GPU 90 C, CPU 95 C).
#
# BC250_SYSROOT: prefijo opcional para /sys y /proc (lo usan las pruebas).
# BC250_WATCH_MUESTRAS: si está definido, termina tras ese número de muestras.

set -u
export LC_ALL=C

case "${1:-}" in -h|--help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac

ROOT="${BC250_SYSROOT:-}"
SYS="$ROOT/sys"
PROC="$ROOT/proc"
SALIDA="${1:-bc250-watch-$(date +%Y%m%d-%H%M%S).csv}"
INTERVALO="${2:-5}"
MAX="${BC250_WATCH_MUESTRAS:-0}"
PATRON='Oops|BUG:|Corrupted page table|Bad pagetable|Machine check|Hardware Error|csum failed|BTRFS (error|critical)|amdgpu.*(\*ERROR\*|GPU reset)'

case "$INTERVALO" in ''|*[!0-9]*|0) echo "Intervalo no válido: $INTERVALO" >&2; exit 2 ;; esac

lee() { [ -r "$1" ] && cat "$1" 2>/dev/null; }

gpu_dir() {
  local d
  for d in "$SYS"/class/drm/card[0-9]*/device; do
    [ -d "$d" ] || continue
    [ "$(lee "$d/vendor")" = "0x1002" ] && { echo "$d"; return 0; }
  done
  return 1
}
GPU="$(gpu_dir || true)"

hwmon_de() { # nombre -> ruta del hwmon con ese nombre
  local h
  for h in "$SYS"/class/hwmon/hwmon*; do
    [ "$(lee "$h/name")" = "$1" ] && { echo "$h"; return 0; }
  done
  return 1
}
HW_GPU="$(hwmon_de amdgpu || true)"
HW_CPU="$(hwmon_de k10temp || true)"

grados() { # archivo en milésimas de grado -> grados enteros, o vacío
  local v; v="$(lee "$1")"
  case "$v" in ''|*[!0-9]*) echo "" ;; *) echo $((v / 1000)) ;; esac
}

errores_kernel() {
  local log=""
  if command -v journalctl >/dev/null 2>&1; then log="$(journalctl -k -b --no-pager -q 2>/dev/null)"; fi
  if [ -z "$log" ] && command -v dmesg >/dev/null 2>&1; then log="$(dmesg 2>/dev/null)"; fi
  if [ -z "$log" ]; then echo ""; return; fi
  printf '%s\n' "$log" | grep -cE "$PATRON"
}

BASE_ERR="$(errores_kernel)"
if [ -z "$BASE_ERR" ]; then
  echo "Aviso: sin acceso al diario del kernel; la columna errores_kernel quedará vacía (prueba con sudo)." >&2
fi

echo "hora,gpu_c,cpu_c,gpu_mhz,gpu_w,mem_libre_mib,errores_kernel" > "$SALIDA"
echo "Registrando en $SALIDA cada $INTERVALO s. Ctrl+C para parar." >&2
trap 'echo "Registro detenido: $SALIDA" >&2; exit 0' INT TERM

n=0
ULT_ERR="${BASE_ERR:-0}"
while :; do
  gpu_c="$(grados "$HW_GPU/temp1_input")"
  cpu_c="$(grados "$HW_CPU/temp1_input")"
  mhz="$(grep '\*' "$GPU/pp_dpm_sclk" 2>/dev/null | head -n1 | grep -oiE '[0-9]+ *mhz' | grep -oE '[0-9]+' | head -n1)"
  uw="$(lee "$HW_GPU/power1_average")"
  case "$uw" in ''|*[!0-9]*) w="" ;; *) w=$((uw / 1000000)) ;; esac
  mem="$(awk '/^MemAvailable:/ {print int($2 / 1024)}' "$PROC/meminfo" 2>/dev/null)"
  err="$(errores_kernel)"
  nuevos=""
  if [ -n "$err" ] && [ -n "$BASE_ERR" ]; then
    nuevos=$((err - BASE_ERR))
    if [ "$err" -gt "$ULT_ERR" ]; then
      echo "ALERTA $(date +%H:%M:%S): error nuevo en el diario del kernel. Detén la prueba y revisa: journalctl -k -b" >&2
      ULT_ERR="$err"
    fi
  fi
  if [ -n "$gpu_c" ] && [ "$gpu_c" -gt 90 ]; then
    echo "ALERTA $(date +%H:%M:%S): GPU a $gpu_c C. Detén la prueba." >&2
  fi
  if [ -n "$cpu_c" ] && [ "$cpu_c" -gt 95 ]; then
    echo "ALERTA $(date +%H:%M:%S): CPU a $cpu_c C. Detén la prueba." >&2
  fi
  echo "$(date +%Y-%m-%dT%H:%M:%S),$gpu_c,$cpu_c,${mhz:-},$w,${mem:-},$nuevos" >> "$SALIDA"
  n=$((n + 1))
  [ "$MAX" -gt 0 ] && [ "$n" -ge "$MAX" ] && break
  sleep "$INTERVALO"
done
echo "Registro terminado: $SALIDA" >&2
