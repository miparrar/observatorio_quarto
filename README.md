# Observatorio Minero - sitio Quarto

Sitio público del Observatorio Minero. Contiene la portada, la documentación
metodológica y el acceso al dashboard Shiny.

## Arquitectura

El sitio no consulta Parquet, DuckDB ni MotherDuck. La página `app/index.qmd`
embebe la app Shiny mediante un iframe; la app es quien consulta MotherDuck.

```text
MotherDuck  ->  observatorio_app  ->  iframe en observatorio_quarto
```

## Uso local

Primero inicie la app Shiny en `../observatorio_app/`:

```bash
R -e 'shiny::runApp(".", port=7777)'
```

Después ejecute en este repositorio:

```bash
quarto preview --port 7788
```

Por defecto, el iframe usa `http://127.0.0.1:7777/`.

## Publicación

Configure la URL pública de la app antes de renderizar o publicar el sitio:

```bash
OBS_APP_URL=https://<servidor>/<ruta-app>/ quarto render
```

`R/lib_datos.R` es código heredado y no participa en las páginas actuales.
La fuente de datos productiva se configura exclusivamente en
`observatorio_app`.
