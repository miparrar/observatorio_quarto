# Referencia no minera independiente del período contable de cada empresa.
# Los valores son los guardados en la fuente documentada, sin extrapolación.
referencia_industrial <- readr::read_csv("../data/referencias/tg_industrial_1999_2024.csv", show_col_types = FALSE)
stopifnot(!anyDuplicated(referencia_industrial$anio))

datos_tasas_ganancia <- function(empresa) {
  serie_empresa(empresa) |>
    select(anio, tg_bruta) |>
    full_join(referencia_industrial |> select(anio, tg_industrial), by = "anio") |>
    arrange(anio)
}

grafico_tasas_ganancia <- function(empresa) {
  periodo <- range(referencia_industrial$anio[!is.na(referencia_industrial$tg_industrial)])
  nombre <- sprintf("Industrial de referencia (%d–%d)", periodo[[1]], periodo[[2]])
  presenta_serie(
    datos_tasas_ganancia(empresa), c("tg_bruta", "tg_industrial"),
    "Tasas de ganancia", "Porcentaje (%)",
    c(tg_bruta = "Bruta", tg_industrial = nombre), porcentaje = TRUE
  )
}
