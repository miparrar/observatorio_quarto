import csv
import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from scripts import extrae_cochilco
from scripts.extrae_cochilco import CANONICO, extraer, numero


class ExtraccionCochilcoTest(unittest.TestCase):
    def test_valores_publicados_y_trazabilidad(self):
        original = hashlib.sha256(CANONICO.read_bytes()).hexdigest()
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            informe = extraer(destino)
            with (destino / "produccion_mundial_chile_2000_2025.csv").open() as f:
                mundo = list(csv.DictReader(f))
            self.assertEqual([int(r["anio"]) for r in mundo], list(range(2000, 2026)))
            self.assertAlmostEqual(float(mundo[-1]["produccion_mundial"]), 23538.4)
            self.assertAlmostEqual(float(mundo[-1]["produccion_chile"]), 5388.2)
            self.assertAlmostEqual(float(mundo[-3]["produccion_mundial"]), 22442.4)
            self.assertEqual(mundo[-1]["celda_mundial"], "AA54")
            self.assertEqual(mundo[-1]["celda_chile"], "AA16")
            self.assertEqual(mundo[-1]["unidad"], "miles TM cobre fino")
            self.assertIn("Miles de TM", informe["unidades_publicadas"]["Tabla 8.1"])
            self.assertTrue(any("WBMS" in nota for nota in informe["notas_tabla_8_1"]))
            self.assertTrue(any("Datos no disponibles" in nota for nota in informe["notas_tabla_8_1"]))
            with (destino / "produccion_faenas_2000_2025.csv").open() as f:
                faenas = list(csv.DictReader(f))
            codelco = [r for r in faenas if r["item"] == "CODELCO (1)"]
            self.assertEqual(len(codelco), 26)
            self.assertAlmostEqual(float(codelco[-1]["valor"]), 1307.2)
            self.assertEqual(codelco[-1]["fuente_celda"], "AA8")
            total = [r for r in faenas if r["item"] == "TOTAL PRODUCCIÓN / TOTAL PRODUCTION"]
            self.assertAlmostEqual(float(total[-1]["valor"]), 5388.2)
            claves = {(r["item"], r["anio"]) for r in faenas}
            self.assertEqual(len(claves), len(faenas))
            primera = {p.name: p.read_bytes() for p in destino.iterdir()}
            extraer(destino)
            self.assertEqual(primera, {p.name: p.read_bytes() for p in destino.iterdir()})
        self.assertEqual(hashlib.sha256(CANONICO.read_bytes()).hexdigest(), original)

    def test_indice_costos_unitarios(self):
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            informe = extraer(destino)
            with (destino / "costo_unitario_empresa_2005_2025.csv").open() as f:
                costos = list(csv.DictReader(f))
        self.assertEqual(len(costos), 273)
        self.assertEqual(sorted({int(r["anio"]) for r in costos}), list(range(2005, 2026)))
        self.assertEqual(len({r["empresa"] for r in costos}), 13)
        codelco = sorted((r for r in costos if r["empresa"] == "Codelco"),
                         key=lambda r: int(r["anio"]))
        self.assertEqual(codelco[0]["indice"], "100.0")
        self.assertAlmostEqual(float(codelco[-1]["indice"]), 305.1)
        self.assertEqual(codelco[-1]["fuente_celda"], "V19")
        gmp = {int(r["anio"]): r for r in costos if r["empresa"] == "GMP-10"}
        for anio in (2019, 2020, 2021, 2022):
            self.assertEqual(gmp[anio]["indice"], "")
            self.assertEqual(gmp[anio]["valor_publicado"], "0")
        self.assertAlmostEqual(float(gmp[2023]["indice"]), 224.7)
        cerro = {int(r["anio"]): r for r in costos if r["empresa"] == "Cerro Colorado"}
        self.assertEqual(cerro[2025]["indice"], "")
        self.assertEqual(cerro[2025]["valor_publicado"], "n.a.")
        self.assertEqual(len(informe["tabla_2_5"]["ceros_tratados_como_faltantes"]), 8)
        self.assertIn("Tabla 2.5", informe["unidades_publicadas"])

    def test_precio_bml_promedio_anual(self):
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            informe = extraer(destino)
            with (destino / "precio_cobre_anual_2000_2025.csv").open() as f:
                precios = list(csv.DictReader(f))
        self.assertEqual([int(r["anio"]) for r in precios], list(range(2000, 2026)))
        self.assertEqual({r["serie"] for r in precios}, {"bml_c_us_lb"})
        self.assertEqual({r["unidad"] for r in precios}, {"cUS$/lb"})
        self.assertAlmostEqual(float(precios[0]["valor"]), 82.29)
        self.assertAlmostEqual(float(precios[-1]["valor"]), 451.09)
        self.assertEqual(precios[0]["fuente_celda"], "B12")
        self.assertEqual(precios[-1]["fuente_celda"], "AA12")
        self.assertTrue(any("Grade A" in n for n in informe["notas_tabla_8_21"]))

    def test_faltantes_ceros_y_celdas_invalidas(self):
        for valor in (None, "", "n.d.", "N.D.", "n.a.", "-"):
            self.assertIsNone(numero(valor))
        self.assertEqual(numero("0"), 0)
        self.assertEqual(numero("1307.2"), 1307.2)
        for valor in ("#REF!", "NaN", "-1", "texto"):
            with self.assertRaises(ValueError):
                numero(valor)

    def test_produccion_empresas_y_suma_anglo_trazable(self):
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            informe = extraer(destino)
            archivo = destino / "produccion_empresas_2000_2025.csv"
            self.assertTrue(archivo.exists(), "Falta la producción empresarial canónica")
            with archivo.open() as f:
                filas = list(csv.DictReader(f))
        self.assertEqual(len(filas), 130)
        claves = {(r["empresa"], int(r["anio"])): r for r in filas}
        self.assertEqual(len(claves), 130)
        for empresa, valor, celda in (
            ("codelco", 1307.2, "AA8"), ("escondida", 1345.1, "AA18"),
            ("collahuasi", 406.0, "AA19"), ("anglo_sur", 207.2, "AA25+AA35"),
            ("chile", 5388.2, "AA47"),
        ):
            self.assertAlmostEqual(float(claves[empresa, 2025]["produccion"]), valor)
            self.assertEqual(claves[empresa, 2025]["fuente_celda"], celda)
            self.assertEqual(claves[empresa, 2025]["unidad"], "miles TM cobre fino")
            self.assertEqual(sorted(y for e, y in claves if e == empresa), list(range(2000, 2026)))
        self.assertAlmostEqual(float(claves["anglo_sur", 2000]["produccion"]), 253.8)
        self.assertAlmostEqual(float(claves["chile", 2024]["produccion"]), 5505.9)
        self.assertEqual(claves["anglo_sur", 2025]["metodo"], "suma_faenas")
        self.assertEqual(claves["codelco", 2025]["metodo"], "publicado")
        self.assertIn("Los Bronces", claves["anglo_sur", 2025]["etiqueta_fuente"])
        self.assertIn("empresas_cmf.yaml", informe["produccion_empresas"]["anglo_sur"]["evidencia_registro_local"])

    def test_suma_anglo_propaga_faltantes_y_conserva_ceros(self):
        self.assertTrue(hasattr(extrae_cochilco, "extraer_produccion_empresas"),
                        "Falta el extractor empresarial con propagación de faltantes")
        tablas, _ = extrae_cochilco.leer_tablas()
        tabla = tablas["Tabla 2.3"].copy()
        tabla["B25"], tabla["C35"], tabla["D25"] = "n.d.", None, "0"
        filas = extrae_cochilco.extraer_produccion_empresas(tabla)
        anglo = {r["anio"]: r for r in filas if r["empresa"] == "anglo_sur"}
        self.assertIsNone(anglo[2000]["produccion"])
        self.assertIsNone(anglo[2001]["produccion"])
        self.assertAlmostEqual(anglo[2002]["produccion"], 68.4)

    def test_ley_nacional_publicada_por_proceso_sin_conversion(self):
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            informe = extraer(destino)
            archivo = destino / "ley_mineral_2000_2025.csv"
            self.assertTrue(archivo.exists(), "Falta la ley nacional de la edición canónica")
            with archivo.open() as f:
                filas = list(csv.DictReader(f))
        self.assertEqual(len(filas), 104)
        claves = {(r["proceso"], int(r["anio"])): r for r in filas}
        self.assertEqual(len(claves), 104)
        faltantes = [r for r in filas if not r["ley_pct"]]
        self.assertEqual([(r["proceso"], int(r["anio"])) for r in faltantes],
                         [("lixiviacion_dump_rom", y) for y in range(2000, 2007)])
        self.assertTrue(all(r["valor_publicado"] == "n.d." for r in faltantes))
        for proceso, valor, celda in (
            ("concentradora", 0.69, "AA8"), ("lixiviacion_heap", 0.45, "AA9"),
            ("lixiviacion_dump_rom", 0.29, "AA10"), ("promedio_chile", 0.58, "AA12"),
        ):
            self.assertAlmostEqual(float(claves[proceso, 2025]["ley_pct"]), valor)
            self.assertEqual(claves[proceso, 2025]["fuente_celda"], celda)
            self.assertEqual(claves[proceso, 2025]["unidad"], "%")
        self.assertAlmostEqual(float(claves["concentradora", 2018]["ley_pct"]), 0.73)
        self.assertTrue(any("ponderado" in n for n in informe["tabla_2_4"]["notas"]))

    def test_inversion_preserva_millones_usd_corrientes(self):
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            informe = extraer(destino)
            archivo = destino / "inversion_empresa_2001_2025.csv"
            self.assertTrue(archivo.exists(), "Falta la inversión empresarial publicada")
            with archivo.open() as f:
                filas = list(csv.DictReader(f))
        self.assertEqual(len(filas), 100)
        claves = {(r["empresa"], int(r["anio"])): r for r in filas}
        self.assertEqual(len(claves), 100)
        self.assertTrue(all(r["inversion"] for r in filas))
        for empresa, valor, celda in (
            ("codelco", 5072.6, "Z46"), ("escondida", 2307.9, "Z14"),
            ("collahuasi", 1456.9, "Z12"), ("anglo_sur", 369.9, "Z9"),
        ):
            self.assertAlmostEqual(float(claves[empresa, 2025]["inversion"]), valor)
            self.assertEqual(claves[empresa, 2025]["fuente_celda"], celda)
            self.assertEqual(claves[empresa, 2025]["unidad"], "millones USD corrientes")
            self.assertEqual(sorted(y for e, y in claves if e == empresa), list(range(2001, 2026)))
        self.assertAlmostEqual(float(claves["codelco", 2001]["inversion"]), 585.8)
        self.assertTrue(any("activos fijos" in n for n in informe["tabla_5_1"]["notas"]))

    def test_productividad_dotacion_propia_sin_empalme_anglo_chile(self):
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            informe = extraer(destino)
            archivo = destino / "productividad_empresa_2005_2025.csv"
            self.assertTrue(archivo.exists(), "Falta la productividad de dotación propia")
            with archivo.open() as f:
                filas = list(csv.DictReader(f))
        self.assertEqual(len(filas), 84)
        claves = {(r["empresa"], int(r["anio"])): r for r in filas}
        self.assertEqual(len(claves), 84)
        for anio in (2005, 2006, 2007):
            self.assertEqual(claves["anglo_sur", anio]["indice"], "")
            self.assertEqual(claves["anglo_sur", anio]["valor_publicado"], "n.a.")
        self.assertEqual(sum(not r["indice"] for r in filas), 3)
        self.assertAlmostEqual(float(claves["anglo_sur", 2008]["indice"]), 92.18224063757269)
        for empresa, valor, celda in (
            ("codelco", 84.8, "V20"), ("escondida", 77.8, "V14"),
            ("collahuasi", 46.5, "V12"), ("anglo_sur", 45.4, "V9"),
        ):
            self.assertAlmostEqual(float(claves[empresa, 2025]["indice"]), valor)
            self.assertEqual(claves[empresa, 2025]["fuente_celda"], celda)
            self.assertEqual(claves[empresa, 2025]["fuente_hoja"], "Tabla 2.6")
            self.assertEqual(sorted(y for e, y in claves if e == empresa), list(range(2005, 2026)))
        self.assertTrue(any("Anglo American Chile" in n for n in informe["tabla_2_6"]["notas"]))


if __name__ == "__main__":
    unittest.main()
