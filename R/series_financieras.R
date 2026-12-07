# Lectores de valores publicados. La inversión conserva millones de USD;
# la productividad conserva el índice publicado, sin reconstruir su base.
inversion_empresa <- readr::read_csv(
  "../data/cochilco/inversion_empresa_2001_2025.csv", show_col_types = FALSE,
  col_types = readr::cols(empresa = readr::col_character(), anio = readr::col_integer(),
                         inversion = readr::col_double(), .default = readr::col_guess())
)
productividad_empresa <- readr::read_csv(
  "../data/cochilco/productividad_empresa_2005_2025.csv", show_col_types = FALSE,
  col_types = readr::cols(empresa = readr::col_character(), anio = readr::col_integer(),
                         indice = readr::col_double(), .default = readr::col_guess())
)
stopifnot(
  !anyDuplicated(inversion_empresa[c("empresa", "anio")]),
  !anyDuplicated(productividad_empresa[c("empresa", "anio")])
)

datos_inversion <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  inversion_empresa |>
    dplyr::filter(.data$empresa == .env$empresa) |>
    dplyr::select(anio, inversion) |>
    dplyr::arrange(anio)
}

datos_productividad <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  productividad_empresa |>
    dplyr::filter(.data$empresa == .env$empresa) |>
    dplyr::select(anio, indice) |>
    dplyr::arrange(anio)
}

# Diferencia de stocks al cierre, en la unidad financiera original (miles USD).
# No es una imputación del flujo de existencias: solo se comparan años contiguos.
datos_inventarios <- function(empresa) {
  serie_empresa(empresa) |>
    dplyr::select(anio, inventarios) |>
    dplyr::arrange(anio) |>
    dplyr::mutate(variacion_inventarios = dplyr::if_else(
      anio - dplyr::lag(anio) == 1L,
      inventarios - dplyr::lag(inventarios), NA_real_
    ))
}

# Ventana y filas idénticas en todos los perfiles. Cero es dato disponible;
# NA y valores no finitos son faltantes. No se extienden las series financieras.
datos_cobertura <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  fin <- serie_empresa(empresa)
  fis <- produccion_empresa(empresa)
  inv <- datos_inversion(empresa)
  pro <- datos_productividad(empresa)
  deu <- deuda_empresa(empresa)
  nombre <- nombres[[empresa]]
  cos <- costo_unitario |>
    dplyr::filter(.data$empresa == .env$nombre)
  serie <- function(datos, columna) {
    tibble::tibble(anio = as.integer(datos$anio), valor = datos[[columna]])
  }
  series <- list(
    "Producción" = serie(fis, nombre),
    "TG bruta" = serie(fin, "tg_bruta"),
    "TG neta" = serie(fin, "tg_neta"),
    "TG industrial" = serie(referencia_industrial, "tg_industrial"),
    "Renta de la tierra" = serie(fin, "renta_tierra"),
    "Capital adelantado" = serie(fin, "kta"),
    "Inventarios" = serie(fin, "inventarios"),
    "Inversión" = serie(inv, "inversion"),
    "Productividad propia" = serie(pro, "indice"),
    "Costos unitarios" = serie(cos, "indice"),
    "Deuda financiera" = serie(deu, "deuda_financiera")
  )
  valores <- dplyr::bind_rows(series, .id = "indicador")
  stopifnot(!anyDuplicated(valores[c("indicador", "anio")]))
  tidyr::expand_grid(indicador = names(series), anio = 1999:2025) |>
    dplyr::left_join(valores, by = c("indicador", "anio")) |>
    dplyr::mutate(disponible = is.finite(valor))
}

grafico_cobertura <- function(empresa) {
  datos <- datos_cobertura(empresa)
  filas <- unique(datos$indicador)
  anios <- sort(unique(datos$anio))
  puntos <- datos |>
    dplyr::transmute(
      x = match(anio, anios) - 1L,
      y = match(indicador, filas) - 1L,
      value = as.integer(disponible), anio, indicador,
      estado = dplyr::if_else(disponible, "Disponible", "Sin dato")
    )
  highcharter::highchart() |>
    highcharter::hc_title(text = "Cobertura de las series") |>
    highcharter::hc_subtitle(text = "1999–2025 · los años sin información se conservan como faltantes") |>
    highcharter::hc_add_series(
      type = "heatmap", name = "Cobertura", data = highcharter::list_parse(puntos),
      borderWidth = 1, borderColor = "#F5F0E8"
    ) |>
    highcharter::hc_xAxis(categories = as.character(anios), title = list(text = NULL),
                         labels = list(step = 2)) |>
    highcharter::hc_yAxis(categories = filas, reversed = TRUE,
                         title = list(text = NULL), gridLineWidth = 0) |>
    highcharter::hc_colorAxis(
      min = 0, max = 1, tickPositions = c(0, 1),
      stops = list(list(0, "#DDD5CA"), list(1, "#477D69")),
      labels = list(formatter = htmlwidgets::JS(
        "function () { return this.value === 1 ? 'Disponible' : 'Sin dato'; }"
      ))
    ) |>
    highcharter::hc_tooltip(
      headerFormat = "", pointFormat = "<b>{point.indicador}</b><br/>{point.anio}: {point.estado}"
    ) |>
    estilo_grafico(altura = 400)
}
