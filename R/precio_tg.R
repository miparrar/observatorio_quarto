# Comparación visual: cada serie se divide por su propio valor en el mismo año base.
# La TG publicada y el precio nominal se conservan como valores originales.
precio_anuario <- readr::read_csv("../data/cochilco/precio_cobre_anual_2000_2025.csv", show_col_types = FALSE)

indexa_precio_tg <- function(datos, anio_base = NULL) {
  stopifnot(
    all(c("anio", "precio", "tg_bruta") %in% names(datos)),
    nrow(datos) > 0L, !anyNA(datos$anio), !anyDuplicated(datos$anio),
    all(datos$anio == as.integer(datos$anio)),
    all(is.finite(datos$precio) | is.na(datos$precio)),
    all(is.finite(datos$tg_bruta) | is.na(datos$tg_bruta))
  )
  datos <- datos |>
    select(anio, precio, tg_bruta) |>
    mutate(anio = as.integer(anio)) |>
    tidyr::complete(anio = seq.int(min(anio), max(anio))) |>
    arrange(anio)
  candidatos <- datos |> filter(is.finite(precio), is.finite(tg_bruta), precio > 0, tg_bruta > 0)
  if (is.null(anio_base)) {
    if (!nrow(candidatos)) stop("No hay un año común con valores positivos para construir la base.")
    anio_base <- candidatos$anio[[1]]
  }
  stopifnot(length(anio_base) == 1L, !is.na(anio_base))
  base <- candidatos |> filter(anio == anio_base)
  if (nrow(base) != 1L) stop("El año base debe tener precio y TG bruta positivos y disponibles.")
  list(
    anio_base = as.integer(anio_base),
    datos = datos |> mutate(
      indice_precio = 100 * (precio / base$precio[[1]]),
      indice_tg = 100 * (tg_bruta / base$tg_bruta[[1]])
    )
  )
}

datos_precio_tg <- function(empresa) {
  stopifnot(empresa %in% names(empresas))
  precios <- precio_anuario |>
    filter(serie == "bml_c_us_lb") |>
    transmute(anio, precio = valor)
  ganancias <- serie_empresa(empresa) |> select(anio, tg_bruta)
  stopifnot(!anyDuplicated(precios$anio))
  inicio <- max(min(precios$anio[is.finite(precios$precio)]),
                min(ganancias$anio[is.finite(ganancias$tg_bruta)]))
  full_join(precios, ganancias, by = "anio") |>
    filter(anio >= inicio) |>
    indexa_precio_tg(2009L)
}

grafico_precio_tg <- function(empresa) {
  comparacion <- datos_precio_tg(empresa)
  datos <- comparacion$datos
  puntos_precio <- datos |>
    transmute(x = anio, y = indice_precio, valor_original = precio, unidad_original = "cUS$/lb")
  puntos_tg <- datos |>
    transmute(x = anio, y = indice_tg, valor_original = 100 * tg_bruta, unidad_original = "%")
  grafico <- highcharter::highchart() |>
    hc_chart(backgroundColor = "transparent") |>
    hc_title(text = "Precio del cobre y TG bruta") |>
    hc_add_series(name = "Precio del cobre (BML)", type = "line", color = "#8B6B45",
                  data = list_parse(puntos_precio)) |>
    hc_add_series(name = "TG bruta", type = "line", color = color_serie("TG bruta"),
                  data = list_parse(puntos_tg)) |>
    hc_plotOptions(line = list(connectNulls = FALSE, marker = list(enabled = FALSE))) |>
    hc_xAxis(title = list(text = NULL), allowDecimals = FALSE) |>
    hc_yAxis(
      title = list(text = paste0("Índice (", comparacion$anio_base, " = 100)")),
      labels = list(enabled = TRUE),
      plotLines = list(list(value = 100, color = "#8B6B45", width = 1, dashStyle = "ShortDash"))
    ) |>
    hc_tooltip(
      shared = TRUE, headerFormat = "<b>{point.x:.0f}</b><br/>",
      pointFormat = paste0(
        '<span style="color:{series.color}">{series.name}</span>: <b>{point.y:.2f}</b><br/>',
        'Valor original: {point.valor_original:.2f} {point.unidad_original}<br/>'
      )
    ) |>
    hc_legend(align = "center", verticalAlign = "bottom") |>
    hc_exporting(enabled = TRUE)
  estilo_grafico(grafico, 360)
}
