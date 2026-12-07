setwd("perfil")
source("../R/presentacion_perfil.R")
for (empresa in names(empresas)) {
  datos <- datos_ganancia_normal(empresa)
  base <- serie_empresa(empresa)
  stopifnot(nrow(datos) > 0L, max(datos$anio) == 2024L,
            all(datos$anio %in% referencia_industrial$anio),
            isTRUE(all.equal(datos$ganancia_bruta,
              base$ganancia_bruta[match(datos$anio, base$anio)])),
            isTRUE(all.equal(datos$ganancia_normal,
              datos$kta * datos$tg_industrial)),
            isTRUE(all.equal(datos$brecha,
              datos$ganancia_bruta - datos$ganancia_normal)))
  grafico <- grafico_ganancia_normal(empresa)
  stopifnot(identical(vapply(grafico$x$hc_opts$series, `[[`, "", "type"),
                      c("line", "line", "column")),
            identical(grafico$x$hc_opts$yAxis$title$text, "Millones de USD"))
}
cat("Ganancia normal y brecha imputadas con TG industrial: OK\n")
