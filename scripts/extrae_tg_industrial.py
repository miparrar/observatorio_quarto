"""Extrae los valores guardados de la referencia no minera, sin evaluar vínculos.

Uso: python3 scripts/extrae_tg_industrial.py [--check]
"""
import argparse
import csv
import hashlib
import json
import math
from pathlib import Path
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET
from zipfile import ZipFile

RAIZ = Path(__file__).resolve().parents[1]
FUENTE = RAIZ / "data_raw/referencias/TG Codelco.xlsx"
SALIDA = RAIZ / "data/referencias"
ARCHIVOS = ("tg_industrial_1999_2024.csv", "extraccion_tg_industrial.json")
NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}


def extraer(destino=SALIDA):
    meta = json.loads((FUENTE.parent / "fuente_tg_industrial.json").read_text())
    sha = hashlib.sha256(FUENTE.read_bytes()).hexdigest()
    if sha != meta["sha256"]:
        raise ValueError("El Excel no coincide con la fuente documentada.")
    with ZipFile(FUENTE) as libro:
        cadenas = ["".join(s.itertext()) for s in
                   ET.fromstring(libro.read("xl/sharedStrings.xml")).findall("m:si", NS)]
        rels = {r.attrib["Id"]: r.attrib["Target"].lstrip("/") for r in
                ET.fromstring(libro.read("xl/_rels/workbook.xml.rels"))}
        hojas = ET.fromstring(libro.read("xl/workbook.xml")).find("m:sheets", NS)
        hoja = next(h for h in hojas if h.attrib["name"] == meta["hoja"])
        ruta = rels[hoja.attrib["{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"]]
        if not ruta.startswith("xl/"):
            ruta = "xl/" + ruta
        celdas = {c.attrib["r"]: c for c in
                  ET.fromstring(libro.read(ruta)).findall("m:sheetData/m:row/m:c", NS)}

        def valor(ref):
            celda = celdas.get(ref)
            if celda is None:
                return None
            v = celda.find("m:v", NS)
            if v is None or v.text is None:
                return None
            return cadenas[int(v.text)] if celda.attrib.get("t") == "s" else v.text

        if valor("K1") != meta["etiqueta_fuente"]:
            raise ValueError("La etiqueta de la referencia no coincide con la documentada.")
        registros = []
        filas = sorted({int(ref[1:]) for ref in celdas if ref.startswith("A") and ref[1:].isdigit()})
        for fila in filas:
            try:
                anio = float(valor(f"A{fila}"))
            except (ValueError, TypeError):
                continue  # Encabezados y estadísticos no son observaciones anuales.
            if not math.isfinite(anio) or not anio.is_integer() or not 1900 <= anio <= 2100:
                continue
            celda = f"K{fila}"
            texto = valor(celda)
            if texto is None or not texto.strip():
                continue  # En 2025 la celda está vacía; no se extrapola.
            tasa = float(texto)
            if not math.isfinite(tasa):
                raise ValueError(f"Valor no finito en {celda}.")
            formula = celdas[celda].find("m:f", NS)
            registros.append(dict(
                anio=int(anio), tg_industrial=tasa, unidad="razón",
                fuente_archivo=FUENTE.name, fuente_hoja=meta["hoja"], fuente_celda=celda,
                celda_anio=f"A{fila}", formula_fuente=formula.text if formula is not None else "",
                etiqueta_fuente=meta["etiqueta_fuente"],
            ))
    desde, hasta = meta["cobertura"]
    if [r["anio"] for r in registros] != list(range(desde, hasta + 1)):
        raise ValueError("La cobertura extraída no coincide con los años documentados.")
    destino = Path(destino)
    destino.mkdir(parents=True, exist_ok=True)
    with (destino / ARCHIVOS[0]).open("w", newline="", encoding="utf-8") as f:
        escritor = csv.DictWriter(f, fieldnames=list(registros[0]))
        escritor.writeheader()
        escritor.writerows(registros)
    informe = {
        "fuente": str(FUENTE.relative_to(RAIZ)), "sha256_fuente": sha,
        "hoja": meta["hoja"], "etiqueta_fuente": meta["etiqueta_fuente"],
        "desde": desde, "hasta": hasta, "observaciones": len(registros),
        "unidad": "razón", "conversion_presentacion": "valor * 100 para mostrar porcentaje",
        "tipo_dato": meta["tipo_dato"], "limitacion": meta["limitacion"],
        "derivado": ARCHIVOS[0],
        "sha256_derivado": hashlib.sha256((destino / ARCHIVOS[0]).read_bytes()).hexdigest(),
    }
    (destino / ARCHIVOS[1]).write_text(json.dumps(informe, ensure_ascii=False, indent=2) + "\n")
    return informe


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if args.check:
        with TemporaryDirectory() as carpeta:
            extraer(Path(carpeta))
            for nombre in ARCHIVOS:
                if not (SALIDA / nombre).exists() or (SALIDA / nombre).read_bytes() != (Path(carpeta) / nombre).read_bytes():
                    raise SystemExit(f"Derivado ausente o desactualizado: {nombre}")
        print("TG industrial verificada contra los valores guardados del Excel.")
    else:
        resultado = extraer()
        print(f"TG industrial: {resultado['observaciones']} observaciones, {resultado['desde']}–{resultado['hasta']}.")
