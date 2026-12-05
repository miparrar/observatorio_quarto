lee_harvard <- function(dir = 'data/harvard') {
  archivos <- list.files(dir, pattern = '^parte_[0-9]+[.]csv$', full.names = TRUE)
  stopifnot(length(archivos) > 0L)
  datos <- purrr::map(archivos, readr::read_csv, show_col_types = FALSE, col_types = readr::cols(empresa = readr::col_character(), anio = readr::col_integer(), es_anio_semilla = readr::col_logical(), referencia_fuente = readr::col_character(), unidad_fuente = readr::col_character(), .default = readr::col_double())) |> dplyr::bind_rows()
  stopifnot(!anyDuplicated(datos[c('empresa', 'anio')]))
  datos |> dplyr::arrange(empresa, anio)
}
