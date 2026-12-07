# Un único tamaño de widget y de dibujo para los gráficos de los perfiles.
estilo_grafico <- function(grafico, altura = 360) {
  grafico$width <- "100%"
  grafico$height <- altura
  grafico$x$hc_opts$chart$width <- NULL
  grafico$x$hc_opts$chart$height <- NULL
  grafico$sizingPolicy$padding <- 0
  grafico$sizingPolicy$fill <- FALSE
  grafico$sizingPolicy$knitr$figure <- FALSE
  grafico
}

color_serie <- function(nombre) {
  colores <- c(
    "Bruta" = "#BC5F33", "TG bruta" = "#BC5F33",
    "Industrial de referencia (1999–2024)" = "#1D6A96",
    "Ganancia bruta" = "#BC5F33", "Ganancia normal" = "#1D6A96",
    "Renta de la tierra" = "#7E6C93",
    "Chile" = "#1D6A96", "Mundo" = "#8B6B45",
    "Promedio Chile" = "#BC5F33", "Concentradora" = "#1D6A96",
    "Lixiviación en pilas" = "#AD7E35", "Lixiviación ROM/dump" = "#477D69",
    "Codelco" = "#BC5F33", "Escondida" = "#477D69",
    "Collahuasi" = "#7E6C93", "Anglo American Sur" = "#AD7E35",
    "GMP-10" = "#1D6A96",
    "Fijo" = "#BC5F33", "Circulante constante" = "#1D6A96",
    "Variable" = "#477D69",
    "Inventarios" = "#1D6A96", "Variación anual" = "#BC5F33",
    "Deuda financiera" = "#BC5F33", "Deuda total" = "#1D6A96",
    "Impuesto a la renta" = "#1D6A96", "Impuesto específico" = "#477D69",
    "Impuesto adicional" = "#7E6C93", "Impuestos Codelco" = "#AD7E35",
    "Ley reservada del cobre" = "#8B6B45", "Utilidades pagadas" = "#5B7779"
  )
  if (nombre %in% names(colores)) return(unname(colores[[nombre]]))
  paleta <- c("#BC5F33", "#1D6A96", "#8B6B45", "#7E6C93", "#477D69", "#AD7E35")
  codigo <- sum(utf8ToInt(enc2utf8(nombre)))
  paleta[[codigo %% length(paleta) + 1L]]
}
