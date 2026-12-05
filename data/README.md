# Fuentes versionadas para el dashboard

Esta carpeta contiene **copias de presentación de datos ya procesados**. El sitio Quarto no estima ni recalcula indicadores económicos.

| Archivo | Procedencia | Cobertura y uso |
|---|---|---|
| `harvard/parte_01.csv` a `parte_06.csv` | `miparrar/observatorio_minero/data_harvard/computo_tasa_ganancia_empresas_mineras.csv` | 86 empresa-año; 4 empresas. Se reúnen por filas al leer. |
| `cochilco/produccion_cobre_empresa_anual.csv` | `observatorio_minero.contexto.produccion_cobre_empresa_anual` (MotherDuck; fuente original COCHILCO) | 262 observaciones de las cuatro empresas y total Chile, 1960–2025 según serie. Unidad: miles de toneladas métricas de cobre fino. |
| `cochilco/produccion_mundial_chile_historica.csv` | Hoja `Producción Cobre mina (transpuesto)` de la planilla `Producción mundial y chilena cobre de mina anual-1950` de Google Drive, fuente declarada World Metal Statistics / COCHILCO | 74 observaciones, 1950–2023; niveles mundial y chileno (miles TM) y participación chilena ya precalculada como proporción (0–1). |
| `cochilco/ley_mineral_por_proceso_2009_2018.csv` | COCHILCO, *Anuario de estadísticas del cobre y otros minerales 2018*, Tabla 48, consultada en la hoja homónima del Google Sheet `ANUARIO 2018_Final (10julio2019) Indice` | 40 observaciones, 2009–2018: promedio Chile, concentradora, lixiviación heap y ROM/dump. Unidad: ley promedio (%). No son promedios por empresa ni mundial. |
| `cochilco/precio_cobre_anual.csv` | `observatorio_minero.contexto.precio_cobre_anual` (MotherDuck; fuente original COCHILCO) | Precio BML y Comex nominales, según cobertura. Unidad: centavos de USD/libra. No sustituye el precio de realización por empresa. |
| `financiero/endeudamiento.csv` | `observatorio_minero.financiero.endeudamiento` (MotherDuck) | Deuda precalculada de Codelco y Escondida; no hay filas equivalentes para las otras dos empresas en esta fuente. |
| `empresas/propiedad.csv` | `miparrar/observatorio_minero/src/empresas.yaml` | Composición accionaria declarada para Codelco, Escondida y Collahuasi; no incluye serie temporal ni Anglo American Sur. |

**Diferencia entre versiones Harvard:** el ZIP `entrega_harvard_tasa_ganancia.zip` guardado en Google Drive contiene un CSV de **32 variables**; el archivo que estaba en el repositorio de procesamiento al integrar el dashboard contenía **35 variables**, incorporando `tg_industrial`, `renta_tierra_tasa` y `renta_tierra`. La versión de la rama Quarto corresponde a **la del repositorio**, no a una copia binaria del ZIP. No se ha supuesto que ambas versiones sean idénticas.

La integración física es parcial respecto del documento de 21 gráficos: las fuentes COCHILCO incorporadas contienen producción por faena/empresa, precio nominal y **ley media nacional del mineral por tipo de proceso**, pero no ley por empresa ni mundial, C1, trabajadores ni los índices múltiples ya calculados. **La producción mundial total sí está incorporada desde una planilla histórica separada**, pero faltan países y grupos de países. Las fichas afectadas se identifican como pendientes, sin estimaciones sustitutivas.

**Reglas de visualización:**
- La tabla financiera se reúne sin recalcular magnitudes.
- La selección por empresa no combina sus cifras con otras empresas.
- Los años y valores `NA` se preservan como faltantes; no se interpolan.
- Las magnitudes y unidades se identifican explícitamente.
- El total nacional no se presenta como producción mundial.
