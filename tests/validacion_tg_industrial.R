setwd("perfil")
source("../R/presentacion_perfil.R")

for (empresa in names(empresas)) {
  datos <- datos_tasas_ganancia(empresa)
  referencia <- datos |> dplyr::filter(!is.na(tg_industrial))
  stopifnot(
    identical(as.integer(referencia$anio), 1999:2024),
    nrow(referencia) == 26L,
    isTRUE(all.equal(referencia$tg_industrial[[1]], 0.13397102602054445)),
    isTRUE(all.equal(tail(referencia$tg_industrial, 1), 0.09776033085564827)),
    all(is.na(datos$tg_industrial[datos$anio > 2024]))
  )
  original <- serie_empresa(empresa)
  stopifnot(isTRUE(all.equal(original$tg_bruta, datos$tg_bruta[match(original$anio, datos$anio)])))
  disponibles <- original |> dplyr::filter(!is.na(tg_industrial))
  stopifnot(isTRUE(all.equal(disponibles$tg_industrial,
                            referencia$tg_industrial[match(disponibles$anio, referencia$anio)])))
}
grafico <- grafico_tasas_ganancia("codelco")
stopifnot(
  grafico$x$hc_opts$yAxis[[1]]$labels$format == "{value}%",
  any(grepl("1999–2024", vapply(grafico$x$hc_opts$series, function(s) s$name, character(1)), fixed = TRUE))
)
cat("TG industrial: 26 años (1999–2024), coincidencia con referencia previa y TG bruta intacta OK\n")
