# Presentación: conserva indicadores contables y deriva cuotas físicas desde niveles publicados.
suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(readr)
  library(highcharter)
})

source("../R/lee_harvard.R")
source("../R/estilo_graficos.R")

tg <- lee_harvard("../data/harvard")
produccion <- readr::read_csv("../data/cochilco/produccion_empresas_2000_2025.csv", show_col_types = FALSE)
precio <- readr::read_csv("../data/cochilco/precio_cobre_anual.csv", show_col_types = FALSE)
ley_mineral <- readr::read_csv("../data/cochilco/ley_mineral_2000_2025.csv", show_col_types = FALSE)
produccion_mundial <- readr::read_csv("../data/cochilco/produccion_mundial_chile_2000_2025.csv", show_col_types = FALSE)
produccion_mundial_anuario <- readr::read_csv("../data/cochilco/produccion_mundial_chile_2000_2025.csv", show_col_types = FALSE) |>
  mutate(participacion_chile = produccion_chile / produccion_mundial)
produccion_faenas_anuario <- readr::read_csv("../data/cochilco/produccion_faenas_2000_2025.csv", show_col_types = FALSE)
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
  !anyDuplicated(produccion[c("empresa", "anio")]),
  !anyDuplicated(produccion_mundial["anio"]),
  !anyDuplicated(produccion_mundial_anuario["anio"]),
  !anyDuplicated(produccion_faenas_anuario[c("item", "anio")]),
  !anyDuplicated(ley_mineral[c("proceso", "anio")]),
  all(c("empresa", "anio", "deuda_financiera") %in% names(deuda)),
  all(names(empresas) %in% unique(tg$empresa))
)

paleta <- c("#BC5F33", "#1D6A96", "#8B6B45", "#7E6C93", "#477D69", "#AD7E35")
presenta_serie <- function(df, columnas, titulo, unidad, etiquetas = NULL,
                           porcentaje = all(columnas %in% c("tg_bruta", "tg_neta", "tg_industrial", "renta_tierra_tasa", "participacion_chile")),
                           valores_en_porcentaje = FALSE, altura = 360) {
  presentes <- intersect(columnas, names(df))
  if (!length(presentes) || !nrow(df)) {
    return(knitr::asis_output('<div class="perfil-sin-datos">Sin serie disponible para esta empresa.</div>'))
  }
  largo <- df |>
    select(anio, all_of(presentes)) |>
    pivot_longer(all_of(presentes), names_to = "indicador", values_to = "valor") |>
    group_by(indicador) |>
    filter(any(!is.na(valor))) |>
    ungroup()
  if (!nrow(largo)) {
    return(knitr::asis_output('<div class="perfil-sin-datos">Sin observaciones disponibles para esta empresa.</div>'))
  }
  largo <- largo |>
    tidyr::complete(indicador, anio = seq(min(anio), max(anio))) |>
    arrange(indicador, anio)
  if (porcentaje && !valores_en_porcentaje) {
    # Las tasas y participaciones llegan como fracciones (0–1) desde la fuente.
    # Transformación exclusiva de presentación: los CSV no se modifican.
    largo <- largo |> mutate(valor = valor * 100)
  }
  if (unidad == "Miles de USD") {
    largo <- largo |> mutate(valor = valor / 1000)
    unidad <- "Millones de USD"
  }
  if (!is.null(etiquetas)) {
    largo <- largo |> mutate(indicador = recode(indicador, !!!etiquetas))
  }
  grafico <- highcharter::hchart(largo, "line",
                      highcharter::hcaes(x = anio, y = valor, group = indicador)) |>
    highcharter::hc_chart(backgroundColor = "transparent") |>
    highcharter::hc_plotOptions(line = list(connectNulls = FALSE, marker = list(enabled = FALSE))) |>
    highcharter::hc_title(text = titulo) |>
    highcharter::hc_xAxis(title = list(text = NULL), allowDecimals = FALSE) |>
    highcharter::hc_yAxis(title = list(text = unidad),
                          labels = if (porcentaje || valores_en_porcentaje) list(format = "{value}%") else list(enabled = TRUE)) |>
    highcharter::hc_tooltip(shared = TRUE, valueDecimals = 2,
                            valueSuffix = if (porcentaje || valores_en_porcentaje) "%" else "") |>
    highcharter::hc_legend(align = "center", verticalAlign = "bottom") |>
    highcharter::hc_exporting(enabled = TRUE)
  for (i in seq_along(grafico$x$hc_opts$series)) {
    grafico$x$hc_opts$series[[i]]$color <- color_serie(grafico$x$hc_opts$series[[i]]$name)
  }
  estilo_grafico(grafico, altura)
}

produccion_empresa <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  produccion |>
    filter(.data$empresa %in% c(.env$empresa, "chile")) |>
    transmute(anio, item = if_else(.data$empresa == "chile", "Chile", nombres[[.env$empresa]]), valor = produccion) |>
    pivot_wider(names_from = item, values_from = valor)
}

serie_empresa <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  tg |> filter(.data$empresa == .env$empresa)
}

deuda_empresa <- function(empresa) {
  deuda |> filter(.data$empresa == .env$empresa)
}

# Participación minera mundial de Chile y la empresa, con denominador común.
participacion_mundial_empresa <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  empresa_fisica <- produccion_empresa(empresa) |>
    transmute(anio, produccion_empresa = .data[[nombres[[empresa]]]])
  mundial <- produccion_mundial_anuario

  mundial |>
    inner_join(empresa_fisica, by = "anio") |>
    filter(!is.na(produccion_mundial), produccion_mundial > 0,
           !is.na(produccion_chile), !is.na(produccion_empresa)) |>
    transmute(
      anio,
      Chile = 100 * participacion_chile,
      Empresa = 100 * produccion_empresa / produccion_mundial
    ) |>
    arrange(anio)
}

grafico_participacion_mundial <- function(empresa) {
  datos <- participacion_mundial_empresa(empresa)
  presenta_serie(
    datos, c("Chile", "Empresa"),
    "Chile y empresa en la producción mundial",
    "Porcentaje (%)",
    etiquetas = c(Empresa = nombres[[empresa]]),
    valores_en_porcentaje = TRUE
  )
}

# Variación interanual de la cuota mundial, en puntos porcentuales.
# Los saltos entre años no consecutivos se mantienen como NA.
variacion_participacion_mundial <- function(empresa) {
  participacion_mundial_empresa(empresa) |>
    arrange(anio) |>
    mutate(
      Chile = if_else(anio - lag(anio) == 1L, Chile - lag(Chile), NA_real_),
      Empresa = if_else(anio - lag(anio) == 1L, Empresa - lag(Empresa), NA_real_)
    )
}

grafico_variacion_participacion_mundial <- function(empresa) {
  presenta_serie(
    variacion_participacion_mundial(empresa),
    c("Chile", "Empresa"),
    "Cambio anual en la participación mundial",
    "Puntos porcentuales (pp)",
    etiquetas = c(Empresa = nombres[[empresa]])
  )
}

# Gráfico físico: compara niveles precalculados; no construye participaciones.
grafico_produccion <- function(empresa) {
  df <- produccion_empresa(empresa)
  presenta_serie(df, setdiff(names(df), "anio"),
                 "Producción física: empresa y Chile", "Miles de toneladas de cobre fino")
}

# Estructura accionaria declarada en src/empresas.yaml del repositorio de procesamiento.
# Es información de perfil, no una serie anual.
propiedad <- readr::read_csv("../data/empresas/propiedad.csv", show_col_types = FALSE)

grafico_propiedad <- function(empresa) {
  df <- propiedad |> filter(.data$empresa == .env$empresa)
  if (!nrow(df)) {
    return(knitr::asis_output("*Estructura accionaria aún no documentada para esta empresa.*"))
  }
  highcharter::hchart(df, "pie",
                      highcharter::hcaes(name = accionista, y = porcentaje)) |>
    highcharter::hc_colors(paleta) |>
    highcharter::hc_chart(height = 290, backgroundColor = "transparent") |>
    highcharter::hc_plotOptions(pie = list(dataLabels = list(enabled = TRUE, format = "{point.percentage:.1f}%"))) |>
    highcharter::hc_title(text = "Estructura de propiedad informada") |>
    highcharter::hc_tooltip(pointFormat = "{point.name}: {point.y:.1f}%")
}


# Niveles mundial y chileno de la edición correspondiente a cada perfil,
# sin empalmar versiones ni completar años ausentes.
grafico_mundo_chile <- function(empresa = NULL) {
  mundial <- produccion_mundial_anuario
  presenta_serie(mundial,
                 c("produccion_mundial", "produccion_chile"),
                 "Producción mundial y chilena (serie histórica)", "Miles de toneladas métricas",
                 c(produccion_mundial = "Mundo", produccion_chile = "Chile"))
}

# Ley del mineral (%) publicada por COCHILCO, Anuario 2000–2025, tabla 2.4.
# Se limita a Chile por tipo de proceso; no hay ley por empresa en esta tabla.
grafico_ley_chile <- function() {
  series <- ley_mineral |>
    select(proceso, anio, ley_pct) |>
    pivot_wider(names_from = proceso, values_from = ley_pct)
  presenta_serie(
    series,
    c("promedio_chile", "concentradora", "lixiviacion_heap", "lixiviacion_dump_rom"),
    "Ley promedio del mineral de cobre en Chile", "Porcentaje (%)",
    c(
      promedio_chile = "Promedio Chile",
      concentradora = "Concentradora",
      lixiviacion_heap = "Lixiviación en pilas",
      lixiviacion_dump_rom = "Lixiviación ROM/dump"
    ),
    valores_en_porcentaje = TRUE
  )
}

# Índice de costo total unitario real por empresa (COCHILCO, Tabla 2.5).
source("../R/costo_unitario.R")
source("../R/precio_tg.R")
source("../R/tg_industrial.R")
source("../R/series_financieras.R")
source("../R/renta_tierra.R")
source("../R/ficha_perfil.R")
