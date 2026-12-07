"""Extrae producción, ley, costos, inversión, productividad y precio BML canónicos.

Uso: python3 scripts/extrae_cochilco.py [--check]
Lee valores publicados/cachés del XLSX; nunca evalúa ni modifica sus fórmulas.
"""
import argparse
import csv
import hashlib
import json
import re
from pathlib import Path
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET
from zipfile import ZipFile

RAIZ = Path(__file__).resolve().parents[1]
CANONICO = RAIZ / "data_raw/cochilco/Base-de-Datos-Anuario-de-Estadisticas-Cochilco-2000-2025.xlsx"
SALIDA = RAIZ / "data/cochilco"
NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
ARCHIVOS = (
    "produccion_mundial_chile_2000_2025.csv",
    "produccion_faenas_2000_2025.csv",
    "costo_unitario_empresa_2005_2025.csv",
    "precio_cobre_anual_2000_2025.csv",
    "produccion_empresas_2000_2025.csv",
    "ley_mineral_2000_2025.csv",
    "inversion_empresa_2001_2025.csv",
    "productividad_empresa_2005_2025.csv",
    "extraccion_anuario_2000_2025.json",
)
HOJAS = {"Tabla 8.1", "Tabla 2.3", "Tabla 2.4", "Tabla 2.5", "Tabla 2.6", "Tabla 5.1", "Tabla 8.21"}
# En la Tabla 2.5 los agregados GMP-10 traen 0 en 2019-2022 sin observación
# asociada; se conserva el publicado y se trata el índice como faltante.
CEROS_SIN_DATO = {"GMP-10 (5)", "GMP-10 + Codelco"}


def numero(valor):
    if valor is None or str(valor).strip().lower() in {"", "n.d.", "n.a.", "-"}:
        return None
    import math
    resultado = float(valor)
    if not math.isfinite(resultado) or resultado < 0:
        raise ValueError(f"Producción inválida: {valor!r}")
    return resultado


def leer_tablas():
    metadata = json.loads((CANONICO.parent / "fuente_anuario_2000_2025.json").read_text())
    sha = hashlib.sha256(CANONICO.read_bytes()).hexdigest()
    if sha != metadata["sha256"]:
        raise ValueError("El Excel no coincide con el SHA-256 de la fuente canónica.")
    with ZipFile(CANONICO) as libro:
        cadenas = ["".join(si.itertext()) for si in
                   ET.fromstring(libro.read("xl/sharedStrings.xml")).findall("m:si", NS)]
        relaciones = {r.attrib["Id"]: r.attrib["Target"].lstrip("/") for r in
                      ET.fromstring(libro.read("xl/_rels/workbook.xml.rels"))}
        hojas = ET.fromstring(libro.read("xl/workbook.xml")).find("m:sheets", NS)
        tablas = {}
        for hoja in hojas:
            nombre = hoja.attrib["name"]
            if nombre not in HOJAS:
                continue
            rel = hoja.attrib["{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"]
            ruta = relaciones[rel]
            if not ruta.startswith("xl/"):
                ruta = "xl/" + ruta
            celdas = {}
            for celda in ET.fromstring(libro.read(ruta)).findall("m:sheetData/m:row/m:c", NS):
                valor = celda.find("m:v", NS)
                tipo = celda.attrib.get("t")
                if tipo == "s" and valor is not None:
                    texto = cadenas[int(valor.text)]
                elif tipo == "inlineStr":
                    texto = "".join(celda.find("m:is", NS).itertext())
                else:
                    texto = valor.text if valor is not None else None
                celdas[celda.attrib["r"]] = texto
            tablas[nombre] = celdas
    if set(tablas) != HOJAS:
        raise ValueError("Faltan las tablas esperadas del Anuario.")
    return tablas, sha


def extraer_costo_unitario(tabla):
    """Índice de costo total unitario real por empresa, base 2005 = 100."""
    columnas = {ref[:-1]: int(v) for ref, v in tabla.items()
                if ref.endswith("7") and ref[:-1].isalpha() and v and v.isdigit()}
    if list(columnas.values()) != list(range(2005, 2026)):
        raise ValueError("La cabecera debe contener todos los años de 2005 a 2025.")
    if "2005" not in tabla.get("A5", ""):
        raise ValueError("Base del índice de costos inesperada.")
    etiquetas = {}
    for ref, valor in tabla.items():
        columna, fila = re.fullmatch(r"([A-Z]+)(\d+)", ref).groups()
        if columna == "A" and valor and valor.strip():
            etiquetas[int(fila)] = valor.strip()
    cuerpo = {fila: texto for fila, texto in etiquetas.items() if 8 <= fila <= 20}
    if len(cuerpo) != 13:
        raise ValueError("Se esperaban las 13 filas de empresas del índice de costos.")
    registros, ceros = [], []
    for fila in sorted(cuerpo):
        publicada = re.sub(r"\s*\(\d\)\s*$", "", cuerpo[fila]).strip()
        for columna, anio in columnas.items():
            celda = f"{columna}{fila}"
            valor = numero(tabla.get(celda))
            valor = None if valor is None else round(valor, 6)
            indice = valor
            if valor == 0 and cuerpo[fila] in CEROS_SIN_DATO:
                ceros.append(celda)
                indice = None
            registros.append(dict(
                empresa=publicada, anio=anio, indice=indice,
                valor_publicado=(tabla.get(celda) or "").strip(),
                unidad="índice de costo unitario real (2005=100)",
                fuente_archivo=CANONICO.name, fuente_hoja="Tabla 2.5", fuente_celda=celda,
                etiqueta_fuente=cuerpo[fila],
            ))
    return registros, ceros, etiquetas


def columnas_anuales(tabla, unidad_requerida=("miles de tm", "fino"), desde=2000):
    columnas = {ref[:-1]: int(v) for ref, v in tabla.items()
                if ref.endswith("7") and ref[:-1].isalpha() and v and v.isdigit()}
    if list(columnas.values()) != list(range(desde, 2026)):
        raise ValueError(f"La cabecera debe contener todos los años de {desde} a 2025.")
    unidad = tabla.get("A5", "").lower()
    if not all(texto in unidad for texto in unidad_requerida):
        raise ValueError("Unidad inesperada en la tabla anual.")
    return columnas


def fila_rotulada(tabla, etiqueta):
    filas = [int(ref[1:]) for ref, v in tabla.items()
             if ref.startswith("A") and ref[1:].isdigit() and v and v.strip() == etiqueta]
    if len(filas) != 1:
        raise ValueError(f"No se encontró una fila única para {etiqueta!r}.")
    return filas[0]


def guardar_csv(ruta, filas):
    with ruta.open("w", newline="", encoding="utf-8") as archivo:
        escritor = csv.DictWriter(archivo, fieldnames=list(filas[0]))
        escritor.writeheader()
        escritor.writerows(filas)


def extraer_produccion_empresas(tabla):
    """Niveles publicados y suma minera explícita de Anglo American Sur."""
    mapeo = {
        "codelco": ("CODELCO (1)",), "escondida": ("Escondida",),
        "collahuasi": ("Collahuasi",), "anglo_sur": ("Los Bronces", "El Soldado"),
        "chile": ("TOTAL PRODUCCIÓN / TOTAL PRODUCTION",),
    }
    columnas = columnas_anuales(tabla)
    registros = []
    for empresa, etiquetas in mapeo.items():
        filas = [fila_rotulada(tabla, etiqueta) for etiqueta in etiquetas]
        for columna, anio in columnas.items():
            celdas = [f"{columna}{fila}" for fila in filas]
            valores = [numero(tabla.get(celda)) for celda in celdas]
            produccion = None if any(v is None for v in valores) else sum(valores)
            registros.append(dict(
                empresa=empresa, anio=anio, produccion=produccion,
                unidad="miles TM cobre fino", fuente="COCHILCO",
                fuente_archivo=CANONICO.name, fuente_hoja="Tabla 2.3",
                fuente_celda="+".join(celdas), etiqueta_fuente=" + ".join(etiquetas),
                valor_publicado="+".join((tabla.get(c) or "").strip() for c in celdas),
                metodo="suma_faenas" if len(filas) > 1 else "publicado",
            ))
    return registros


def extraer_series_publicadas(tabla, hoja, mapeo, clave, variable, unidad,
                             unidad_requerida, desde):
    """Extrae series rotuladas sin conversión, redondeo, rebases ni empalmes."""
    columnas = columnas_anuales(tabla, unidad_requerida, desde)
    registros = []
    for identificador, etiqueta in mapeo.items():
        fila = fila_rotulada(tabla, etiqueta)
        for columna, anio in columnas.items():
            celda = f"{columna}{fila}"
            registros.append({
                clave: identificador, "anio": anio, variable: numero(tabla.get(celda)),
                "unidad": unidad, "fuente": "COCHILCO", "fuente_archivo": CANONICO.name,
                "fuente_hoja": hoja, "fuente_celda": celda, "etiqueta_fuente": etiqueta,
                "valor_publicado": (tabla.get(celda) or "").strip(), "metodo": "publicado",
            })
    return registros


def notas_tabla(tabla, primera_fila):
    return [v for ref, v in tabla.items() if ref.startswith("A") and ref[1:].isdigit()
            and int(ref[1:]) >= primera_fila and v]


def extraer(destino=SALIDA):
    tablas, sha = leer_tablas()
    mundial = tablas["Tabla 8.1"]
    faenas = tablas["Tabla 2.3"]
    columnas_mundo = columnas_anuales(mundial)
    columnas_faenas = columnas_anuales(faenas)
    fila_mundo = fila_rotulada(mundial, "TOTAL MUNDIAL / WORLD TOTAL")
    fila_chile = fila_rotulada(mundial, "Chile / Chile")
    ultima_fila = fila_rotulada(faenas, "TOTAL PRODUCCIÓN / TOTAL PRODUCTION")
    fila_rotulada(faenas, "CODELCO (1)")
    registros_mundo = []
    for columna, anio in columnas_mundo.items():
        celda_mundo, celda_chile = f"{columna}{fila_mundo}", f"{columna}{fila_chile}"
        registros_mundo.append(dict(
            anio=anio, produccion_mundial=numero(mundial.get(celda_mundo)),
            produccion_chile=numero(mundial.get(celda_chile)),
            unidad="miles TM cobre fino",
            fuente_archivo=CANONICO.name, fuente_hoja="Tabla 8.1",
            celda_mundial=celda_mundo, celda_chile=celda_chile,
        ))
    registros_faenas = []
    for fila in range(8, ultima_fila + 1):
        item = (faenas.get(f"A{fila}") or "").strip()
        if not item or item == "OTROS PRODUCTORES / OTHER PRODUCERS":
            continue
        for columna, anio in columnas_faenas.items():
            celda = f"{columna}{fila}"
            registros_faenas.append(dict(
                item=item, anio=anio, valor=numero(faenas.get(celda)),
                unidad="miles TM cobre fino", fuente="COCHILCO",
                fuente_archivo=CANONICO.name, fuente_hoja="Tabla 2.3", fuente_celda=celda,
            ))
    costos, ceros, etiquetas_costos = extraer_costo_unitario(tablas["Tabla 2.5"])
    precios = tablas["Tabla 8.21"]
    columnas_precio = columnas_anuales(precios, ("centavos", "libra"))
    fila_bml = fila_rotulada(precios, "Bolsa de Metales de Londres / London Metal Exchange (1)")
    fila_promedio = fila_bml + 3
    if precios.get(f"A{fila_promedio}", "").strip() != "Promedio anual / Annual average":
        raise ValueError("No se encontró el promedio anual de la BML.")
    registros_precio = [dict(
        anio=anio, serie="bml_c_us_lb", valor=numero(precios.get(f"{columna}{fila_promedio}")),
        unidad="cUS$/lb", fuente="COCHILCO / LME", fuente_archivo=CANONICO.name,
        fuente_hoja="Tabla 8.21", fuente_celda=f"{columna}{fila_promedio}",
        etiqueta_fuente="Bolsa de Metales de Londres: promedio anual",
    ) for columna, anio in columnas_precio.items()]
    empresas = extraer_produccion_empresas(faenas)
    ley = extraer_series_publicadas(
        tablas["Tabla 2.4"], "Tabla 2.4", {
            "concentradora": "Concentradora / Concentrator plant",
            "lixiviacion_heap": "Lixiviación en pilas / Heap leach",
            "lixiviacion_dump_rom": "Lixiviación ROM y/o dump / ROM and/or dump leach",
            "promedio_chile": "Promedio Chile / Chile average",
        }, "proceso", "ley_pct", "%", ("%",), 2000,
    )
    mapeo_empresas = {"codelco": "Codelco", "escondida": "Escondida",
                       "collahuasi": "Collahuasi", "anglo_sur": "Anglo American Sur"}
    inversion = extraer_series_publicadas(
        tablas["Tabla 5.1"], "Tabla 5.1", mapeo_empresas, "empresa", "inversion",
        "millones USD corrientes", ("millones", "us$", "corrientes"), 2001,
    )
    productividad = extraer_series_publicadas(
        tablas["Tabla 2.6"], "Tabla 2.6", mapeo_empresas, "empresa", "indice",
        "índice de productividad de dotación propia (2005=100)", ("2005", "100"), 2005,
    )
    destino = Path(destino)
    destino.mkdir(parents=True, exist_ok=True)
    derivados = [registros_mundo, registros_faenas, costos, registros_precio,
                 empresas, ley, inversion, productividad]
    for nombre, filas in zip(ARCHIVOS[:-1], derivados):
        guardar_csv(destino / nombre, filas)
    informe = {
        "fuente": str(CANONICO.relative_to(RAIZ)), "sha256_fuente": sha,
        "script": "scripts/extrae_cochilco.py", "desde": 2000, "hasta": 2025,
        "unidades_publicadas": {nombre: tabla["A5"] for nombre, tabla in tablas.items()},
        "derivados": {nombre: {"filas": len(filas),
                               "sha256": hashlib.sha256((destino / nombre).read_bytes()).hexdigest()}
                      for nombre, filas in zip(ARCHIVOS[:-1], derivados)},
        "notas_tabla_8_21": [v for ref, v in precios.items()
                             if ref.startswith("A") and ref[1:].isdigit()
                             and int(ref[1:]) >= 43 and v],
        "notas_tabla_8_1": [v for ref, v in mundial.items()
                            if ref.startswith("A") and ref[1:].isdigit()
                            and int(ref[1:]) > fila_mundo and v],
        "notas_tabla_2_3": [v for ref, v in faenas.items()
                            if ref.startswith("A") and ref[1:].isdigit()
                            and int(ref[1:]) > ultima_fila and v],
        "tabla_2_5": {
            "titulo": etiquetas_costos.get(3), "base": "2005 = 100",
            "notas": [texto for fila, texto in sorted(etiquetas_costos.items()) if fila >= 22],
            "ceros_tratados_como_faltantes": ceros,
            "criterio_ceros": "Valor publicado 0 se conserva en valor_publicado; "
                              "el índice se deja vacío cuando el agregado no tiene observación.",
        },
        "produccion_empresas": {
            "unidad": "miles TM cobre fino", "desde": 2000, "hasta": 2025,
            "filas_tabla_2_3": {"codelco": [8], "escondida": [18], "collahuasi": [19],
                                  "anglo_sur": [25, 35], "chile": [47]},
            "anglo_sur": {
                "metodo": "Suma derivada de Los Bronces y El Soldado, sin ponderar por propiedad; "
                          "no incluye producción de fundición. Si falta un componente, la suma es faltante.",
                "evidencia_registro_local": "observatorio_minero/src/empresas_cmf.yaml, líneas 93-102; "
                                            "RUT 77762940, ANGLO AMERICAN SUR S.A. "
                                            "(EX MINERA SUR ANDES LTDA.); operaciones: Los Bronces, El Soldado, Chagres.",
                "alcance_evidencia": "Registro local inspeccionado al definir el mapping; "
                                     "no se consulta el repositorio hermano durante la extracción.",
            },
            "denominador_chile": "Fila 47 de Tabla 2.3 para empresa/Chile; fila 16 de Tabla 8.1 "
                                  "para Chile/mundo. Se conservan las diferencias publicadas entre tablas.",
        },
        "tabla_2_4": {
            "titulo": tablas["Tabla 2.4"]["A3"], "unidad": "%", "desde": 2000, "hasta": 2025,
            "alcance": "Ley nacional por proceso, no por empresa; porcentaje publicado sin multiplicar por 100.",
            "notas": notas_tabla(tablas["Tabla 2.4"], 14),
            "faltantes": [r["fuente_celda"] for r in ley if r["ley_pct"] is None],
        },
        "tabla_5_1": {
            "titulo": tablas["Tabla 5.1"]["A3"], "unidad": "millones USD corrientes",
            "desde": 2001, "hasta": 2025, "conversion": "Ninguna; conserva millones de US$ corrientes.",
            "notas": notas_tabla(tablas["Tabla 5.1"], 53),
        },
        "tabla_2_6": {
            "titulo": tablas["Tabla 2.6"]["A3"], "base": "2005 = 100", "desde": 2005, "hasta": 2025,
            "alcance": "Productividad laboral de dotación propia; no incluye contratistas. "
                       "Anglo American Sur conserva sus faltantes 2005-2007, sin empalmar Anglo American Chile.",
            "notas": notas_tabla(tablas["Tabla 2.6"], 23),
            "faltantes": [r["fuente_celda"] for r in productividad if r["indice"] is None],
        },
        "criterios": ["Valores publicados; no se evalúan fórmulas del Excel.",
                      "Faltantes conservados y ceros preservados; sin interpolación.",
                      "Filas publicadas de empresa, divisiones y total nacional se conservan separadas; "
                      "la suma derivada de Anglo American Sur se documenta en su archivo empresarial.",
                      "Sin empalme con las ediciones históricas anteriores."],
    }
    (destino / ARCHIVOS[-1]).write_text(json.dumps(informe, ensure_ascii=False, indent=2) + "\n")
    return informe


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Comprueba que los derivados reproduzcan el Excel.")
    args = parser.parse_args()
    if args.check:
        with TemporaryDirectory() as temporal:
            extraer(Path(temporal))
            for nombre in ARCHIVOS:
                if not (SALIDA / nombre).exists() or (SALIDA / nombre).read_bytes() != (Path(temporal) / nombre).read_bytes():
                    raise SystemExit(f"Derivado ausente o desactualizado: {nombre}")
        print("Derivados COCHILCO verificados contra el Excel canónico.")
    else:
        informe = extraer()
        print("COCHILCO 2000–2025: " + ", ".join(f"{p}: {v['filas']} filas" for p, v in informe["derivados"].items()))
