# Índice común: normalización, faltantes y valores originales.
setwd("perfil")
source("../R/presentacion_perfil.R")

ejemplo <- tibble::tibble(
  anio = c(2000L, 2001L, 2003L, 2004L),
  precio = c(10, 20, 40, 50), tg_bruta = c(.2, .1, -.1, NA_real_)
)
resultado <- indexa_precio_tg(ejemplo)
stopifnot(
  resultado$anio_base == 2000L,
  identical(resultado$datos$anio, 2000:2004),
  isTRUE(all.equal(resultado$datos$indice_precio, c(100, 200, NA, 400, 500))),
  isTRUE(all.equal(resultado$datos$indice_tg, c(100, 50, NA, -50, NA))),
  isTRUE(all.equal(resultado$datos$tg_bruta, c(.2, .1, NA, -.1, NA_real_))),
  indexa_precio_tg(ejemplo, 2001L)$anio_base == 2001L,
  inherits(tryCatch(indexa_precio_tg(tibble::tibble(anio = 2000L, precio = 0, tg_bruta = .2)), error = identity), "error"),
  inherits(tryCatch(indexa_precio_tg(tibble::tibble(anio = 2000L, precio = 10, tg_bruta = NA_real_)), error = identity), "error"),
  inherits(tryCatch(indexa_precio_tg(dplyr::bind_rows(ejemplo, ejemplo[1, ])), error = identity), "error")
)

for (empresa in names(empresas)) {
  resultado <- datos_precio_tg(empresa)
  base <- resultado$datos |> dplyr::filter(anio == resultado$anio_base)
  stopifnot(
    isTRUE(all.equal(base$indice_precio, 100)),
    isTRUE(all.equal(base$indice_tg, 100)),
    max(resultado$datos$anio) == 2025L
  )
}
resultado <- datos_precio_tg("codelco")
ultimo <- resultado$datos |> dplyr::filter(anio == 2025)
stopifnot(
  resultado$anio_base == 2009L,
  isTRUE(all.equal(ultimo$precio, 451.09)),
  isTRUE(all.equal(ultimo$tg_bruta, serie_empresa("codelco")$tg_bruta[serie_empresa("codelco")$anio == 2025])),
  isTRUE(all.equal(ultimo$indice_precio, 100 * 451.09 / resultado$datos$precio[resultado$datos$anio == 2009])),
  isTRUE(all.equal(ultimo$indice_tg, 100 * ultimo$tg_bruta / resultado$datos$tg_bruta[resultado$datos$anio == 2009]))
)
grafico <- grafico_precio_tg("codelco")
stopifnot(
  length(grafico$x$hc_opts$series) == 2L,
  all(vapply(grafico$x$hc_opts$series, function(s) s$data[[which(vapply(s$data, function(p) p$x == 2009, logical(1)))]]$y == 100, logical(1))),
  grepl("2009 = 100", grafico$x$hc_opts$yAxis[[1]]$title$text, fixed = TRUE)
)
cat("Precio BML y TG bruta: base común, faltantes y cobertura 2025 OK\n")
