# Regresiones: cobertura veraz, ausencia de extrapolación y rezagos consecutivos.
archivos_financieros <- sort(list.files("data/harvard", full.names = TRUE))
hashes_financieros <- tools::md5sum(archivos_financieros)
setwd("perfil")
source("../R/presentacion_perfil.R")
stopifnot(file.exists("../R/series_financieras.R"))
if (!exists("datos_inversion", mode = "function")) source("../R/series_financieras.R")

# Impide confundir millones de USD con miles o mezclar empresas.
stopifnot(
  identical(datos_inversion("codelco")$anio, 2001:2025),
  isTRUE(all.equal(datos_inversion("anglo_sur")$inversion[[1]], 115.7)),
  isTRUE(all.equal(tail(datos_inversion("escondida")$inversion, 1), 2307.9)),
  isTRUE(all.equal(tail(datos_productividad("codelco")$indice, 1), 84.8)),
  all(is.na(datos_productividad("anglo_sur")$indice[
    datos_productividad("anglo_sur")$anio < 2008]))
)
inventarios_codelco <- datos_inventarios("codelco")
stopifnot(
  is.na(inventarios_codelco$variacion_inventarios[[1]]),
  isTRUE(all.equal(inventarios_codelco$inventarios[[1]], 552647)),
  isTRUE(all.equal(inventarios_codelco$variacion_inventarios[[2]], 47061))
)

# Un salto de años o un stock faltante no produce una variación anual.
inventarios_prueba <- datos_inventarios
environment(inventarios_prueba) <- list2env(list(
  serie_empresa = function(empresa) tibble::tibble(
    anio = c(2000L, 2001L, 2003L, 2004L, 2005L, 2006L),
    inventarios = c(10, 0, 15, NA_real_, 20, 23)
  )
), parent = environment(datos_inventarios))
stopifnot(isTRUE(all.equal(
  inventarios_prueba("codelco")$variacion_inventarios,
  c(NA_real_, -10, NA_real_, NA_real_, NA_real_, 3)
)))

filas <- c("Producción", "TG bruta", "TG neta", "TG industrial", "Renta de la tierra",
           "Capital adelantado", "Inventarios", "Inversión", "Productividad propia",
           "Costos unitarios", "Deuda financiera")
conteos <- list(
  codelco = c(26L, 26L, 26L, 26L, 20L, 26L, 27L, 25L, 21L, 21L, 17L),
  escondida = c(26L, 17L, 17L, 26L, 16L, 17L, 18L, 25L, 21L, 21L, 13L),
  collahuasi = c(26L, 20L, 20L, 26L, 19L, 20L, 21L, 25L, 21L, 21L, 0L),
  anglo_sur = c(26L, 19L, 19L, 26L, 18L, 19L, 20L, 25L, 18L, 21L, 0L)
)
for (empresa in names(conteos)) {
  cobertura <- datos_cobertura(empresa)
  stopifnot(nrow(cobertura) == 297L, !anyDuplicated(cobertura[c("indicador", "anio")]))
  stopifnot(identical(sort(unique(cobertura$anio)), 1999:2025))
  stopifnot(identical(unique(as.character(cobertura$indicador)), filas))
  observados <- vapply(filas, function(fila) sum(cobertura$disponible[
    cobertura$indicador == fila]), integer(1))
  stopifnot(identical(unname(observados), conteos[[empresa]]))
  industrial <- cobertura[cobertura$indicador == "TG industrial", ]
  stopifnot(
    identical(industrial$anio[industrial$disponible], 1999:2024),
    isTRUE(all.equal(industrial$valor[[1]], 0.13397102602054445)),
    isTRUE(all.equal(industrial$valor[[26]], 0.09776033085564827)),
    identical(industrial$valor[industrial$disponible], referencia_industrial$tg_industrial)
  )
}

# El cero publicado cuenta como observación; infinito o NA no cuentan.
cobertura_prueba <- datos_cobertura
serie_original <- serie_empresa
environment(cobertura_prueba) <- list2env(list(
  serie_empresa = function(empresa) {
    datos <- serie_original(empresa)
    datos$inventarios[datos$anio == 2000] <- 0
    datos$inventarios[datos$anio == 2001] <- Inf
    datos
  }
), parent = environment(datos_cobertura))
prueba <- cobertura_prueba("codelco")
stopifnot(
  prueba$disponible[prueba$indicador == "Inventarios" & prueba$anio == 2000],
  !prueba$disponible[prueba$indicador == "Inventarios" & prueba$anio == 2001]
)

mapa <- grafico_cobertura("codelco")
stopifnot(
  identical(mapa$x$hc_opts$series[[1]]$type, "heatmap"),
  length(mapa$x$hc_opts$series[[1]]$data) == 297L,
  identical(mapa$x$hc_opts$yAxis$categories, filas)
)
setwd("..")
stopifnot(identical(tools::md5sum(archivos_financieros), hashes_financieros))
cat("Series financieras: inversión, productividad, inventarios y cobertura homogénea OK\n")
