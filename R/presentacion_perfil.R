# Visualización del Observatorio: sin cálculos de indicadores.
suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(highcharter)
})

source("../R/lee_harvard.R")

tg <- lee_harvard("../data/harvard")
produccion <- readr::read_csv("../data/cochilco/produccion_cobre_empresa_anual.csv", show_col_types = FALSE)
precio <- readr::read_csv("../data/cochilco/precio_cobre_anual.csv", show_col_types = FALSE)
deuda <- readr::read_csv("../data/financiero/endeudamiento.csv", show_col_types = FALSE)

empresas <- c(
  codelco = "Total CODELCO",
  escondida = "Escondida",
  collahuasi = "Collahuasi",
  anglo_sur = "Anglo American Sur"
)
nombres <- c(
  codelco = "Codelco",
  escondida = "Escondida",
  collahuasi = "Collahuasi",
  anglo_sur = "Anglo American Sur"
)

stopifnot(
  !anyDuplicated(tg[c("empresa", "anio")]),
  !anyDuplicated(produccion[c("item", "anio")]),
  all(c("empresa", "anio", "deuda_financiera") %in% names(deuda)),
  all(names(empresas) %in% unique(tg$empresa))
)

paleta <- c("#BC5F33", "#1D6A96", "#8B6B45", "#7E6C93", "#477D69", "#AD7E35")
presenta_serie <- function(df, columnas, titulo, unidad, etiquetas = NULL) {
  presentes <- intersect(columnas, names(df))
  if (!length(presentes) || !nrow(df)) {
    return(knitr::asis_output("*Sin serie disponible para esta empresa.*"))
  }
  largo <- df |>
    select(anio, all_of(presentes)) |>
    pivot_longer(all_of(presentes), names_to = "indicador", values_to = "valor") |>
    filter(!is.na(valor))
  if (!nrow(largo)) {
    return(knitr::asis_output("*Sin observaciones disponibles para esta empresa.*"))
  }
  if (!is.null(etiquetas)) {
    largo <- largo |> mutate(indicador = recode(indicador, !!!etiquetas))
  }
  highcharter::hchart(largo, "line",
                      highcharter::hcaes(x = anio, y = valor, group = indicador)) |>
    highcharter::hc_colors(paleta) |>
    highcharter::hc_chart(height = 360, backgroundColor = "transparent") |>
    highcharter::hc_plotOptions(line = list(connectNulls = FALSE, marker = list(enabled = FALSE))) |>
    highcharter::hc_title(text = titulo) |>
    highcharter::hc_xAxis(title = list(text = NULL), allowDecimals = FALSE) |>
    highcharter::hc_yAxis(title = list(text = unidad)) |>
    highcharter::hc_tooltip(shared = TRUE, valueDecimals = 2) |>
    highcharter::hc_legend(align = "center", verticalAlign = "bottom") |>
    highcharter::hc_exporting(enabled = TRUE)
}

produccion_empresa <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  produccion |>
    filter(item %in% c(empresas[[empresa]], "Total Chile")) |>
    select(item, anio, valor) |>
    mutate(item = if_else(item == "Total Chile", "Chile", nombres[[empresa]])) |>
    pivot_wider(names_from = item, values_from = valor)
}

serie_empresa <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  tg |> filter(.data$empresa == empresa)
}

deuda_empresa <- function(empresa) {
  deuda |> filter(.data$empresa == empresa)
}

# Gráfico físico: compara niveles precalculados; no construye participaciones.
grafico_produccion <- function(empresa) {
  df <- produccion_empresa(empresa)
  presenta_serie(df, setdiff(names(df), "anio"),
                 "Producción física: empresa y Chile", "Miles de toneladas de cobre fino")
}
