# Costo total unitario real por empresa (COCHILCO, Tabla 2.5; base 2005 = 100).
# Los ceros sin observación de los agregados GMP-10 ya vienen como faltantes en el CSV.
costo_unitario <- readr::read_csv("../data/cochilco/costo_unitario_empresa_2005_2025.csv",
                                  show_col_types = FALSE)

datos_costo_unitario <- function() {
  stopifnot(!anyDuplicated(costo_unitario[c("empresa", "anio")]))
  costo_unitario |> dplyr::select(empresa, anio, indice)
}

grafico_costo_unitario <- function(empresa) {
  stopifnot(empresa %in% names(nombres))
  datos <- costo_unitario |>
    dplyr::filter(.data$empresa %in% c(nombres[[.env$empresa]], "GMP-10")) |>
    dplyr::select(anio, empresa, indice) |>
    tidyr::pivot_wider(names_from = empresa, values_from = indice)
  columnas <- setdiff(names(datos), "anio")
  presenta_serie(datos, columnas, "Costo total unitario real", "Índice (2005 = 100)")
}

formato_factor <- function(x) {
  ifelse(is.na(x), "—", paste0("×", formatC(x, format = "f", digits = 1, decimal.mark = ",")))
}

# Cuánto se multiplicó el índice desde 2005 en cada corte quinquenal.
factores_costo_unitario <- function(anios = c(2010L, 2015L, 2020L, 2025L)) {
  datos <- datos_costo_unitario()
  base <- datos |>
    dplyr::filter(anio == min(anio)) |>
    dplyr::transmute(empresa, base = indice)
  datos |>
    dplyr::filter(anio %in% anios) |>
    dplyr::left_join(base, by = "empresa") |>
    dplyr::transmute(empresa, anio, factor = indice / base) |>
    tidyr::pivot_wider(names_from = anio, values_from = factor)
}

# Tabla HTML: la empresa del perfil se destaca en marrón sin depender de kableExtra.
tabla_costo_unitario <- function(empresa, anios = c(2010L, 2015L, 2020L, 2025L)) {
  stopifnot(empresa %in% names(nombres))
  tabla <- factores_costo_unitario(anios)
  ultimo <- as.character(max(anios))
  tabla <- tabla[order(tabla[[ultimo]], decreasing = TRUE, na.last = TRUE), ]
  encabezado <- paste0(
    '<tr><th class="perfil-tabla-empresa">Empresa</th>',
    paste0("<th>", anios, "</th>", collapse = ""), "</tr>"
  )
  filas <- vapply(seq_len(nrow(tabla)), function(i) {
    clase <- if (identical(tabla$empresa[[i]], nombres[[empresa]])) {
      ' class="perfil-tabla-destacada"'
    } else {
      ""
    }
    valores <- vapply(anios, function(a) tabla[[as.character(a)]][[i]], numeric(1))
    celdas <- paste0("<td>", formato_factor(valores), "</td>", collapse = "")
    sprintf('<tr%s><th>%s</th>%s</tr>', clase,
            htmltools::htmlEscape(tabla$empresa[[i]]), celdas)
  }, character(1))

  knitr::asis_output(paste0(
    '<table class="perfil-tabla-costos">',
    '<caption>Cuánto se multiplicó el costo unitario real desde 2005</caption>',
    '<thead>', encabezado, '</thead><tbody>',
    paste(filas, collapse = "\n"), '</tbody></table>'
  ))
}
