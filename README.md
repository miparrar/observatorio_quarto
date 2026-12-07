# Observatorio Minero — sitio Quarto

Sitio público del Observatorio Minero: portada, cuatro perfiles por empresa, comparador y metodología. Los perfiles siguen los **ocho bloques y 21 fichas** de la propuesta de gráficos, con visualizaciones interactivas en **Highcharter**.

**Estado de cobertura:** la estructura de las 21 fichas está implementada, pero **no todos los gráficos están completos**. Cada ficha muestra las series precalculadas efectivamente disponibles y declara sus límites; no inventa, interpola ni recalcula indicadores económicos.

## Arquitectura

El sitio contiene dos componentes:

1. **Perfil por empresa, nativo de Quarto** (`perfil/`): páginas de Codelco, Escondida, Collahuasi y Anglo American Sur. R + tidyverse **leen archivos CSV versionados** y Highcharter dibuja las series durante el render. No requiere consultar MotherDuck en tiempo de navegación.
2. **Comparador Shiny** (`app/index.qmd`): conserva el iframe de la aplicación desplegada en Posit Connect Cloud. La aplicación `observatorio_app` consume las tablas de MotherDuck en tiempo de ejecución.

```text
observatorio_minero (procesamiento) ──> Harvard / COCHILCO / otros datos
          ├─> CSV versionados en observatorio_quarto ─> Quarto + Highcharter
          └─> MotherDuck ─> observatorio_app (Shiny) ─> iframe del comparador
```

**La lógica del repositorio de procesamiento permanece separada.** Quarto lee y presenta los CSV versionados; el gráfico de renta imputa una ganancia normal como capital adelantado anual × TG industrial y muestra la brecha frente a la ganancia bruta.

**Módulo de producción común:** `R/produccion_codelco.R` calcula participaciones, variaciones interanuales y diferencias de crecimiento desde los niveles del Anuario COCHILCO 2000–2025. Los cuatro paneles comparan Chile/mundo y empresa/Chile para cada uno de los cuatro perfiles. No se interpolan años ausentes.

## Datos y cobertura

La referencia industrial del gráfico de tasas utiliza la serie completa **1999–2024** de `TG Codelco.xlsx`, hoja `TG Todas las empresas`, columna K (`TG Total economía sin minería`). La copia intacta está en `data_raw/referencias/`; se extraen los valores guardados en el Excel y se conservan sus vínculos externos como procedencia. La extracción no reconstruye el cálculo del libro externo ni modifica la TG bruta o las rentas publicadas. Los valores de 2005–2024 coinciden con la referencia previamente incorporada.

La comparación de precio y rentabilidad usa el precio BML promedio anual del Anuario canónico (tabla 8.21) y la TG bruta publicada. `R/precio_tg.R` expresa ambas series en un índice común: valor del año dividido por el valor del año base, multiplicado por 100. La base común para las cuatro empresas es 2009 = 100. Se conservan los valores originales en el detalle interactivo, los faltantes y los signos posteriores al año base.

La fuente canónica de COCHILCO es el [Anuario 2000–2025 conservado en `data_raw/cochilco/`](data_raw/cochilco/Base-de-Datos-Anuario-de-Estadisticas-Cochilco-2000-2025.xlsx). El flujo es **Excel original en `data_raw/` → extracción documentada en `data/cochilco/` → gráficos del Observatorio**. Los cuatro perfiles utilizan este flujo para producción, ley nacional, costos, inversión, productividad y precio BML. Véanse las [reglas de extracción y procedencia](data/README.md#fuente-canónica-de-cochilco).

| Fuente | Series incorporadas |
| --- | --- |
| Harvard (repositorio `observatorio_minero`) | 86 observaciones empresa–año, cuatro empresas; rentabilidad, capital adelantado, renta y distribución contable. |
| Anuario COCHILCO 2000–2025, tablas 8.1 y 2.3 | Producción mundial, chilena y por faena, extraída de la copia canónica. Alimenta los gráficos de producción de Codelco para 2000–2025; Codelco corresponde a producción propia, sin participaciones en otras empresas. |
| COCHILCO / MotherDuck y World Metal Statistics (Drive), versiones históricas | Archivos anteriores preservados, aún utilizados por los demás perfiles. No se empalman con la edición canónica. |
| COCHILCO, Anuario 2018, Tabla 48 (Drive) | **Ley del mineral de cobre en Chile**, por proceso y promedio nacional, 2009–2018, en porcentaje. **No corresponde a ley individual de empresas ni mundial.** |
| Anuario COCHILCO canónico, Tabla 8.21 | Precio BML promedio anual, 2000–2025, en centavos de dólar por libra. Se compara con la TG bruta en índice común; no equivale al precio de realización de cada empresa. |
| MotherDuck, tabla de endeudamiento | Deuda de Codelco y Escondida, según cobertura. |
| `src/empresas.yaml` del repositorio de procesamiento | Estructura de propiedad documentada para algunas empresas, sin periodicidad anual. |

El detalle de fuentes, versiones, unidades, faltantes y las diferencias entre los archivos Harvard está en [`data/README.md`](data/README.md). La correspondencia entre fichas y variables está en [`docs/correspondencia-graficos.md`](docs/correspondencia-graficos.md).

### Series aún no incorporadas

Faltan, para completar ciertas fichas, ley **mundial y por empresa**, curva mundial de costos C1 (405 minas), dotación propia y contratista, productividad ya calculada, precio de realización, índices conjuntos, determinados indicadores fiscales y pruebas de tendencia. El sitio las identifica como pendientes; no se presentan aproximaciones no respaldadas.

## Reproducir el sitio

Requiere **Quarto CLI, R**, y los paquetes `dplyr`, `tidyr`, `readr`, `purrr`, `highcharter`, `knitr`, `rmarkdown` y `htmlwidgets`. La extracción del Excel canónico requiere **Python 3**, sin paquetes adicionales.

```bash
Rscript -e 'install.packages(c("dplyr", "tidyr", "readr", "purrr", "highcharter", "knitr", "rmarkdown", "htmlwidgets"))'
quarto preview --port 7788
```

Para generar HTML estático:

```bash
python3 scripts/extrae_cochilco.py
python3 scripts/extrae_cochilco.py --check
python3 scripts/extrae_tg_industrial.py
python3 scripts/extrae_tg_industrial.py --check
python3 -m unittest discover -s tests -p 'test_*.py'
Rscript tests/validacion_perfil.R
Rscript tests/validacion_produccion_codelco.R
Rscript tests/validacion_precio_tg.R
Rscript tests/validacion_tg_industrial.R
quarto render
```

Las páginas de empresas se generan en `_site/perfil/`. Los CSV son locales al repositorio: no se requiere token de MotherDuck para renderizar el perfil. Para ejecutar Shiny aparte, desde `../observatorio_app/`:

```bash
R -e 'shiny::runApp(".", port = 7777)'
```

## Calidad, publicación y mantenimiento

- [`.github/workflows/render-perfil.yml`](.github/workflows/render-perfil.yml) ejecuta las pruebas de identidad y cobertura de los datos, renderiza el sitio y comprueba los HTML de las cuatro empresas.
- `R/presentacion_perfil.R` centraliza la lectura y las funciones Highcharter; `R/lee_harvard.R` reúne las particiones de la tabla financiera por filas.
- La navegación principal conduce a `perfil/`; el comparador conserva la app Shiny embebida.
- `R/lib_datos.R` es legado de una arquitectura anterior y no alimenta los nuevos perfiles.
- Actualizar los datos supone sustituir copias versionadas **después de validar su fuente y cobertura**. Cambios de metodología deben registrarse en las notas de cada ficha.
- La publicación del Quarto estático depende del despliegue del sitio; el render en CI no publica por sí solo los HTML.

## Repositorios relacionados

- [observatorio_minero](https://github.com/miparrar/observatorio_minero): procesamiento de datos y publicación en MotherDuck.
- [observatorio_app](https://github.com/miparrar/observatorio_app): aplicación Shiny del comparador.
- [observatorio_quarto](https://github.com/miparrar/observatorio_quarto): este sitio y los perfiles estáticos.
