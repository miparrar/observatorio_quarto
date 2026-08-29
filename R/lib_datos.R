# lib_datos.R - Capa de acceso a datos del Observatorio Minero.
#
# LOCAL (ahora): lee parquet desde cache/ del pipeline observatorio_minero.
# MOTHERDUCK (futuro): consulta DuckDB cloud via extension motherduck.

DATOS_BACKEND <- Sys.getenv("OBS_BACKEND", "local")
DATOS_ROOT <- Sys.getenv(
  "OBS_CACHE_DIR",
  file.path("..", "observatorio_minero", "cache")
)

EMPRESAS <- c("codelco", "escondida", "collahuasi")
NOMBRES <- c(
  codelco = "Codelco",
  escondida = "Escondida",
  collahuasi = "Collahuasi"
)

# Paleta altiplano (espejo exacto de src/estetica.yaml del pipeline)
PALETA <- list(
  fondo         = "#F5F0E8",   # arena
  texto         = "#2D2820",   # basalto
  primario      = "#BC5F33",   # cobre
  secundario    = "#8B6B45",   # cobre quemado
  acento        = "#1D6A96",   # pacifico
  tinta_suave   = "#5C5240",
  acento_claro  = "#D4B89A",   # costa
  datos = c("#BC5F33", "#1D6A96", "#9C7010", "#4E7A3D", "#9C4166")
)

# --- Conector local ---
leer_indicador_local <- function(empresa, indicador) {
  p <- file.path(DATOS_ROOT, empresa, paste0(indicador, ".parquet"))
  if (!fs::file_exists(p)) return(NULL)
  arrow::read_parquet(p) |> dplyr::arrange(anio)
}

# --- Conector Motherduck (futuro) ---
# leer_indicador_motherduck <- function(empresa, indicador) {
#   con <- duckdb::dbConnect(duckdb::duckdb(), "md:observatorio_minero")
#   on.exit(DBI::dbDisconnect(con), add = TRUE)
#   DBI::dbGetQuery(con, sprintf(
#     "SELECT * FROM %s WHERE empresa = '%s' ORDER BY anio",
#     indicador, empresa
#   ))
# }

leer_indicador <- function(empresa, indicador) {
  switch(DATOS_BACKEND,
    local = leer_indicador_local(empresa, indicador),
    stop("Backend desconocido: ", DATOS_BACKEND)
  )
}

cargar_series <- function(indicador) {
  dplyr::bind_rows(lapply(EMPRESAS, leer_indicador, indicador))
}
