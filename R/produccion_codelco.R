# Prueba del módulo físico de Codelco. Deriva cuotas y variaciones anuales
# de los niveles publicados; no modifica los CSV ni los indicadores contables.
compara_produccion <- function(datos) {
  stopifnot(
    all(c("anio", "observado", "referencia") %in% names(datos)),
    nrow(datos) > 0L, !anyNA(datos$anio), !anyDuplicated(datos$anio),
    all(datos$observado >= 0, na.rm = TRUE),
    all(datos$referencia >= 0, na.rm = TRUE)
  )
  datos |>
    tidyr::complete(anio = seq(min(anio), max(anio))) |>
    arrange(anio) |>
    mutate(
      participacion = if_else(referencia > 0, 100 * observado / referencia, NA_real_),
      incremento_observado = observado - lag(observado),
      incremento_referencia = referencia - lag(referencia),
      crecimiento_observado = if_else(lag(observado) > 0,
                                      100 * (observado / lag(observado) - 1), NA_real_),
      crecimiento_referencia = if_else(lag(referencia) > 0,
                                       100 * (referencia / lag(referencia) - 1), NA_real_),
      brecha = crecimiento_observado - crecimiento_referencia
    )
}

datos_produccion_empresa <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  nacional <- produccion_empresa(empresa) |>
    transmute(anio, observado = .data[[nombres[[empresa]]]], referencia = Chile)
  comunes <- intersect(nacional$anio, produccion_mundial_anuario$anio)
  inicio <- min(comunes)
  fin <- max(comunes)
  list(
    mundo = produccion_mundial_anuario |>
      filter(anio >= inicio, anio <= fin) |>
      transmute(anio, observado = produccion_chile, referencia = produccion_mundial) |>
      compara_produccion(),
    chile = nacional |>
      filter(anio >= inicio, anio <= fin) |>
      compara_produccion()
  )
}

datos_produccion_codelco <- function() datos_produccion_empresa("codelco")

grafico_cuota_produccion <- function(datos, titulo, observado, referencia) {
  ultimo <- datos |> filter(!is.na(participacion)) |> slice_tail(n = 1)
  puntos <- datos |> transmute(x = anio, y = participacion, observado, referencia)
  grafico <- highchart() |>
    hc_chart(backgroundColor = "transparent") |>
    hc_title(text = titulo, style = list(fontSize = "16px")) |>
    hc_subtitle(text = paste0(ultimo$anio, ": ",
                              formatC(ultimo$participacion, format = "f", digits = 1, decimal.mark = ","), "%")) |>
    hc_add_series(name = observado, type = "line", data = list_parse(puntos),
                  color = color_serie(observado), lineWidth = 2.5,
                  connectNulls = FALSE, marker = list(enabled = FALSE)) |>
    hc_xAxis(title = list(text = NULL), allowDecimals = FALSE,
             min = min(datos$anio), max = max(datos$anio)) |>
    hc_yAxis(title = list(text = "Participación (%)"), min = 0,
             labels = list(format = "{value}%")) |>
    hc_tooltip(
      headerFormat = "<b>{point.x:.0f}</b><br/>",
      pointFormat = paste0(
        "Participación: <b>{point.y:.2f}%</b><br/>",
        observado, ": {point.observado:,.1f} miles TM<br/>",
        referencia, ": {point.referencia:,.1f} miles TM"
      ), valueSuffix = "%"
    ) |>
    hc_legend(enabled = FALSE) |>
    hc_exporting(enabled = TRUE)
  estilo_grafico(grafico, 320)
}

grafico_brecha_produccion <- function(datos, titulo, observado, referencia, limite) {
  puntos <- datos |>
    transmute(x = anio, y = brecha, crecimiento_observado, crecimiento_referencia,
              observado, referencia, incremento_observado, incremento_referencia)
  grafico <- highchart() |>
    hc_chart(backgroundColor = "transparent") |>
    hc_title(text = titulo, style = list(fontSize = "16px")) |>
    hc_add_series(name = paste(observado, "−", referencia), type = "column",
                  data = list_parse(puntos), borderWidth = 0, threshold = 0,
                  zones = list(list(value = 0, color = "#BC5F33"), list(color = "#477D69"))) |>
    hc_xAxis(title = list(text = NULL), allowDecimals = FALSE,
             min = min(datos$anio), max = max(datos$anio)) |>
    hc_yAxis(title = list(text = "Diferencia de crecimiento (pp)"),
             min = -limite, max = limite, startOnTick = FALSE, endOnTick = FALSE,
             labels = list(format = "{value} pp"),
             plotLines = list(list(value = 0, color = "#5C5240", width = 1, zIndex = 4))) |>
    hc_tooltip(
      headerFormat = "<b>{point.x:.0f}</b><br/>",
      pointFormat = paste0(
        "Diferencia: <b>{point.y:.2f} pp</b><br/>",
        "Crecimiento ", observado, ": {point.crecimiento_observado:.2f}%<br/>",
        "Crecimiento ", referencia, ": {point.crecimiento_referencia:.2f}%<br/>",
        observado, ": {point.observado:,.1f} miles TM<br/>",
        "Cambio absoluto ", observado, ": {point.incremento_observado:,.1f} miles TM<br/>",
        referencia, ": {point.referencia:,.1f} miles TM<br/>",
        "Cambio absoluto ", referencia, ": {point.incremento_referencia:,.1f} miles TM"
      ), valueSuffix = " pp"
    ) |>
    hc_legend(enabled = FALSE) |>
    hc_exporting(enabled = TRUE)
  estilo_grafico(grafico, 320)
}
