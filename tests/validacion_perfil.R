# Validación de selección y procedencia, sin recalcular indicadores.
setwd("perfil")
source("../R/presentacion_perfil.R")
stopifnot(
  nrow(tg) == 86L,
  nrow(produccion) == 130L,
  nrow(produccion_mundial) == 26L,
  nrow(produccion_mundial_anuario) == 26L,
  nrow(produccion_faenas_anuario) == 962L,
  min(produccion_mundial_anuario$anio) == 2000L,
  max(produccion_mundial_anuario$anio) == 2025L,
  isTRUE(all.equal(tail(produccion_empresa("codelco")$Codelco, 1), 1307.2)),
  nrow(ley_mineral) == 104L,
  all(ley_mineral$anio >= 2000L & ley_mineral$anio <= 2025L),
  all(ley_mineral$ley_pct > 0 & ley_mineral$ley_pct < 3, na.rm = TRUE),
  identical(sort(unique(ley_mineral$proceso)), sort(c("concentradora", "lixiviacion_heap", "lixiviacion_dump_rom", "promedio_chile"))),
  isTRUE(all.equal(ley_mineral$ley_pct[ley_mineral$anio == 2025 & ley_mineral$proceso == "promedio_chile"], 0.58)),
  min(produccion_mundial$anio) == 2000L,
  max(produccion_mundial$anio) == 2025L,
  all(names(empresas) %in% unique(tg$empresa)),
  all(names(empresas) %in% unique(produccion$empresa))
)
for (id in names(empresas)) {
  fin <- serie_empresa(id)
  fis <- produccion_empresa(id)
  de <- deuda_empresa(id)
  stopifnot(
    nrow(fin) > 0L,
    all(fin$empresa == id),
    any(!is.na(fis[[nombres[[id]]]])),
    all(de$empresa == id)
  )
}
esperados_2025 <- c(codelco = 1307.2, escondida = 1345.1,
                    collahuasi = 406.0, anglo_sur = 207.2)
for (id in names(esperados_2025)) {
  fila <- produccion_empresa(id) |>
    dplyr::filter(anio == 2025L)
  stopifnot(
    nrow(fila) == 1L,
    isTRUE(all.equal(fila[[nombres[[id]]]], unname(esperados_2025[[id]]))),
    isTRUE(all.equal(fila$Chile, 5388.2))
  )
}
stopifnot(
  nrow(deuda_empresa("collahuasi")) == 0L,
  nrow(deuda_empresa("anglo_sur")) == 0L
)
cat("Validación por empresa y fuentes: OK\n")
