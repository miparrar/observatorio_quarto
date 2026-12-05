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

**No se cambió la lógica de cálculo del repositorio de procesamiento**. Las transformaciones de los CSV de Quarto consisten en lectura, filtrado, reunión de particiones por filas y reestructuración para gráficas.

## Datos y cobertura

| Fuente | Series incorporadas |
| --- | --- |
| Harvard (repositorio `observatorio_minero`) | 86 observaciones empresa–año, cuatro empresas; rentabilidad, capital adelantado, renta y distribución contable. |
| COCHILCO / MotherDuck | Producción de Codelco, Escondida, Collahuasi y Anglo American Sur; total Chile, hasta 2025 según serie. |
| COCHILCO / World Metal Statistics (Drive) | Producción mundial y chilena, y participación chilena precalculada, 1950–2023. |
| COCHILCO, Anuario 2018, Tabla 48 (Drive) | **Ley del mineral de cobre en Chile**, por proceso y promedio nacional, 2009–2018, en porcentaje. **No corresponde a ley individual de empresas ni mundial.** |
| COCHILCO / MotherDuck | Precio anual BML/Comex en centavos de dólar por libra; no equivale al precio de realización de cada empresa. |
| MotherDuck, tabla de endeudamiento | Deuda de Codelco y Escondida, según cobertura. |
| `src/empresas.yaml` del repositorio de procesamiento | Estructura de propiedad documentada para algunas empresas, sin periodicidad anual. |

El detalle de fuentes, versiones, unidades, faltantes y las diferencias entre los archivos Harvard está en [`data/README.md`](data/README.md). La correspondencia entre fichas y variables está en [`docs/correspondencia-graficos.md`](docs/correspondencia-graficos.md).

### Series aún no incorporadas

Faltan, para completar ciertas fichas, ley **mundial y por empresa**, curva mundial de costos C1 (405 minas), dotación propia y contratista, productividad ya calculada, precio de realización, índices conjuntos, determinados indicadores fiscales y pruebas de tendencia. El sitio las identifica como pendientes; no se presentan aproximaciones no respaldadas.

## Reproducir el sitio

Requiere **Quarto CLI, R**, y los paquetes `dplyr`, `tidyr`, `readr`, `purrr`, `highcharter`, `knitr`, `rmarkdown` y `htmlwidgets`.

```bash
Rscript -e 'install.packages(c("dplyr", "tidyr", "readr", "purrr", "highcharter", "knitr", "rmarkdown", "htmlwidgets"))'
quarto preview --port 7788
```

Para generar HTML estático:

```bash
Rscript tests/validacion_perfil.R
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
