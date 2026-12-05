# Validación de selección y procedencia, sin recalcular indicadores.
setwd("perfil")
source("../R/presentacion_perfil.R")
stopifnot(
  nrow(tg) == 86L,
  nrow(produccion) == 262L,
  nrow(produccion_mundial) == 74L,
  min(produccion_mundial$anio) == 1950L,
  max(produccion_mundial$anio) == 2023L,
  all(names(empresas) %in% unique(tg$empresa)),
  all(unname(empresas) %in% unique(produccion$item))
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
stopifnot(
  nrow(deuda_empresa("collahuasi")) == 0L,
  nrow(deuda_empresa("anglo_sur")) == 0L
)
cat("Validación por empresa y fuentes: OK\n")
