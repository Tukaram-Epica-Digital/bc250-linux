#!/usr/bin/env bash
# bc250-doctor.sh - Comprobación de solo lectura del estado de una BC-250.
#
# No cambia nada en el equipo. No necesita root; con root comprueba más cosas.
#
# Uso:
#   ./bc250-doctor.sh [--json] [--expect-cores N] [--expect-cu N]
#
# Salida: una línea por comprobación con PASS, WARN, FAIL o SKIP.
# Código de salida: 0 sin FAIL, 1 con algún FAIL, 2 uso incorrecto.
#
# BC250_SYSROOT: prefijo opcional para /sys, /proc y /etc (lo usan las pruebas).

set -u
export LC_ALL=C

ROOT="${BC250_SYSROOT:-}"
SYS="$ROOT/sys"
PROC="$ROOT/proc"

JSON=0
EXPECT_CORES=""
EXPECT_CU=""

uso() {
  sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --json) JSON=1 ;;
    --expect-cores) shift; EXPECT_CORES="${1:-}" ;;
    --expect-cu) shift; EXPECT_CU="${1:-}" ;;
    -h|--help) uso; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; uso >&2; exit 2 ;;
  esac
  shift
done

for n in "$EXPECT_CORES" "$EXPECT_CU"; do
  case "$n" in
    ''|*[!0-9]*) [ -z "$n" ] || { echo "Se esperaba un número, no '$n'" >&2; exit 2; } ;;
  esac
done

IDS=()
ESTADOS=()
MENSAJES=()
HAY_FAIL=0

anota() { # id estado mensaje
  IDS+=("$1"); ESTADOS+=("$2"); MENSAJES+=("$3")
  [ "$2" = "FAIL" ] && HAY_FAIL=1
  if [ "$JSON" -eq 0 ]; then
    printf '%-5s %-12s %s\n' "$2" "$1" "$3"
  fi
  return 0
}

tiene() { command -v "$1" >/dev/null 2>&1; }

# ver_ge A B: cierto si la versión A es mayor o igual que B
ver_ge() { [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n1)" = "$2" ]; }
# ver_entre V MIN MAX: cierto si MIN <= V <= MAX
ver_entre() { ver_ge "$1" "$2" && ver_ge "$3" "$1"; }

lee() { [ -r "$1" ] && cat "$1" 2>/dev/null; }

# Primer directorio de dispositivo DRM que sea una gráfica AMD
gpu_dir() {
  local d
  for d in "$SYS"/class/drm/card[0-9]*/device; do
    [ -d "$d" ] || continue
    [ "$(lee "$d/vendor")" = "0x1002" ] && { echo "$d"; return 0; }
  done
  return 1
}
GPU="$(gpu_dir || true)"

# --- placa -------------------------------------------------------------------
comprueba_placa() {
  local dev dmi
  dev="$(lee "$GPU/device" 2>/dev/null || true)"
  dmi="$(lee "$SYS/class/dmi/id/board_name") $(lee "$SYS/class/dmi/id/product_name")"
  if [ "$dev" = "0x13fe" ] || [ "$dev" = "0x143f" ]; then
    anota placa PASS "GPU Cyan Skillfish detectada (id $dev)"
  elif printf '%s' "$dmi" | grep -qiE 'bc-?250'; then
    anota placa PASS "Placa identificada por DMI: $(echo "$dmi" | xargs)"
  else
    anota placa WARN "No se reconoce una BC-250 (GPU '${dev:-?}', DMI '$(echo "$dmi" | xargs)'). El resto de comprobaciones puede no aplicar"
  fi
}

# --- kernel ------------------------------------------------------------------
comprueba_kernel() {
  local kr base
  kr="$(uname -r)"
  base="$(printf '%s' "$kr" | grep -oE '^[0-9]+\.[0-9]+(\.[0-9]+)?')"
  case "$base" in *.*.*) ;; *) base="$base.0" ;; esac
  if [ -z "$base" ] || [ "$base" = ".0" ]; then
    anota kernel SKIP "No se pudo interpretar la versión '$kr'"
  elif ! ver_ge "$base" "6.12.0"; then
    anota kernel FAIL "Kernel $kr anterior a 6.12, el mínimo para esta placa"
  elif ver_entre "$base" "6.15.0" "6.15.6" || ver_entre "$base" "6.17.8" "6.17.10"; then
    anota kernel FAIL "Kernel $kr en un rango roto conocido (6.15.0-6.15.6, 6.17.8-6.17.10)"
  elif printf '%s' "$kr" | grep -qiE -- '-rc[0-9]|next'; then
    anota kernel WARN "Kernel $kr es una versión de pruebas"
  else
    anota kernel PASS "Kernel $kr"
  fi
}

# --- cmdline -----------------------------------------------------------------
comprueba_cmdline() {
  local c malos="" avisos=""
  c="$(lee "$PROC/cmdline")"
  if [ -z "$c" ]; then anota cmdline SKIP "No se pudo leer /proc/cmdline"; return; fi
  case " $c " in *" nomodeset "*) malos="$malos nomodeset" ;; esac
  case " $c " in *" amd_iommu=on "*) malos="$malos amd_iommu=on" ;; esac
  case " $c " in *" mitigations=off "*) avisos="$avisos mitigations=off" ;; esac
  if [ -n "$malos" ]; then
    anota cmdline FAIL "Parámetros que no deben estar:$malos"
  elif [ -n "$avisos" ]; then
    anota cmdline WARN "Parámetros con coste de seguridad:$avisos"
  else
    anota cmdline PASS "Sin parámetros problemáticos"
  fi
}

# --- mesa --------------------------------------------------------------------
VKINFO=""
comprueba_mesa() {
  if ! tiene vulkaninfo; then
    anota mesa SKIP "Falta vulkaninfo (paquete vulkan-tools)"; return
  fi
  VKINFO="$(vulkaninfo --summary 2>/dev/null)"
  local drv info dev ver
  drv="$(printf '%s\n' "$VKINFO" | grep -E 'driverName' | grep -viE 'llvmpipe|lavapipe' | head -n1 | sed 's/.*= *//')"
  info="$(printf '%s\n' "$VKINFO" | grep -E 'driverInfo' | grep -E 'Mesa' | head -n1 | sed 's/.*= *//')"
  dev="$(printf '%s\n' "$VKINFO" | grep -E 'deviceName' | grep -viE 'llvmpipe' | head -n1 | sed 's/.*= *//')"
  ver="$(printf '%s' "$info" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1)"
  if [ -z "$dev" ]; then
    anota mesa FAIL "Vulkan no ve ninguna GPU física (solo renderizado por software o nada)"
  elif [ "$drv" != "radv" ]; then
    anota mesa WARN "El controlador Vulkan es '${drv:-?}', se esperaba radv ($dev)"
  elif [ -z "$ver" ]; then
    anota mesa WARN "radv activo en $dev, pero no se pudo leer la versión de Mesa"
  elif ! ver_ge "$ver" "25.1.0"; then
    anota mesa FAIL "Mesa $ver anterior a 25.1.0, el mínimo para esta placa"
  elif [ "$ver" = "26.2.0" ]; then
    anota mesa WARN "Mesa 26.2.0 detecta mal la placa; actualiza a 26.2.1 o posterior"
  else
    anota mesa PASS "Mesa $ver, radv, $dev"
  fi
}

# --- nucleos -----------------------------------------------------------------
comprueba_nucleos() {
  local cores="" hilos=""
  if tiene lscpu; then
    cores="$(lscpu 2>/dev/null | awk -F: '/^Core\(s\) per socket/ {gsub(/ /,"",$2); print $2}')"
    hilos="$(lscpu 2>/dev/null | awk -F: '/^CPU\(s\)/ {gsub(/ /,"",$2); print $2; exit}')"
  fi
  if [ -z "$cores" ] && [ -r "$PROC/cpuinfo" ]; then
    hilos="$(grep -c '^processor' "$PROC/cpuinfo")"
    cores="$(grep '^core id' "$PROC/cpuinfo" | sort -u | wc -l | tr -d ' ')"
  fi
  if [ -z "$cores" ]; then anota nucleos SKIP "No se pudo contar núcleos"; return; fi
  if [ -n "$EXPECT_CORES" ] && [ "$cores" != "$EXPECT_CORES" ]; then
    anota nucleos FAIL "$cores núcleos / $hilos hilos; se esperaban $EXPECT_CORES núcleos"
  else
    anota nucleos PASS "$cores núcleos / $hilos hilos"
  fi
}

# --- cu ----------------------------------------------------------------------
comprueba_cu() {
  local cu="" modo="" origen=""
  modo="$(lee "$SYS/module/amdgpu/parameters/bc250_cc_write_mode")"
  if tiene vulkaninfo; then
    cu="$(RADV_DEBUG=info vulkaninfo --summary 2>&1 | grep -oE 'num_cu *= *[0-9]+' | head -n1 | grep -oE '[0-9]+$')"
    [ -n "$cu" ] && origen="radv"
  fi
  if [ -z "$cu" ] && tiene dmesg; then
    cu="$(dmesg 2>/dev/null | grep -oE 'active_cu_number *[0-9]+' | tail -n1 | grep -oE '[0-9]+$')"
    [ -n "$cu" ] && origen="dmesg"
  fi
  if [ -z "$cu" ]; then
    anota cu SKIP "No se pudo leer el número de CU (falta vulkaninfo o permisos para dmesg)"; return
  fi
  local extra=""
  [ -n "$modo" ] && extra=", bc250_cc_write_mode=$modo"
  if [ -n "$EXPECT_CU" ] && [ "$cu" != "$EXPECT_CU" ]; then
    anota cu FAIL "$cu CU activas según $origen$extra; se esperaban $EXPECT_CU"
  else
    anota cu PASS "$cu CU activas según $origen$extra"
  fi
}

# --- gobernador --------------------------------------------------------------
comprueba_gobernador() {
  local s activos="" n=0 freq=""
  if tiene systemctl; then
    for s in cyan-skillfish-governor-smu cyan-skillfish-governor-tt cyan-skillfish-governor oberon-governor; do
      if [ "$(systemctl is-active "$s" 2>/dev/null)" = "active" ]; then
        activos="$activos $s"; n=$((n + 1))
      fi
    done
  else
    anota gobernador SKIP "Falta systemctl"; return
  fi
  if [ -n "$GPU" ] && [ -r "$GPU/pp_dpm_sclk" ]; then
    freq="$(grep '\*' "$GPU/pp_dpm_sclk" 2>/dev/null | head -n1 | grep -oiE '[0-9]+ *mhz' | head -n1)"
  fi
  [ -n "$freq" ] && freq=", GPU ahora a $freq"
  if [ "$n" -eq 0 ]; then
    anota gobernador WARN "Ningún gobernador de GPU activo; la GPU queda fija a 1500 MHz$freq"
  elif [ "$n" -gt 1 ]; then
    anota gobernador FAIL "Más de un gobernador activo a la vez:$activos"
  else
    anota gobernador PASS "Activo:$activos$freq"
  fi
}

# --- sensores y temperatura --------------------------------------------------
GPU_T=""
CPU_T=""
lee_temperaturas() {
  local h nombre v
  for h in "$SYS"/class/hwmon/hwmon*; do
    [ -d "$h" ] || continue
    nombre="$(lee "$h/name")"
    v="$(lee "$h/temp1_input")"
    case "$v" in ''|*[!0-9]*) continue ;; esac
    case "$nombre" in
      amdgpu) GPU_T=$((v / 1000)) ;;
      k10temp) CPU_T=$((v / 1000)) ;;
    esac
  done
}

comprueba_sensores() {
  local mod=""
  [ -d "$SYS/module/nct6687" ] && mod="nct6687"
  [ -z "$mod" ] && [ -d "$SYS/module/nct6683" ] && mod="nct6683"
  if [ -z "$GPU_T" ] && [ -z "$CPU_T" ]; then
    anota sensores FAIL "No se lee temperatura de CPU ni de GPU"
  elif [ -z "$mod" ]; then
    anota sensores WARN "Temperaturas de chip legibles, pero el módulo de la placa (nct6683 o nct6687) no está cargado: sin lectura de ventiladores"
  else
    anota sensores PASS "Módulo $mod cargado; CPU ${CPU_T:-?} C, GPU ${GPU_T:-?} C"
  fi
}

comprueba_temperatura() {
  if [ -z "$GPU_T" ] && [ -z "$CPU_T" ]; then
    anota temperatura SKIP "Sin lecturas de temperatura"; return
  fi
  local estado=PASS
  if [ -n "$GPU_T" ]; then
    [ "$GPU_T" -ge 85 ] && estado=WARN
    [ "$GPU_T" -gt 90 ] && estado=FAIL
  fi
  if [ -n "$CPU_T" ]; then
    [ "$CPU_T" -ge 85 ] && [ "$estado" = "PASS" ] && estado=WARN
    [ "$CPU_T" -gt 95 ] && estado=FAIL
  fi
  anota temperatura "$estado" "CPU ${CPU_T:-?} C, GPU ${GPU_T:-?} C (mantener bajo 85; parar sobre 90 en GPU y 95 en CPU)"
}

# --- memoria -----------------------------------------------------------------
comprueba_memoria() {
  local total_kb gtt vram msg
  total_kb="$(awk '/^MemTotal:/ {print $2}' "$PROC/meminfo" 2>/dev/null)"
  gtt="$(lee "$GPU/mem_info_gtt_total" 2>/dev/null || true)"
  vram="$(lee "$GPU/mem_info_vram_total" 2>/dev/null || true)"
  if [ -z "$total_kb" ]; then anota memoria SKIP "No se pudo leer /proc/meminfo"; return; fi
  msg="RAM visible $((total_kb / 1024)) MiB"
  case "$vram" in ''|*[!0-9]*) ;; *) msg="$msg, reserva de vídeo $((vram / 1048576)) MiB" ;; esac
  case "$gtt" in
    ''|*[!0-9]*) anota memoria PASS "$msg (sin dato de GTT)" ;;
    *)
      msg="$msg, GTT $((gtt / 1048576)) MiB"
      if [ $((gtt / 1048576)) -lt 12000 ]; then
        anota memoria WARN "$msg. La GPU no puede usar más de eso de la memoria compartida; ver docs/02-sistema.md"
      else
        anota memoria PASS "$msg"
      fi ;;
  esac
}

# --- iommu -------------------------------------------------------------------
comprueba_iommu() {
  if [ -d "$SYS/class/iommu" ] && [ -n "$(ls -A "$SYS/class/iommu" 2>/dev/null)" ]; then
    anota iommu WARN "IOMMU activo. En esta placa da problemas: desactívalo en la BIOS"
  else
    anota iommu PASS "IOMMU inactivo"
  fi
}

# --- diario del kernel -------------------------------------------------------
comprueba_diario() {
  local log="" linea
  if tiene journalctl; then log="$(journalctl -k -b --no-pager -q 2>/dev/null)"; fi
  if [ -z "$log" ] && tiene dmesg; then log="$(dmesg 2>/dev/null)"; fi
  if [ -z "$log" ]; then
    anota diario SKIP "Sin acceso al diario del kernel (prueba con sudo)"; return
  fi
  linea="$(printf '%s\n' "$log" | grep -E 'Oops|BUG:|Corrupted page table|Bad pagetable|Machine check|Hardware Error' | head -n1)"
  if [ -n "$linea" ]; then
    anota diario FAIL "Error grave del kernel en este arranque: $(printf '%s' "$linea" | cut -c1-160)"; return
  fi
  linea="$(printf '%s\n' "$log" | grep -E 'BTRFS (error|critical)|csum failed|checksum error|blk_update_request: I/O error|Buffer I/O error' | head -n1)"
  if [ -n "$linea" ]; then
    anota diario FAIL "Error de disco o de sistema de archivos: $(printf '%s' "$linea" | cut -c1-160)"; return
  fi
  linea="$(printf '%s\n' "$log" | grep -E 'amdgpu.*(\*ERROR\*|GPU reset|timeout)|\[drm:.*\*ERROR\*' | head -n1)"
  if [ -n "$linea" ]; then
    anota diario WARN "Errores del controlador gráfico: $(printf '%s' "$linea" | cut -c1-160)"; return
  fi
  anota diario PASS "Sin errores graves en el diario de este arranque"
}

# --- btrfs -------------------------------------------------------------------
comprueba_btrfs() {
  local fs="" salida malos
  if tiene findmnt; then fs="$(findmnt -no FSTYPE / 2>/dev/null)"; fi
  if [ "$fs" != "btrfs" ]; then
    anota btrfs SKIP "La raíz no es Btrfs (${fs:-desconocido})"; return
  fi
  if ! tiene btrfs; then anota btrfs SKIP "Falta la herramienta btrfs"; return; fi
  salida="$(btrfs device stats / 2>/dev/null)"
  if [ -z "$salida" ]; then
    anota btrfs SKIP "No se pudieron leer los contadores (prueba con sudo)"; return
  fi
  malos="$(printf '%s\n' "$salida" | awk '$2 != 0 {printf "%s=%s ", $1, $2}')"
  if [ -n "$malos" ]; then
    anota btrfs FAIL "Contadores de error distintos de cero: $malos. No los borres; ver docs/08-estabilidad.md"
  else
    anota btrfs PASS "Contadores de error a cero"
  fi
}

lee_temperaturas
comprueba_placa
comprueba_kernel
comprueba_cmdline
comprueba_mesa
comprueba_nucleos
comprueba_cu
comprueba_gobernador
comprueba_sensores
comprueba_temperatura
comprueba_memoria
comprueba_iommu
comprueba_diario
comprueba_btrfs

if [ "$JSON" -eq 1 ]; then
  escapa() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr '\n\t' '  '; }
  printf '[\n'
  i=0
  total=${#IDS[@]}
  while [ "$i" -lt "$total" ]; do
    sep=","
    [ "$i" -eq $((total - 1)) ] && sep=""
    printf '  {"id": "%s", "estado": "%s", "mensaje": "%s"}%s\n' \
      "$(escapa "${IDS[$i]}")" "$(escapa "${ESTADOS[$i]}")" "$(escapa "${MENSAJES[$i]}")" "$sep"
    i=$((i + 1))
  done
  printf ']\n'
fi

exit "$HAY_FAIL"
