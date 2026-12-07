# Correspondencia de gráficos y datos

Los indicadores contables se leen tal como se publicaron. El gráfico 6 imputa la ganancia normal como capital adelantado anual × TG industrial y muestra la diferencia con la ganancia bruta. En los cuatro perfiles, las cuotas y variaciones anuales de producción se derivan de los niveles del Anuario COCHILCO canónico.

| Nº | Gráfico | Columnas disponibles | Brecha |
|---|---|---|---|
| 1 | Producción mundial por grupos | participacion_chile (hoja histórica, contexto) | Clasificación y producción por grupos de países |
| 2 | Ley promedio | — | Mundial, nacional y empresa |
| 3 | Curva mundial C1 | — | C1 y referencia 405 minas |
| 4 | Tasa bruta y normal | tg_bruta, tg_industrial | Verificar equivalencia con anexos D/E |
| 5 | Precio y tasa indexados | Precio BML promedio anual del Anuario canónico, tabla 8.21, y `tg_bruta`. Ambas series se normalizan a 100 en 2009, año base común a las cuatro empresas | No se dispone del precio de realización individual; se identifica la referencia BML |
| 6 | Ganancia bruta, normal y brecha | `ganancia_bruta`, `kta`, `tg_industrial`; imputación normal = `kta × tg_industrial`, brecha = `ganancia_bruta − ganancia_normal` | Serie de renta en dólares constantes pendiente |
| 7 | Renta constante y sectorial | — | Series deflactadas y agregadas |
| 8 | Índices físicos y capital | — | Índices precalculados |
| 9 | Producción física | Cuatro perfiles: tablas 2.3 y 8.1 del Anuario COCHILCO canónico, 2000–2025 | Los niveles se muestran en dos escalas |
| 10 | C1 | — | Serie publicada/imputada |
| 11 | Productividad | Tabla 2.6, índice publicado de trabajadores propios | Serie de trabajadores propios más contratistas de operación |
| 12 | Capital adelantado | kcfa, kcca, kcva | Participaciones precalculadas |
| 13 | Rotación e inventarios | `r`, `inventarios` y diferencia anual de inventarios | — |
| 14 | Capital fijo consumido | kfc | Ninguna identificada |
| 15 | Inversión y deuda | Tabla 5.1: inversión; `deuda_financiera`, `deuda_total` (Codelco y Escondida) | Pasivos/activos, aportes estatales; deuda para otras empresas |
| 16 | Apropiación | ganancia_bruta, impuesto_renta, impuesto_especifico, impuesto_adicional, impuestos_codelco, ley_reservada_cobre, utilidades_pagadas | Desglose normativo completo |
| 17 | Captación fiscal | — | Tasa efectiva precalculada |
| 18 | Impuestos/ingreso fiscal | — | Participaciones precalculadas |
| 19 | Remesas | impuesto_adicional | Dividendos y remesas declaradas |
| 20 | Tendencias | — | MCO y Kendall por subperíodo |
| 21 | Cobertura | Matriz de 11 series × 27 años por empresa | — |

Fuente de especificaciones: serie_graficos_observatorio_minero.txt, páginas 1–5. Las brechas se refieren a las fuentes efectivamente versionadas en la rama Quarto (Harvard, COCHILCO, World Metal Statistics y endeudamiento), no necesariamente a todos los archivos originales de la investigación. En 1 y 5 se presenta contexto, no el gráfico completo solicitado.

Gráfico adicional en la sección 3: índice de costo total unitario real por empresa (Anuario COCHILCO, Tabla 2.5, base 2005 = 100). No es la curva C1 ni incorpora la referencia de 405 minas, por lo que la brecha de la ficha 3 sigue abierta; cubre las empresas publicadas y los agregados del Anuario, en índice base 2005 = 100.
