# Activa renv solo cuando la librería del proyecto está presente.
# En CI y en Connect Cloud esa librería no se versiona (renv/.gitignore), y
# activar renv ahí reemplaza .libPaths() por una ruta vacía y el render falla.
if (file.exists("renv/activate.R") && dir.exists("renv/library")) {
  source("renv/activate.R")
}
