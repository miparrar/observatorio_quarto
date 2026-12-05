# Metadata - Cómputo de la tasa de ganancia de empresas mineras en Chile

## Identificación

Título propuesto: Cómputo de la tasa de ganancia de empresas mineras en Chile

Versión de esta entrega: 2026-07-27

Idioma de la documentación: español

Unidad de observación: empresa y año calendario

Cobertura geográfica: Chile

Empresas incluidas: Codelco, Minera Escondida, Compañía Minera Doña Inés de Collahuasi y Anglo American Sur

Autores, filiaciones, contacto y ORCID: completar antes del depósito en Harvard Dataverse. Estos datos no se infieren de las planillas para evitar atribuciones incorrectas.

## Resumen

La base armoniza planillas de investigación que reconstruyen los componentes de la tasa de ganancia de cuatro grandes empresas mineras que operan en Chile. Publica una sola variable depurada por concepto, usando la notación del cómputo, como `Kcvc`, `Kfc`, `Kccc`, `Kcva`, `Kcfa`, `Kcca`, `KTA`, `TG bruta` y `TG neta`. Las variantes reportadas y recalculadas se comparan durante el control de calidad, pero no se duplican en la base pública.

La base tiene formato empresa-año. Las variables monetarias se expresan en miles de dólares de Estados Unidos. Las tasas se almacenan como razones, por ejemplo, 0.20 representa 20 por ciento.

## Archivos de la entrega

- `computo_tasa_ganancia_empresas_mineras.csv`: base consolidada en formato CSV con codificación UTF-8 y marca BOM para compatibilidad con hojas de cálculo.
- `computo_tasa_ganancia_empresas_mineras.parquet`: la misma base en formato Parquet.
- `diccionario_computo_tasa_ganancia_empresas_mineras.csv`: diccionario de las variables publicadas.
- `metadata_computo_tasa_ganancia_empresas_mineras.md`: metodología, alcance, fuentes, validaciones y limitaciones.

El CSV y el Parquet contienen las mismas filas, columnas y valores.

El diccionario incluye `origen_dato` para distinguir el alcance de cada variable:

- `balance_empresa`: dato contable procedente del balance, estado financiero o memoria de la empresa.
- `calculo_desde_balance`: variable calculada exclusivamente desde datos contables de la empresa.
- `serie_economia_agregada`: tasa referida a la minería, al sector no minero o a la economía en su conjunto.
- `calculo_mixto`: indicador que combina datos de la empresa con una serie agregada de la economía.
- `identificacion_trazabilidad`: identificador o referencia documental, no una magnitud económica.

El mismo diccionario funciona como matriz de disponibilidad. Las columnas `codelco`, `escondida`, `collahuasi` y `anglo_sur` indican para cada variable si procede de `fuente_excel`, es `calculada`, usa una `referencia_comun`, es `no_disponible`, `no_aplica` o corresponde a `identificacion_trazabilidad`.

## Cobertura temporal

- Codelco: 1999 a 2025, 27 observaciones, incluida la fila semilla de 1999.
- Escondida: 2008 a 2025, 18 observaciones, incluida la fila semilla de 2008.
- Collahuasi: 2005 a 2025, 21 observaciones, incluida la fila semilla de 2005.
- Anglo American Sur: 2006 a 2025, 20 observaciones, incluida la fila semilla de 2006.

La base principal contiene 86 observaciones empresa-año y no presenta duplicados en la clave `empresa`, `anio`.

El primer año con una tasa de ganancia completa requiere algunos valores del año inmediatamente anterior. Ese año anterior se denomina año semilla: aporta los rezagos de efectivo, inventarios y capital fijo adelantado. Por ejemplo, la tasa de 2000 de Codelco usa valores de cierre de 1999.

Los años semilla se incluyen como observaciones independientes tanto en el CSV como en el Parquet y se identifican mediante `es_anio_semilla = TRUE`. Conservan todos los componentes disponibles en el Excel. Los indicadores que todavía no pueden calcularse quedan vacíos y no se rellenan con cero. Así, el primer año completo puede recalcularse usando exclusivamente las filas de la base consolidada.

## Fuentes

Los insumos se conservan sin modificaciones en `data_raw/gabriel`:

- `TG Codelco.xlsx`, hoja `TG codelco 08 09 2025 2.0`.
- `TG Escondida.xlsx`, hoja `TG Escondida 2.0`.
- `Collahuasi_variables_TG_y_RT_completo.xlsx`, hoja `TG Collahuasi`.
- `Anglo_American_Datos_Consolidados.xlsx`, hoja `Anglo American SUR`.

Cada registro incluye `referencia_fuente`, que identifica el balance, estado financiero o memoria anual asociado a la empresa y al año, y `unidad_fuente`, que conserva la unidad declarada. La base pública no expone nombres de hojas ni filas internas de las planillas de procesamiento.

## Convenciones

- Unidad monetaria de salida: miles de dólares de Estados Unidos.
- Anglo American Sur está expresada originalmente en dólares y se divide por 1.000.
- Las demás hojas principales declaran sus magnitudes monetarias en miles de dólares.
- Las tasas y proporciones se almacenan como razones, no como porcentajes.
- Los impuestos se almacenan como magnitudes positivas mediante valor absoluto.
- Una celda vacía representa información no disponible o no aplicable.
- Un cero se conserva como valor informado y no se interpreta automáticamente como dato faltante.
- Los nombres de variables usan minúsculas y formato `snake_case`.
- Los datos procesados en CSV y Parquet no se redondean. El Excel de revisión aplica formatos visibles para facilitar la lectura y está sujeto al límite propio de Excel de 15 dígitos significativos; por este motivo el CSV y el Parquet son los formatos canónicos para análisis numérico.

## Construcción de la tasa de ganancia

### Capital circulante consumido

`kccc = costo_ventas - kcvc - kfc`

Donde:

- `costo_venta` es el costo de ventas del período.
- `kcvc` corresponde a pagos a empleados o una magnitud equivalente definida en la planilla.
- `kfc` corresponde a la depreciación del ejercicio.

### Capital circulante total

`kcc_total = kccc + efectivo`

### Rotación

`r(t) = kcc_total(t) / inventarios(t-1)`

### Capital variable adelantado

`kcva(t) = kcvc(t) / r(t)`

### Capital fijo adelantado

Para Escondida, Collahuasi y Anglo American Sur:

`kcfa = ppe_neto - construccion_en_curso - terrenos`

Para Codelco:

`kcfa = ppe_neto - construccion_en_curso - terrenos - ajuste_revaluacion`

### Capital constante circulante adelantado

Para Escondida, Collahuasi y Anglo American Sur:

`kcca = kccc / r`

Para Codelco, siguiendo la fórmula de su planilla:

`kcca = kcc_total / r`

### Capital total adelantado

`kta(t) = efectivo(t-1) + kcva(t) + kcfa(t-1) + kcca(t)`

### Tasa de ganancia bruta

`tg_bruta = ganancia_bruta / kta`

En la hoja de Codelco esta operación corresponde a la columna R dividida por la columna Q, cuyo resultado se presenta en la columna S.

### Tasa de ganancia neta

`tg_neta = ganancia_neta / kta`

La ganancia neta se conserva tal como fue construida en cada planilla. Su composición tributaria no es perfectamente homogénea entre empresas. Por este motivo se publican también los componentes disponibles y no se presume que una categoría tributaria tenga exactamente el mismo contenido institucional en todas las empresas.

## Ajuste contable de Codelco

La planilla de Codelco incorpora `ajuste_revaluacion` para tratar la discontinuidad asociada al cambio desde normas contables chilenas hacia IFRS alrededor de 2009 y 2010. El ajuste aparece desde 2010 hasta 2024 en la hoja utilizada. Se conserva como variable original separada y se descuenta del PPE neto al reconstruir el capital fijo adelantado. Esta publicación reproduce el tratamiento de la planilla de investigación; no lo presenta como una corrección contable validada independientemente. Antes de atribuirle una interpretación normativa definitiva debe contrastarse con las memorias y estados financieros primarios de Codelco correspondientes a la transición.

La publicación conserva los componentes necesarios:

- el PPE neto original;
- construcción en curso;
- terrenos;
- ajuste por revaluación;
- `kcfa`;
- `kta`.

Esta estructura permite identificar el ajuste y evaluar su efecto sin reemplazar las magnitudes originales.

## Componentes tributarios

Para Escondida, Collahuasi y Anglo American Sur se conservan, cuando están disponibles:

- impuesto a la renta;
- impuesto específico o royalty minero;
- impuesto adicional;
- `impuestos_totales`.

Codelco presenta una estructura distinta:

- `impuestos_codelco` conserva la partida agregada de la hoja, descrita allí como una combinación de impuesto de primera categoría, impuesto especial aplicable a empresas estatales, impuesto específico a la actividad minera y posibles diferencias de años anteriores;
- `ley_reservada_cobre` conserva separadamente el aporte asociado a la Ley 13.196;
- `utilidades_pagadas` conserva las utilidades entregadas y no las clasifica como impuesto;
- las variables genéricas `impuesto_renta`, `impuesto_especifico` e `impuesto_adicional` quedan vacías para Codelco porque la hoja principal no permite separar de forma segura esos componentes dentro de la partida agregada.

## Tasa de ganancia industrial y tasas de referencia

Las planillas de investigación contienen distintas series agregadas de referencia. Para este conjunto se seleccionó la TG no minera asociada al cómputo de Collahuasi, con cobertura 2005 a 2024, porque es la serie utilizada en la estimación original de renta de la tierra y puede aplicarse de manera uniforme a las cuatro empresas. Las demás referencias agregadas no se publican en la base simplificada.

La base consolidada usa la tasa no minera de la serie de referencia de Collahuasi como `tg_industrial` común para todas las empresas, emparejada por año. La serie cubre 2005 a 2024. Para simplificar la base pública no se incluyen otras TG agregadas que no intervienen en el cómputo publicado.

Para cada empresa y año con información suficiente se calcula:

`renta_tierra_tasa = tg_neta - tg_industrial`

`renta_tierra = renta_tierra_tasa * ganancia_bruta`

La misma tasa industrial se aplica a todas las empresas para mantener una referencia común. Los años anteriores a 2005 y posteriores a 2024 quedan vacíos porque la serie industrial no tiene cobertura.

Las series históricas de Codelco y Escondida no se incorporan porque sus fórmulas apuntan a libros externos, por ejemplo `TGnoMin` y `Tasa de ganancia industrial`, que no están incluidos entre los archivos brutos entregados. También se observaron referencias `#REF!` en hojas auxiliares de esos libros. Los valores almacenados en caché por Excel pueden seguir visibles, pero su fuente externa, su método de construcción y algunas de sus referencias no son completamente reproducibles con esta entrega. No deben tratarse como series verificadas hasta identificar e incorporar los libros de origen, reparar las referencias y documentar su procedencia.

## Validaciones

La generación comprueba automáticamente:

- ausencia de duplicados empresa-año;
- correspondencia exacta entre columnas de la base y filas del diccionario;
- años dentro de un rango válido;
- tasas calculadas finitas;
- identidad entre ganancia bruta dividida por KTA reportado y TG bruta reportada;
- identidad entre KTA recalculado y KTA reportado;
- identidad entre ganancia neta dividida por KTA reportado y TG neta reportada.

Estas comprobaciones permiten afirmar que las tasas publicadas reproducen las fórmulas y valores de las hojas principales. No demuestran por sí solas que cada insumo contable o cada fórmula del Excel sea correcto. La revisión del libro detectó referencias externas y referencias rotas en hojas auxiliares de Codelco y Escondida.

También se detectó un error de fórmula en las 19 observaciones publicadas de Anglo American Sur. La columna de impuesto total ya suma impuesto a la renta, impuesto específico e impuesto adicional. Sin embargo, la ganancia neta vuelve a sumar el impuesto a la renta y el impuesto específico además del impuesto total, por lo que esos dos componentes se cuentan dos veces. Durante la depuración se calcula `ganancia_neta` aplicando una sola vez el impuesto total y `tg_neta` se calcula a partir de ese valor. La base pública contiene una sola serie neta depurada, sin una variante adicional con sufijo `corregida`.

El 27 de julio de 2026 se compararon directamente las tasas del CSV con las celdas almacenadas en las cuatro hojas Excel principales. Las diferencias máximas absolutas para las series que no requirieron depuración fueron:

- Codelco: TG bruta 8,33 por 10 elevado a -17 y TG neta 7,63 por 10 elevado a -17.
- Escondida: TG bruta 1,11 por 10 elevado a -16 y TG neta 8,33 por 10 elevado a -17.
- Collahuasi: TG bruta 1,11 por 10 elevado a -16 y TG neta 8,33 por 10 elevado a -17.
- Anglo American Sur: TG bruta 2,22 por 10 elevado a -16.

Estas diferencias corresponden exclusivamente a representación numérica de punto flotante. La TG neta de Anglo American Sur no se compara como equivalencia con su celda de origen porque la importación elimina el doble conteo tributario descrito anteriormente. La diferencia entre la tasa de la celda original y la tasa depurada alcanza 0,204.

El CSV y el Parquet contienen las mismas filas, columnas y valores. Las diferencias numéricas que pueden aparecer al volver a leer ambos formatos son inferiores a 2,11 por 10 elevado a -16 en términos relativos y corresponden a representación de punto flotante.

## Limitaciones

- La armonización reproduce las fórmulas y valores contenidos en las planillas de investigación. No sustituye una auditoría independiente de cada estado financiero primario.
- Las categorías tributarias no son completamente homogéneas entre Codelco y las empresas privadas.
- Las filas semilla contienen componentes contables, pero no una tasa de ganancia completa; se distinguen mediante `es_anio_semilla`.
- Algunas series industriales o no mineras dependen de libros externos no incluidos en la entrega.
- La descripción histórica y normativa del ajuste IFRS de Codelco reproduce el tratamiento de la planilla y debe contrastarse con una fuente contable primaria antes de una interpretación definitiva.
- La ganancia neta de Anglo American Sur se depuró para evitar el doble conteo de componentes tributarios detectado en la fórmula del Excel. La transformación está documentada y se aplica reproduciblemente durante la importación.
- Autores, filiaciones, contacto, ORCID, licencia y términos de uso deben completarse antes del depósito.

## Reproducción

Desde la raíz del proyecto:

```bash
Rscript R/procesa_finanzas_to_harvard.R
```

El script usa la configuración `src/fuentes/gabriel_to_harvard.yaml` y genera la base y el diccionario en `data_harvard`.

## Palabras clave propuestas

Chile; minería; tasa de ganancia; capital total adelantado; rentabilidad; Codelco; Escondida; Collahuasi; Anglo American; impuestos mineros; IFRS.
