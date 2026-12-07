import csv
import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from scripts.extrae_tg_industrial import FUENTE, extraer


class TgIndustrialTest(unittest.TestCase):
    def test_serie_larga_y_celdas_originales(self):
        sha = hashlib.sha256(FUENTE.read_bytes()).hexdigest()
        with TemporaryDirectory() as carpeta:
            destino = Path(carpeta)
            extraer(destino)
            with (destino / "tg_industrial_1999_2024.csv").open() as f:
                rows = list(csv.DictReader(f))
            self.assertEqual([int(r["anio"]) for r in rows], list(range(1999, 2025)))
            self.assertAlmostEqual(float(rows[0]["tg_industrial"]), 0.13397102602054445)
            self.assertAlmostEqual(float(rows[-1]["tg_industrial"]), 0.09776033085564827)
            self.assertEqual(rows[0]["fuente_celda"], "K2")
            self.assertEqual(rows[-1]["fuente_celda"], "K27")
            self.assertTrue(all("TGnoMin" in r["formula_fuente"] for r in rows))
            self.assertEqual({r["unidad"] for r in rows}, {"razón"})
            primera = {p.name: p.read_bytes() for p in destino.iterdir()}
            extraer(destino)
            self.assertEqual(primera, {p.name: p.read_bytes() for p in destino.iterdir()})
        self.assertEqual(hashlib.sha256(FUENTE.read_bytes()).hexdigest(), sha)


if __name__ == "__main__":
    unittest.main()
