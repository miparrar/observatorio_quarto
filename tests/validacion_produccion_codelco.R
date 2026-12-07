# Comparaciones físicas: porcentajes, brechas y años ausentes.
setwd("perfil")
source("../R/presentacion_perfil.R")
source("../R/produccion_codelco.R")

ejemplo <- compara_produccion(tibble::tibble(
  anio = c(2000L, 2001L, 2003L, 2004L, 2005L),
  observado = c(20, 24, 30, 0, 10),
  referencia = c(100, 110, 120, 120, 130)
))
stopifnot(
  isTRUE(all.equal(ejemplo$participacion[ejemplo$anio == 2001], 100 * 24 / 110)),
  isTRUE(all.equal(ejemplo$crecimiento_observado[ejemplo$anio == 2001], 20)),
  isTRUE(all.equal(ejemplo$crecimiento_referencia[ejemplo$anio == 2001], 10)),
  isTRUE(all.equal(ejemplo$brecha[ejemplo$anio == 2001], 10)),
  ejemplo$incremento_observado[ejemplo$anio == 2001] == 4,
  is.na(ejemplo$participacion[ejemplo$anio == 2002]),
  is.na(ejemplo$brecha[ejemplo$anio == 2003]),
  ejemplo$crecimiento_observado[ejemplo$anio == 2004] == -100,
  is.na(ejemplo$crecimiento_observado[ejemplo$anio == 2005]),
  !any(is.infinite(unlist(ejemplo)))
)

datos <- datos_produccion_codelco()
stopifnot(
  identical(datos$mundo$anio, datos$chile$anio),
  min(datos$mundo$anio) == 2000L,
  max(datos$mundo$anio) == 2025L,
  nrow(datos$mundo) == 26L,
  isTRUE(all.equal(tail(datos$mundo$referencia, 1), 23538.4)),
  isTRUE(all.equal(tail(datos$mundo$observado, 1), 5388.2)),
  isTRUE(all.equal(tail(datos$chile$observado, 1), 1307.2)),
  tail(datos$mundo$brecha, 1) < 0,
  tail(datos$chile$brecha, 1) > 0,
  all(datos$mundo$participacion >= 0 & datos$mundo$participacion <= 100, na.rm = TRUE),
  all(datos$chile$participacion >= 0 & datos$chile$participacion <= 100, na.rm = TRUE)
)
for (serie in datos) {
  fila <- serie |> dplyr::filter(anio == 2025)
  anterior <- serie |> dplyr::filter(anio == 2024)
  stopifnot(
    isTRUE(all.equal(fila$crecimiento_observado, 100 * (fila$observado / anterior$observado - 1))),
    isTRUE(all.equal(fila$brecha, fila$crecimiento_observado - fila$crecimiento_referencia))
  )
}
cuota <- grafico_cuota_produccion(datos$chile, "Codelco en Chile", "Codelco", "Chile")
brecha <- grafico_brecha_produccion(datos$chile, "Codelco frente a Chile", "Codelco", "Chile", 20)
stopifnot(
  cuota$x$hc_opts$series[[1]]$type == "line",
  cuota$x$hc_opts$yAxis[[1]]$labels$format == "{value}%",
  brecha$x$hc_opts$series[[1]]$type == "column",
  brecha$x$hc_opts$yAxis[[1]]$labels$format == "{value} pp"
)
cat("Comparación de producción Codelco: porcentajes, brechas, faltantes y gráficos OK\n")
