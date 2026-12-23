#!/usr/bin/env python3
"""frametime-stats.py - Estadísticas de un registro de tiempos por fotograma.

Lee un CSV de MangoHud, el formato normalizado de esta guía
(pasada,t_ms,frametime_ms) o cualquier CSV con una columna "frametime", y calcula
FPS medios, P99 del tiempo por fotograma y pausa máxima.

Uso:
  frametime-stats.py registro.csv [--json]
  frametime-stats.py antes.csv   --exportar comparativa.csv --pasada A
  frametime-stats.py despues.csv --exportar comparativa.csv --pasada B --anadir

Códigos de salida: 0 correcto, 2 uso o archivo no válido,
3 el registro no parece tener una fila por fotograma (usa --forzar para seguir).

Definiciones (docs/10-medicion.md):
  FPS medios = 1000 * N / suma de los tiempos en ms
  P99        = valor en la posición ceil(0,99 * N) tras ordenar de menor a mayor
"""

import argparse
import csv
import json
import math
import statistics
import sys

FACTOR_A_MS = {"ms": 1.0, "us": 1e-3, "ns": 1e-6}


def error(mensaje, codigo=2):
    print(f"Error: {mensaje}", file=sys.stderr)
    sys.exit(codigo)


def leer(ruta, pasada_pedida):
    """Devuelve (tiempos, transcurrido, formato). tiempos y transcurrido sin convertir."""
    try:
        with open(ruta, newline="", encoding="utf-8-sig") as f:
            filas = [fila for fila in csv.reader(f) if fila]
    except OSError as e:
        error(f"no se pudo leer {ruta}: {e}")
    except UnicodeDecodeError:
        error(f"{ruta} no está en UTF-8")

    cabecera = None
    for i, fila in enumerate(filas):
        nombres = [c.strip().lower() for c in fila]
        if "frametime_ms" in nombres or "frametime" in nombres:
            cabecera = i
            break
    if cabecera is None:
        error(f"{ruta}: no hay ninguna columna 'frametime' ni 'frametime_ms'")

    nombres = [c.strip().lower() for c in filas[cabecera]]
    normalizado = "frametime_ms" in nombres
    col_ft = nombres.index("frametime_ms" if normalizado else "frametime")
    col_pasada = nombres.index("pasada") if "pasada" in nombres else None
    col_elapsed = nombres.index("elapsed") if "elapsed" in nombres else None

    tiempos, transcurrido = [], []
    for fila in filas[cabecera + 1:]:
        if len(fila) <= col_ft:
            continue
        if col_pasada is not None and pasada_pedida and fila[col_pasada].strip().upper() != pasada_pedida:
            continue
        try:
            v = float(fila[col_ft])
        except ValueError:
            continue
        if not math.isfinite(v) or v <= 0:
            continue
        tiempos.append(v)
        if col_elapsed is not None and len(fila) > col_elapsed:
            try:
                transcurrido.append(float(fila[col_elapsed]))
            except ValueError:
                pass

    formato = "normalizado" if normalizado else "mangohud"
    if len(transcurrido) != len(tiempos):
        transcurrido = []
    return tiempos, transcurrido, formato


def detectar_unidad(tiempos):
    """Un fotograma típico dura entre 1 y 1000 ms. Elige la unidad que lo cumple."""
    mediana = statistics.median(tiempos)
    for unidad in ("ms", "us", "ns"):
        if 0.5 <= mediana * FACTOR_A_MS[unidad] <= 2000:
            return unidad
    return "ms"


def cobertura(tiempos_ms, transcurrido):
    """Relación entre el intervalo de reloj cubierto y la suma de los tiempos.

    Cerca de 1: hay una fila por fotograma. Mucho mayor que 1: el registro es un
    muestreo y no contiene todos los fotogramas. None si no hay columna de reloj.
    """
    if len(transcurrido) < 2:
        return None
    intervalo = transcurrido[-1] - transcurrido[0]
    suma = sum(tiempos_ms[1:])
    if intervalo <= 0 or suma <= 0:
        return None
    mejor = None
    for factor in FACTOR_A_MS.values():
        r = intervalo * factor / suma
        if mejor is None or abs(math.log(r)) < abs(math.log(mejor)):
            mejor = r
    return mejor


def estadisticas(t):
    n = len(t)
    orden = sorted(t)
    suma = sum(t)
    p99 = orden[max(0, math.ceil(0.99 * n) - 1)]
    return {
        "fotogramas": n,
        "duracion_s": round(suma / 1000, 3),
        "fps_medios": round(1000 * n / suma, 2),
        "frametime_medio_ms": round(suma / n, 3),
        "p99_ms": round(p99, 3),
        "pausa_maxima_ms": round(orden[-1], 3),
        "sobre_33ms": sum(1 for v in t if v > 1000 / 30),
        "sobre_100ms": sum(1 for v in t if v > 100),
    }


def exportar(ruta, pasada, tiempos_ms, t0, anadir):
    modo = "a" if anadir else "w"
    try:
        with open(ruta, modo, newline="", encoding="utf-8") as f:
            w = csv.writer(f)
            if not anadir:
                w.writerow(["pasada", "t_ms", "frametime_ms"])
            t = -t0
            for v in tiempos_ms:
                t += v
                w.writerow([pasada, f"{t:.3f}", f"{v:.3f}"])
    except OSError as e:
        error(f"no se pudo escribir {ruta}: {e}")


def main():
    for flujo in (sys.stdout, sys.stderr):
        try:
            flujo.reconfigure(encoding="utf-8")
        except (AttributeError, ValueError):
            pass
    ap = argparse.ArgumentParser(
        description="Estadísticas de un registro de tiempos por fotograma.",
        epilog="Códigos de salida: 0 correcto, 2 uso o archivo no válido, 3 registro muestreado.")
    ap.add_argument("registro", help="CSV de MangoHud o en formato normalizado")
    ap.add_argument("--unidad", choices=["auto", "ms", "us", "ns"], default="auto",
                    help="unidad de la columna de tiempos (por defecto se deduce)")
    ap.add_argument("--pasada", choices=["A", "B"],
                    help="pasada a leer de un CSV normalizado, o etiqueta al exportar")
    ap.add_argument("--exportar", metavar="CSV", help="escribe la pasada en formato normalizado")
    ap.add_argument("--anadir", action="store_true", help="con --exportar, añade al archivo en vez de crearlo")
    ap.add_argument("--t0", type=float, default=0.0,
                    help="milisegundos desde el inicio del registro que pasan a ser el cero al exportar")
    ap.add_argument("--json", action="store_true", help="salida en JSON")
    ap.add_argument("--forzar", action="store_true", help="continúa aunque el registro parezca muestreado")
    args = ap.parse_args()

    if args.exportar and not args.pasada:
        error("--exportar necesita --pasada A o --pasada B")

    # Al exportar, --pasada es la etiqueta de salida, no un filtro de lectura.
    tiempos, transcurrido, formato = leer(args.registro, None if args.exportar else args.pasada)
    if len(tiempos) < 2:
        error(f"{args.registro}: hacen falta al menos dos fotogramas válidos")

    unidad = "ms" if formato == "normalizado" else args.unidad
    if unidad == "auto":
        unidad = detectar_unidad(tiempos)
    tiempos_ms = [v * FACTOR_A_MS[unidad] for v in tiempos]

    cob = cobertura(tiempos_ms, transcurrido)
    muestreado = cob is not None and cob > 1.25
    if muestreado:
        print(f"Aviso: el registro cubre {cob:.1f} veces más tiempo que la suma de sus fotogramas.\n"
              "No tiene una fila por fotograma: es un muestreo. Con él no se pueden calcular\n"
              "P99 ni pausas reales. Revisa log_interval en MangoHud.conf.", file=sys.stderr)
        if not args.forzar:
            sys.exit(3)

    res = estadisticas(tiempos_ms)
    res["unidad_origen"] = unidad
    res["una_fila_por_fotograma"] = None if cob is None else not muestreado

    if args.exportar:
        exportar(args.exportar, args.pasada, tiempos_ms, args.t0, args.anadir)

    if args.json:
        print(json.dumps(res, ensure_ascii=False, indent=2))
    else:
        comprobado = {None: "sin comprobar (el registro no trae reloj)",
                      True: "sí", False: "NO (muestreo)"}[res["una_fila_por_fotograma"]]
        print(f"Registro:              {args.registro}")
        print(f"Fotogramas:            {res['fotogramas']}")
        print(f"Duración:              {res['duracion_s']} s")
        print(f"FPS medios:            {res['fps_medios']}")
        print(f"Tiempo medio:          {res['frametime_medio_ms']} ms")
        print(f"P99 del tiempo:        {res['p99_ms']} ms")
        print(f"Pausa máxima:          {res['pausa_maxima_ms']} ms")
        print(f"Fotogramas > 33,3 ms:  {res['sobre_33ms']}")
        print(f"Fotogramas > 100 ms:   {res['sobre_100ms']}")
        print(f"Unidad de origen:      {unidad}")
        print(f"Una fila por fotograma: {comprobado}")
        if args.exportar:
            print(f"Exportado como pasada {args.pasada} en {args.exportar}")


if __name__ == "__main__":
    main()
