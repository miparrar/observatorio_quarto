# Fuentes versionadas para el dashboard

Esta carpeta contiene **copias de presentación de datos ya procesados**. El sitio Quarto imputa la ganancia normal como capital adelantado × TG industrial para el gráfico de renta, y conserva separados los datos financieros originales.

## Fuente canónica de COCHILCO

Desde el 6 de diciembre de 2026, la fuente canónica para las series contenidas en el Anuario 2000–2025 es [`data_raw/cochilco/Base-de-Datos-Anuario-de-Estadisticas-Cochilco-2000-2025.xlsx`](../data_raw/cochilco/Base-de-Datos-Anuario-de-Estadisticas-Cochilco-2000-2025.xlsx). Se conserva una copia binaria intacta del archivo de Descargas. Su procedencia, SHA-256, tablas identificadas y reglas de extracción están en [`fuente_anuario_2000_2025.json`](../data_raw/cochilco/fuente_anuario_2000_2025.json).

Las extracciones para el Observatorio deben leer esa copia y escribir los derivados en `data/cochilco/`, conservando unidades, faltantes y notas de cada tabla. La actualización debe conciliar el período completo cubierto por esta edición; cualquier empalme con datos anteriores a 2000 se documentará por separado.

La extracción de producción se reproduce con `python3 scripts/extrae_cochilco.py` desde la raíz del repositorio, sin dependencias externas. El comando `python3 scripts/extrae_cochilco.py --check` comprueba que los derivados coincidan con el Excel. Cada fila incluye la hoja y las celdas de origen; `cochilco/extraccion_anuario_2000_2025.json` registra las sumas SHA-256, la cobertura y las notas originales.

Los cuatro perfiles usan los mismos derivados canónicos 2000–2025. Los CSV históricos se preservan para trazabilidad; no se mezclan períodos de distintas ediciones.

## Copias de presentación incorporadas

La referencia no minera usada como TG industrial se conserva por separado en `referencias/tg_industrial_1999_2024.csv`: **26 años, 1999–2024**, expresados como razón y mostrados como porcentaje. Procede de `data_raw/referencias/TG Codelco.xlsx`, hoja `TG Todas las empresas`, celdas K2:K27; cada fila incluye el año, la celda y la fórmula original. Se reproduce con `python3 scripts/extrae_tg_industrial.py`; su informe está en `referencias/extraccion_tg_industrial.json`. Son valores guardados con vínculos al libro externo TGnoMin, cuyo cálculo original no está reconstruido. No se imputa 2025 ni se modifica el archivo financiero Harvard.

| Archivo | Procedencia | Cobertura y uso |
|---|---|---|
| `harvard/parte_01.csv` a `parte_06.csv` | `miparrar/observatorio_minero/data_harvard/computo_tasa_ganancia_empresas_mineras.csv` | 86 empresa-año; 4 empresas. Se reúnen por filas al leer. |
| `cochilco/produccion_mundial_chile_2000_2025.csv` | Excel canónico, Tabla 8.1. WBMS para los demás países y COCHILCO para Chile | 26 años, 2000–2025. Producción mundial y chilena en miles de TM de fino, con referencia a cada celda. |
| `cochilco/produccion_faenas_2000_2025.csv` | Excel canónico, Tabla 2.3 | 962 observaciones, 2000–2025: empresa Codelco, divisiones, otras faenas y total nacional, conservados como filas separadas. No se suman esas filas entre sí. Codelco incluye únicamente producción propia de sus divisiones, sin participaciones en El Abra, Anglo American Sur o Quebrada Blanca. |
| `cochilco/precio_cobre_anual_2000_2025.csv` | Excel canónico, Tabla 8.21, fila de promedio anual de la Bolsa de Metales de Londres | 26 años, 2000–2025, en centavos de USD/libra. Alimenta la comparación del precio BML con la TG bruta en índice común. No representa el precio de realización de cada empresa. |
| `cochilco/costo_unitario_empresa_2005_2025.csv` | Excel canónico, Tabla 2.5 | 273 observaciones, 2005–2025, 13 filas: 10 empresas de la GMP-10, Codelco y los agregados GMP-10 y GMP-10 + Codelco. Índice de costo total unitario real, base 2005 = 100, deflactado por PPI de EE.UU. `indice` queda vacío en los ceros 2019–2022 de GMP-10 y GMP-10 + Codelco; el valor publicado se conserva en `valor_publicado`. |
| `cochilco/produccion_empresas_2000_2025.csv` | Excel canónico, Tabla 2.3 | Producción de las cuatro empresas y total Chile, 2000–2025. Anglo American Sur suma explícitamente Los Bronces y El Soldado. |
| `cochilco/ley_mineral_2000_2025.csv` | Excel canónico, Tabla 2.4 | Ley nacional por proceso, 2000–2025; no es ley por empresa. |
| `cochilco/inversion_empresa_2001_2025.csv` | Excel canónico, Tabla 5.1 | Adquisición anual de activos fijos, millones de USD corrientes, 2001–2025. |
| `cochilco/productividad_empresa_2005_2025.csv` | Excel canónico, Tabla 2.6 | Índice publicado de productividad del trabajo propio, base 2005 = 100; Anglo Sur conserva faltantes 2005–2007. |
| `cochilco/produccion_cobre_empresa_anual.csv` | `observatorio_minero.contexto.produccion_cobre_empresa_anual` (MotherDuck; fuente original COCHILCO) | 262 observaciones de las cuatro empresas y total Chile, 1960–2025 según serie. Unidad: miles de toneladas métricas de cobre fino. |
| `cochilco/produccion_mundial_chile_historica.csv` | Hoja `Producción Cobre mina (transpuesto)` de la planilla `Producción mundial y chilena cobre de mina anual-1950` de Google Drive, fuente declarada World Metal Statistics / COCHILCO | 74 observaciones, 1950–2023; niveles mundial y chileno (miles TM) y participación chilena ya precalculada como proporción (0–1). |
| `cochilco/ley_mineral_por_proceso_2009_2018.csv` | COCHILCO, *Anuario de estadísticas del cobre y otros minerales 2018*, Tabla 48, consultada en la hoja homónima del Google Sheet `ANUARIO 2018_Final (10julio2019) Indice` | 40 observaciones, 2009–2018: promedio Chile, concentradora, lixiviación heap y ROM/dump. Unidad: ley promedio (%). No son promedios por empresa ni mundial. |
| `cochilco/precio_cobre_anual.csv` | `observatorio_minero.contexto.precio_cobre_anual` (MotherDuck; fuente original COCHILCO) | Precio BML y Comex nominales, según cobertura. Unidad: centavos de USD/libra. No sustituye el precio de realización por empresa. |
| `financiero/endeudamiento.csv` | `observatorio_minero.financiero.endeudamiento` (MotherDuck) | Deuda precalculada de Codelco y Escondida; no hay filas equivalentes para las otras dos empresas en esta fuente. |
| `empresas/propiedad.csv` | `miparrar/observatorio_minero/src/empresas.yaml` | Composición accionaria declarada para Codelco, Escondida y Collahuasi; no incluye serie temporal ni Anglo American Sur. |

**Diferencia entre versiones Harvard:** el ZIP `entrega_harvard_tasa_ganancia.zip` guardado en Google Drive contiene un CSV de **32 variables**; el archivo que estaba en el repositorio de procesamiento al integrar el dashboard contenía **35 variables**, incorporando `tg_industrial`, `renta_tierra_tasa` y `renta_tierra`. La versión de la rama Quarto corresponde a **la del repositorio**, no a una copia binaria del ZIP. No se ha supuesto que ambas versiones sean idénticas.

La integración sigue siendo parcial respecto del documento de 21 gráficos. Las tablas 2.3, 2.4, 2.5, 2.6, 5.1, 8.1 y 8.21 alimentan los perfiles. La ganancia normal del gráfico 6 se imputa con el capital adelantado anual de Harvard y la misma TG industrial no minera para todas las empresas. La brecha es ganancia bruta menos ganancia normal; no se presenta como la renta publicada de Harvard. No hay ley por empresa o mundial, C1, trabajadores contratistas, remesas ni regresiones incorporadas.

**Reglas de visualización:**
- La tabla financiera se reúne sin recalcular magnitudes.
- La selección por empresa no combina sus cifras con otras empresas.
- Los años y valores `NA` se preservan como faltantes; no se interpolan.
- Las magnitudes y unidades se identifican explícitamente.
- El total nacional no se presenta como producción mundial.
