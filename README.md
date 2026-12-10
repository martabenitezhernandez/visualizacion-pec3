# PEC 3 · Visualización de datos

Historia visual: **¿Merece la pena esperar al último momento para reservar un hotel de playa?**

Basada en las reservas del resort del Algarve del conjunto de datos *Hotel booking demand* (Antonio, Almeida y Nunes, 2019).

## Estructura

- `R/preparar_datos.R`: lee `../hotel_bookings.csv`, aplica la misma limpieza que el notebook y guarda los resúmenes en `datos/`.
- `datos/`: datos resumidos que usa la web.
- `index.qmd`: la página con la historia y los gráficos (R + plotly).
- `styles.css`: estilos de la página.
- `docs/`: web generada, lista para publicar en GitHub Pages.

## Cómo generarla

1. Abrir el proyecto en RStudio con esta carpeta como directorio de trabajo.
2. Ejecutar `source("R/preparar_datos.R")` (solo hace falta si cambian los datos).
3. En la terminal, ejecutar `quarto render`. La web queda en `docs/index.html`.

Paquetes necesarios: `dplyr`, `tidyr`, `readr` y `plotly`.
