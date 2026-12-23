#!/usr/bin/env bash
# tests/run.sh - Pruebas de los scripts con un sistema simulado.
#
# No necesita una BC-250: crea un árbol /sys y /proc falso y sustituye las órdenes
# del sistema (uname, lscpu, vulkaninfo, systemctl, journalctl, btrfs...) por
# imitaciones. Sirve para comprobar la lógica de los scripts, no el hardware.
#
# Uso:  ./tests/run.sh

set -u
cd "$(dirname "$0")/.." || exit 1
REPO="$(pwd)"
TMP="$REPO/tests/tmp"
rm -rf "$TMP"
mkdir -p "$TMP"

PY="$(command -v python3 || command -v python)"
FALLOS=0
TOTAL=0

ok()   { TOTAL=$((TOTAL + 1)); echo "  ok    $1"; }
mal()  { TOTAL=$((TOTAL + 1)); FALLOS=$((FALLOS + 1)); echo "  FALLO $1"; [ -n "${2:-}" ] && echo "$2" | sed 's/^/        /'; }

# espera_linea SALIDA ID ESTADO DESCRIPCION
espera_linea() {
  if printf '%s\n' "$1" | grep -qE "^$3 +$2 "; then ok "$4"; else mal "$4" "$(printf '%s\n' "$1" | grep -E " $2 " || echo "(sin línea para $2)")"; fi
}

# --- sistema simulado ---------------------------------------------------------
# monta NOMBRE: crea un sysroot y un directorio de imitaciones con el estado bueno
monta() {
  local r="$TMP/$1/root" b="$TMP/$1/bin"
  mkdir -p "$r/sys/class/drm/card0/device" "$r/sys/class/hwmon/hwmon0" "$r/sys/class/hwmon/hwmon1" \
           "$r/sys/class/dmi/id" "$r/sys/module/amdgpu/parameters" "$r/sys/module/nct6683" \
           "$r/sys/class/iommu" "$r/proc" "$b"
  echo 0x1002 > "$r/sys/class/drm/card0/device/vendor"
  echo 0x13fe > "$r/sys/class/drm/card0/device/device"
  echo 536870912 > "$r/sys/class/drm/card0/device/mem_info_vram_total"
  echo 15466496000 > "$r/sys/class/drm/card0/device/mem_info_gtt_total"
  printf '0: 1000Mhz *\n1: 1500Mhz\n' > "$r/sys/class/drm/card0/device/pp_dpm_sclk"
  echo amdgpu > "$r/sys/class/hwmon/hwmon0/name";  echo 52000 > "$r/sys/class/hwmon/hwmon0/temp1_input"
  echo 61000000 > "$r/sys/class/hwmon/hwmon0/power1_average"
  echo k10temp > "$r/sys/class/hwmon/hwmon1/name"; echo 48000 > "$r/sys/class/hwmon/hwmon1/temp1_input"
  echo "BC-250" > "$r/sys/class/dmi/id/board_name"
  echo 3 > "$r/sys/module/amdgpu/parameters/bc250_cc_write_mode"
  echo "BOOT_IMAGE=/vmlinuz-linux root=UUID=x rw quiet amdgpu.bc250_cc_write_mode=3" > "$r/proc/cmdline"
  printf 'MemTotal:       15800000 kB\nMemAvailable:   12000000 kB\n' > "$r/proc/meminfo"

  imita() { printf '#!/usr/bin/env bash\n%s\n' "$2" > "$b/$1"; chmod +x "$b/$1"; }
  imita uname 'case "${1:-}" in -r) echo "${FAKE_KERNEL:-7.3.4-1-cachyos-bc250}";; -n) echo equipo;; *) echo Linux;; esac'
  imita lscpu 'c="${FAKE_CORES:-8}"; echo "CPU(s):                  $((c * 2))"; echo "Core(s) per socket:      $c"'
  imita vulkaninfo 'if [ -n "${RADV_DEBUG:-}" ]; then echo "    num_cu = ${FAKE_CU:-40}"; fi
echo "	deviceName         = ${FAKE_DEVICE:-AMD Radeon Graphics (RADV GFX1013)}"
echo "	driverName         = ${FAKE_DRIVER:-radv}"
echo "	driverInfo         = Mesa ${FAKE_MESA:-26.3.2}-arch1.1"'
  imita systemctl 'if [ "$1" = "is-active" ]; then case " ${FAKE_ACTIVOS:-cyan-skillfish-governor-smu} " in *" $2 "*) echo active;; *) echo inactive;; esac; fi'
  imita journalctl 'printf "%s\n" "${FAKE_DIARIO:-kernel: todo normal}"'
  imita dmesg 'printf "%s\n" "${FAKE_DIARIO:-kernel: todo normal}"'
  imita findmnt 'echo "${FAKE_FS:-btrfs}"'
  imita btrfs 'printf "[/dev/nvme0n1p2].write_io_errs    0\n[/dev/nvme0n1p2].read_io_errs     0\n[/dev/nvme0n1p2].flush_io_errs    0\n[/dev/nvme0n1p2].corruption_errs  %s\n[/dev/nvme0n1p2].generation_errs  0\n" "${FAKE_CORRUPCION:-0}"'
  echo "$TMP/$1"
}

# doctor CASO [args...]: ejecuta el doctor sobre el caso con las imitaciones delante en el PATH
doctor() {
  local caso="$1"; shift
  BC250_SYSROOT="$caso/root" PATH="$caso/bin:$PATH" bash "$REPO/scripts/bc250-doctor.sh" "$@"
}

echo "Sintaxis"
for s in scripts/*.sh tests/run.sh; do
  if bash -n "$s" 2>"$TMP/err"; then ok "bash -n $s"; else mal "bash -n $s" "$(cat "$TMP/err")"; fi
done
if "$PY" -c 'import ast,sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' scripts/frametime-stats.py 2>"$TMP/err"; then ok "python compila frametime-stats.py"; else mal "python compila" "$(cat "$TMP/err")"; fi

echo "bc250-doctor.sh: equipo sano y desbloqueado"
C="$(monta sano)"
S="$(doctor "$C" --expect-cores 8 --expect-cu 40)"; RC=$?
[ "$RC" -eq 0 ] && ok "código de salida 0" || mal "código de salida 0 (fue $RC)" "$S"
for id in placa kernel cmdline mesa nucleos cu gobernador sensores temperatura memoria iommu diario btrfs; do
  espera_linea "$S" "$id" PASS "$id en PASS"
done

echo "bc250-doctor.sh: fallos que debe detectar"
S="$(FAKE_KERNEL=6.15.3-arch1 doctor "$C")";            espera_linea "$S" kernel FAIL "kernel 6.15.3 roto"
S="$(FAKE_KERNEL=6.17.9-1-cachyos doctor "$C")";         espera_linea "$S" kernel FAIL "kernel 6.17.9 roto"
S="$(FAKE_KERNEL=6.17.11-1-cachyos doctor "$C")";        espera_linea "$S" kernel PASS "kernel 6.17.11 bueno"
S="$(FAKE_KERNEL=6.11.5-arch1 doctor "$C")";             espera_linea "$S" kernel FAIL "kernel 6.11 demasiado antiguo"
S="$(FAKE_KERNEL=6.18.20-lts doctor "$C")";              espera_linea "$S" kernel PASS "kernel 6.18.20 LTS bueno"
S="$(FAKE_KERNEL=7.4.0-rc2-1 doctor "$C")";              espera_linea "$S" kernel WARN "kernel rc avisa"
S="$(FAKE_MESA=25.0.7 doctor "$C")";                     espera_linea "$S" mesa FAIL "Mesa 25.0.7 antigua"
S="$(FAKE_MESA=26.2.0 doctor "$C")";                     espera_linea "$S" mesa WARN "Mesa 26.2.0 avisa"
S="$(FAKE_DEVICE='llvmpipe (LLVM 19)' FAKE_DRIVER=llvmpipe doctor "$C")"; espera_linea "$S" mesa FAIL "solo llvmpipe"
S="$(FAKE_CORES=6 doctor "$C" --expect-cores 8)"; RC=$?; espera_linea "$S" nucleos FAIL "6 núcleos cuando se esperan 8"
[ "$RC" -eq 1 ] && ok "código de salida 1 con FAIL" || mal "código de salida 1 con FAIL (fue $RC)"
S="$(FAKE_CORES=6 doctor "$C")";                         espera_linea "$S" nucleos PASS "6 núcleos sin expectativa"
S="$(FAKE_CU=24 doctor "$C" --expect-cu 40)";            espera_linea "$S" cu FAIL "24 CU cuando se esperan 40"
S="$(FAKE_ACTIVOS=ninguno doctor "$C")";                 espera_linea "$S" gobernador WARN "sin gobernador"
S="$(FAKE_ACTIVOS='cyan-skillfish-governor-smu oberon-governor' doctor "$C")"; espera_linea "$S" gobernador FAIL "dos gobernadores"
S="$(FAKE_DIARIO='kernel: BUG: Corrupted page table at address 7f' doctor "$C")"; espera_linea "$S" diario FAIL "tabla de páginas corrupta"
S="$(FAKE_DIARIO='kernel: BTRFS warning (device nvme0n1p2): csum failed root 5 ino 12345' doctor "$C")"; espera_linea "$S" diario FAIL "suma incorrecta de Btrfs"
S="$(FAKE_DIARIO='kernel: amdgpu 0000:01:00.0: [drm] *ERROR* ring gfx timeout' doctor "$C")"; espera_linea "$S" diario WARN "error de amdgpu"
S="$(FAKE_CORRUPCION=4 doctor "$C")";                  espera_linea "$S" btrfs FAIL "contador de corrupción distinto de cero"
S="$(FAKE_FS=ext4 doctor "$C")";                         espera_linea "$S" btrfs SKIP "raíz que no es Btrfs"

C2="$(monta roto)"
echo "BOOT_IMAGE=/vmlinuz-linux root=UUID=x rw nomodeset amd_iommu=on" > "$C2/root/proc/cmdline"
echo 92000 > "$C2/root/sys/class/hwmon/hwmon0/temp1_input"
echo 8000000000 > "$C2/root/sys/class/drm/card0/device/mem_info_gtt_total"
mkdir -p "$C2/root/sys/class/iommu/ivhd0"
rmdir "$C2/root/sys/module/nct6683"
S="$(doctor "$C2")"
espera_linea "$S" cmdline FAIL "nomodeset y amd_iommu=on"
espera_linea "$S" temperatura FAIL "GPU a 92 C"
espera_linea "$S" memoria WARN "GTT sin ampliar"
espera_linea "$S" iommu WARN "IOMMU activo"
espera_linea "$S" sensores WARN "sin módulo de sensores de la placa"

echo "bc250-doctor.sh: JSON y uso"
S="$(doctor "$C" --json)"
if printf '%s' "$S" | "$PY" -c 'import json,sys; d=json.load(sys.stdin); assert len(d)==13 and all(set(x)=={"id","estado","mensaje"} for x in d)' 2>"$TMP/err"; then
  ok "--json es JSON válido con 13 comprobaciones"
else
  mal "--json es JSON válido" "$(cat "$TMP/err")"
fi
doctor "$C" --opcion-rara >/dev/null 2>&1; [ $? -eq 2 ] && ok "opción desconocida devuelve 2" || mal "opción desconocida devuelve 2"
doctor "$C" --expect-cu cuarenta >/dev/null 2>&1; [ $? -eq 2 ] && ok "valor no numérico devuelve 2" || mal "valor no numérico devuelve 2"

echo "pasos.yaml"
IDS_DOCTOR="$(doctor "$C" | awk '{print $2}' | sort -u)"
FALTAN=""
for id in $(grep -E '^\s+comprobacion:' pasos.yaml | sed 's/.*\[//; s/\].*//' | tr ',' '\n' | tr -d ' ' | sort -u); do
  printf '%s\n' "$IDS_DOCTOR" | grep -qx "$id" || FALTAN="$FALTAN $id"
done
[ -z "$FALTAN" ] && ok "todas las comprobaciones de pasos.yaml existen en el doctor" || mal "comprobaciones sin implementar:$FALTAN"
FALTAN=""
for d in $(grep -E '^\s+doc(_extra)?:' pasos.yaml | awk '{print $2}'); do [ -f "$d" ] || FALTAN="$FALTAN $d"; done
[ -z "$FALTAN" ] && ok "todos los documentos de pasos.yaml existen" || mal "documentos que faltan:$FALTAN"

echo "bc250-watch.sh"
( cd "$TMP" && BC250_WATCH_MUESTRAS=2 BC250_SYSROOT="$C/root" PATH="$C/bin:$PATH" bash "$REPO/scripts/bc250-watch.sh" watch.csv 1 2>/dev/null )
if [ "$(wc -l < "$TMP/watch.csv" | tr -d ' ')" = "3" ] && tail -n1 "$TMP/watch.csv" | grep -qE ',52,48,1000,61,[0-9]+,0$'; then
  ok "dos muestras con temperaturas, frecuencia y potencia"
else
  mal "dos muestras con los valores simulados" "$(cat "$TMP/watch.csv" 2>&1)"
fi

echo "frametime-stats.py"
# 99 fotogramas de 10 ms y uno de 110 ms: 1,1 s, 100 fotogramas
"$PY" - "$TMP" <<'PYEOF'
import sys, os
d = sys.argv[1]
ft = [10.0] * 99 + [110.0]
def mango(nombre, valores, escala_ft, paso_ns=None):
    with open(os.path.join(d, nombre), "w", encoding="utf-8") as f:
        f.write("os,cpu,gpu,ram,kernel,driver,cpuscheduler\nCachyOS,Zen 2,RADV,16,7.3.4,Mesa,bore\n")
        f.write("fps,frametime,cpu_load,gpu_load,elapsed\n")
        t = 0
        for v in valores:
            t += (paso_ns if paso_ns else v * 1e6)
            f.write(f"{1000/v:.1f},{v*escala_ft:g},50,90,{int(t)}\n")
mango("por_fotograma.csv", ft, 1)          # frametime en ms
mango("en_microsegundos.csv", ft, 1000)    # frametime en microsegundos
mango("muestreado.csv", ft, 1, paso_ns=1e9)  # una fila por segundo
with open(os.path.join(d, "vacio.csv"), "w") as f:
    f.write("a,b\n1,2\n")
PYEOF
J="$("$PY" scripts/frametime-stats.py "$TMP/por_fotograma.csv" --json)"; RC=$?
if [ "$RC" -eq 0 ] && printf '%s' "$J" | "$PY" -c '
import json,sys
r=json.load(sys.stdin)
assert r["fotogramas"]==100, r
assert abs(r["fps_medios"]-90.91)<0.01, r      # 1000*100/1100
assert r["p99_ms"]==10.0, r                     # posición ceil(99)=99 de 100
assert r["pausa_maxima_ms"]==110.0, r
assert r["sobre_33ms"]==1 and r["sobre_100ms"]==1, r
assert r["una_fila_por_fotograma"] is True, r
' 2>"$TMP/err"; then ok "media, P99 y pausa máxima correctos"; else mal "estadísticas" "$J $(cat "$TMP/err")"; fi
J="$("$PY" scripts/frametime-stats.py "$TMP/en_microsegundos.csv" --json)"
printf '%s' "$J" | grep -q '"unidad_origen": "us"' && printf '%s' "$J" | grep -q '"fps_medios": 90.91' \
  && ok "detecta microsegundos" || mal "detecta microsegundos" "$J"
"$PY" scripts/frametime-stats.py "$TMP/muestreado.csv" >/dev/null 2>&1; [ $? -eq 3 ] \
  && ok "rechaza un registro muestreado (código 3)" || mal "rechaza un registro muestreado"
"$PY" scripts/frametime-stats.py "$TMP/muestreado.csv" --forzar >/dev/null 2>&1; [ $? -eq 0 ] \
  && ok "--forzar permite continuar" || mal "--forzar permite continuar"
"$PY" scripts/frametime-stats.py "$TMP/vacio.csv" >/dev/null 2>&1; [ $? -eq 2 ] \
  && ok "archivo sin columna de tiempos devuelve 2" || mal "archivo sin columna de tiempos devuelve 2"
"$PY" scripts/frametime-stats.py "$TMP/por_fotograma.csv" --exportar "$TMP/comp.csv" --pasada A >/dev/null
"$PY" scripts/frametime-stats.py "$TMP/en_microsegundos.csv" --exportar "$TMP/comp.csv" --pasada B --anadir >/dev/null
if [ "$(head -n1 "$TMP/comp.csv" | tr -d '\r')" = "pasada,t_ms,frametime_ms" ] && [ "$(grep -c '^A,' "$TMP/comp.csv")" = "100" ] \
   && [ "$(grep -c '^B,' "$TMP/comp.csv")" = "100" ] && [ "$(grep -c 'pasada' "$TMP/comp.csv")" = "1" ]; then
  ok "exporta A y B al formato normalizado"
else
  mal "exporta A y B" "$(head -n3 "$TMP/comp.csv")"
fi
J="$("$PY" scripts/frametime-stats.py "$TMP/comp.csv" --pasada B --json)"
printf '%s' "$J" | grep -q '"fotogramas": 100' && ok "relee la pasada B del formato normalizado" || mal "relee la pasada B" "$J"

echo
if [ "$FALLOS" -eq 0 ]; then
  echo "Todo correcto: $TOTAL comprobaciones."
  rm -rf "$TMP"
else
  echo "$FALLOS de $TOTAL comprobaciones han fallado. Restos en $TMP"
  exit 1
fi
