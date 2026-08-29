# Observatorio Minero - Quarto

Sitio Quarto del Observatorio Minero.

## Estructura

```text
_quarto.yml          Config del proyecto
theme.scss           Tema: Space Grotesk + paleta Atacama
R/lib_datos.R        Capa de datos (local parquet / Motherduck futuro)
index.qmd            Landing page (cobre oxidado, boton Comenzar)
rentabilidad.qmd     Dashboard Shiny (panel interactivo)
```

## Uso

```bash
quarto preview --port 7788
```

## Paleta

Geologia de Atacama: atacamita (verde), malaquita (verde), celeste (cielo), azurita (azul), cobre oxidado (fondo landing).

## Datos

LOCAL: lee parquet desde `../observatorio_minero/cache/`.
MOTHERDUCK (futuro): `OBS_BACKEND=motherduck`.
