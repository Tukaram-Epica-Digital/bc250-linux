#!/usr/bin/env bash
# bc250-capture.sh - Vuelca la configuración real de una BC-250 a una carpeta, para
# documentarla o para que otra persona o un agente la revise. Solo lee del sistema.
#
# Uso:
#   ./bc250-capture.sh [carpeta_de_salida]
#
# Por defecto escribe en ./captura/FECHA/. Con root recoge además la versión de la
# BIOS y los parámetros de voltaje de la GPU.
#
# Al terminar sustituye en todos los archivos el nombre de usuario, el del equipo,
# direcciones MAC, UUID y números de serie. ES UN FILTRO, NO UNA GARANTÍA:
# revisa la carpeta antes de publicarla.

set -u
export LC_ALL=C

case "${1:-}" in -h|--help) sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;; esac

DEST="${1:-captura/$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$DEST" || { echo "No se pudo crear $DEST" >&2; exit 1; }

tiene() { command -v "$1" >/dev/null 2>&1; }

guarda() { # archivo orden...  -> ejecuta la orden y guarda su salida
  local f="$DEST/$1"; shift
  if tiene "$1"; then
    "$@" > "$f" 2>&1 || true
  else
    echo "(falta la orden $1)" > "$f"
  fi
}

copia() { # origen [nombre]  -> copia un archivo de texto si existe y se puede leer
  local o="$1" n="${2:-}"
  [ -r "$o" ] && [ -f "$o" ] || return 0
  [ -n "$n" ] || n="$(printf '%s' "$o" | sed 's#^/##; s#/#__#g')"
  mkdir -p "$DEST/archivos"
  cp "$o" "$DEST/archivos/$n" 2>/dev/null || true
}

echo "Capturando en $DEST ..." >&2

# Sistema
guarda uname.txt uname -a
copia /etc/os-release os-release
copia /proc/cmdline proc-cmdline
guarda lscpu.txt lscpu
guarda memoria.txt free -h
guarda bloques.txt lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,MODEL
guarda lspci.txt lspci -nn

# Arranque
for f in /etc/default/grub /etc/kernel/cmdline /boot/limine.conf /boot/limine/limine.conf \
         /etc/default/limine /boot/loader/loader.conf /boot/loader/entries/*.conf \
         /boot/efi/loader/entries/*.conf /efi/loader/entries/*.conf; do
  copia "$f"
done

# Módulos y parámetros
for f in /etc/modprobe.d/*.conf /etc/modules-load.d/*.conf /etc/sysctl.d/*.conf \
         /etc/mkinitcpio.conf /etc/environment; do
  copia "$f"
done
guarda modulos.txt lsmod
if [ -d /sys/module/amdgpu/parameters ]; then
  ( cd /sys/module/amdgpu/parameters && for p in *; do
      printf '%s = %s\n' "$p" "$(cat "$p" 2>/dev/null)"
    done ) > "$DEST/amdgpu-parametros.txt" 2>/dev/null
fi

# Gráfica
for d in /sys/class/drm/card[0-9]*/device; do
  [ -d "$d" ] || continue
  c="$(basename "$(dirname "$d")")"
  {
    for p in vendor device mem_info_vram_total mem_info_gtt_total pp_dpm_sclk pp_od_clk_voltage; do
      [ -r "$d/$p" ] && { echo "== $p"; cat "$d/$p" 2>/dev/null; }
    done
  } > "$DEST/gpu-$c.txt"
done
if tiene vulkaninfo; then
  vulkaninfo --summary > "$DEST/vulkan.txt" 2>&1 || true
  RADV_DEBUG=info vulkaninfo --summary 2>&1 | grep -E 'num_cu|family|chip' > "$DEST/radv-info.txt" || true
fi

# Sensores
guarda sensores.txt sensors
for h in /sys/class/hwmon/hwmon*; do
  [ -r "$h/name" ] && echo "$(basename "$h") $(cat "$h/name")"
done > "$DEST/hwmon.txt" 2>/dev/null

# Servicios y configuración propia de la BC-250
if tiene systemctl; then
  systemctl list-unit-files --no-pager 2>/dev/null \
    | grep -iE 'bc250|cyan|skillfish|oberon|governor|cooler|smu|nct' > "$DEST/servicios.txt" || true
  awk '{print $1}' "$DEST/servicios.txt" 2>/dev/null | while read -r u; do
    [ -n "$u" ] || continue
    {
      echo "### $u: $(systemctl is-enabled "$u" 2>/dev/null) / $(systemctl is-active "$u" 2>/dev/null)"
      systemctl cat "$u" --no-pager 2>/dev/null
      echo
    } >> "$DEST/servicios-detalle.txt"
  done
fi
for f in /etc/cyan-skillfish-governor*/config.toml /etc/oberon-config.yaml /etc/bc250*.conf \
         /etc/bc250*/* /etc/coolercontrol/config.toml; do
  copia "$f"
done
for f in "$HOME/.config/MangoHud/MangoHud.conf" "$HOME/.config/environment.d"/*.conf; do
  copia "$f" "home__$(basename "$f")"
done

# Paquetes relevantes
if tiene pacman; then
  pacman -Q 2>/dev/null | grep -iE '^(linux|mesa|vulkan|lib32-mesa|lib32-vulkan|gamescope|mangohud|gamemode|steam|proton|umr|cyan|bc250|coolercontrol|lm_sensors|stress)' \
    > "$DEST/paquetes.txt" || true
elif tiene rpm; then
  rpm -qa 2>/dev/null | grep -iE '^(kernel|mesa|vulkan|gamescope|mangohud|cyan|bc250)' | sort > "$DEST/paquetes.txt" || true
elif tiene dpkg-query; then
  dpkg-query -W 2>/dev/null | grep -iE '^(linux-image|mesa|libvulkan|gamescope|mangohud)' > "$DEST/paquetes.txt" || true
fi

# Disco (solo estado, sin identificadores)
if tiene findmnt && [ "$(findmnt -no FSTYPE / 2>/dev/null)" = "btrfs" ] && tiene btrfs; then
  btrfs device stats / > "$DEST/btrfs-stats.txt" 2>&1 || true
  btrfs filesystem df / > "$DEST/btrfs-df.txt" 2>&1 || true
fi

# Solo con root
if [ "$(id -u)" -eq 0 ]; then
  guarda bios.txt dmidecode -t bios
  if tiene mokutil; then mokutil --sb-state > "$DEST/secure-boot.txt" 2>&1 || true; fi
  dmesg 2>/dev/null | grep -iE 'bc250|active_cu|amdgpu.*(cu|skillfish)|smu' > "$DEST/dmesg-bc250.txt" || true
else
  echo "Sin root: no se recoge la versión de la BIOS ni el diario del kernel. Repite con sudo si los necesitas." >&2
fi

# Comprobación de estado
DOCTOR="$(dirname "$0")/bc250-doctor.sh"
[ -x "$DOCTOR" ] && "$DOCTOR" > "$DEST/doctor.txt" 2>&1

# Limpieza de datos personales
USUARIO="${SUDO_USER:-${USER:-$(id -un 2>/dev/null)}}"
EQUIPO="$(uname -n 2>/dev/null)"
limpia() {
  local f="$1" tmp="$1.tmp"
  sed -E \
    -e 's/([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}/XX:XX:XX:XX:XX:XX/g' \
    -e 's/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/UUID-OCULTO/g' \
    -e 's/([Ss]erial( [Nn]umber)?|UUID|Asset Tag)[[:space:]]*[:=][[:space:]]*.*/\1: OCULTO/' \
    "$f" > "$tmp" 2>/dev/null && mv "$tmp" "$f"
  if [ -n "$USUARIO" ] && [ "$USUARIO" != "root" ]; then
    sed "s#/home/$USUARIO#/home/USUARIO#g; s#\\b$USUARIO\\b#USUARIO#g" "$f" > "$tmp" 2>/dev/null && mv "$tmp" "$f"
  fi
  if [ -n "$EQUIPO" ] && [ "$EQUIPO" != "localhost" ]; then
    sed "s#\\b$EQUIPO\\b#EQUIPO#g" "$f" > "$tmp" 2>/dev/null && mv "$tmp" "$f"
  fi
  rm -f "$tmp"
}
find "$DEST" -type f | while read -r f; do limpia "$f"; done

cat >&2 <<FIN

Captura terminada: $DEST

Antes de publicarla, ábrela y revísala. El filtro quita nombre de usuario, nombre
del equipo, direcciones MAC, UUID y números de serie, pero no puede saber qué más
consideras privado (rutas de proyectos, nombres de entradas de arranque, etc.).
FIN
