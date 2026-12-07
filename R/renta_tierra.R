# La ganancia normal imputada usa el capital total adelantado de Harvard
# y la tasa industrial no minera de la referencia común. No prolonga 2025.
datos_ganancia_normal <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  serie_empresa(empresa) |>
    dplyr::select(anio, ganancia_bruta, kta) |>
    dplyr::inner_join(referencia_industrial |>
      dplyr::select(anio, tg_industrial), by = "anio") |>
    dplyr::mutate(
      ganancia_normal = dplyr::if_else(
        is.finite(kta) & is.finite(tg_industrial),
        kta * tg_industrial, NA_real_),
      brecha = ganancia_bruta - ganancia_normal
    ) |>
    dplyr::filter(is.finite(ganancia_bruta), is.finite(ganancia_normal)) |>
    dplyr::arrange(anio)
}

grafico_ganancia_normal <- function(empresa) {
  datos <- datos_ganancia_normal(empresa)
  grafico <- highcharter::highchart() |>
    highcharter::hc_title(text = "Ganancia bruta, ganancia normal y brecha") |>
    highcharter::hc_add_series(
      name = "Ganancia bruta", type = "line", color = color_serie("Ganancia bruta"),
      data = highcharter::list_parse(datos |>
        dplyr::transmute(x = anio, y = ganancia_bruta / 1000))) |>
    highcharter::hc_add_series(
      name = "Ganancia normal", type = "line", color = color_serie("Ganancia normal"),
      data = highcharter::list_parse(datos |>
        dplyr::transmute(x = anio, y = ganancia_normal / 1000))) |>
    highcharter::hc_add_series(
      name = "Brecha", type = "column", color = "#8B6B45",
      data = highcharter::list_parse(datos |>
        dplyr::transmute(x = anio, y = brecha / 1000))) |>
    highcharter::hc_xAxis(title = list(text = NULL), allowDecimals = FALSE) |>
    highcharter::hc_yAxis(title = list(text = "Millones de USD"),
      plotLines = list(list(value = 0, color = "#5C5240", width = 1))) |>
    highcharter::hc_plotOptions(line = list(connectNulls = FALSE,
      marker = list(enabled = FALSE))) |>
    highcharter::hc_tooltip(shared = TRUE, valueDecimals = 1,
      valueSuffix = " millones de USD") |>
    highcharter::hc_legend(align = "center", verticalAlign = "bottom") |>
    highcharter::hc_exporting(enabled = TRUE)
  estilo_grafico(grafico, 380)
}
