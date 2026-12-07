# Presentación breve de cada empresa con los indicadores contables publicados.
ficha_perfil <- function(empresa) {
  stopifnot(empresa %in% names(nombres))
  datos <- serie_empresa(empresa) |>
    dplyr::filter(is.finite(tg_bruta), is.finite(ganancia_bruta), is.finite(kta)) |>
    dplyr::arrange(anio)
  if (!nrow(datos)) return(knitr::asis_output(""))
  ultimo <- datos[nrow(datos), ]
  formato <- function(valor, digitos = 1) {
    formatC(valor, format = "f", digits = digitos, big.mark = ".", decimal.mark = ",")
  }
  cifra <- function(etiqueta, valor, nota) {
    sprintf(
      '<div class="perfil-kpi"><span class="perfil-kpi-etiqueta">%s</span><strong class="perfil-kpi-valor">%s</strong><span class="perfil-kpi-nota">%s</span></div>',
      etiqueta, valor, nota
    )
  }
  html <- sprintf(
    paste0('<section class="perfil-identidad" aria-label="Resumen de %s">',
      '<div class="perfil-identidad-cabecera"><span class="perfil-identidad-nombre">%s</span>',
      '<span class="perfil-identidad-periodo">Resultados financieros hasta %d</span></div>',
      '<div class="perfil-kpis">%s%s%s</div></section>'),
    htmltools::htmlEscape(nombres[[empresa]]),
    htmltools::htmlEscape(nombres[[empresa]]),
    ultimo$anio,
    cifra("Tasa de ganancia bruta", paste0(formato(100 * ultimo$tg_bruta), "%"), "resultado del ejercicio"),
    cifra("Ganancia bruta", formato(ultimo$ganancia_bruta / 1000), "millones de USD"),
    cifra("Capital adelantado", formato(ultimo$kta / 1000), "millones de USD")
  )
  knitr::asis_output(html)
}
