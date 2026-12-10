# ==============================================================================
# Preparación de los datos para la visualización de la PEC 3
# Lee hotel_bookings.csv, aplica la misma limpieza que el notebook y guarda en
# la carpeta datos/ solo los resúmenes que necesita la web.
# Se ejecuta desde la carpeta del proyecto: source("R/preparar_datos.R")
# ==============================================================================

library(dplyr)
library(tidyr)
library(readr)

# --- Lectura y limpieza (igual que en el notebook) -----------------------------
x <- read.csv("../hotel_bookings.csv", stringsAsFactors = TRUE)
x <- x[x$adults < 5, ]
x[is.na(x$children), "children"] <- 0
x <- x[x$children < 5 & x$babies < 5, ]
x <- x[x$adr > 0 & x$adr < 1000, ]
x <- x[(x$stays_in_week_nights + x$stays_in_weekend_nights) > 0 &
         (x$adults + x$children + x$babies) > 0, ]

# Fecha de llegada, tramos de antelación y mes en orden de calendario
x$dia <- as.Date(paste(x$arrival_date_year,
                       match(x$arrival_date_month, month.name),
                       x$arrival_date_day_of_month, sep = "-"))
x$antelacion <- cut(x$lead_time,
                    breaks = c(-1, 7, 30, 90, 180, 365, Inf),
                    labels = c("0-7 días", "8-30 días", "1-3 meses",
                               "3-6 meses", "6-12 meses", "Más de 1 año"))
x$mes <- factor(x$arrival_date_month, levels = month.name,
                labels = c("Ene", "Feb", "Mar", "Abr", "May", "Jun",
                           "Jul", "Ago", "Sep", "Oct", "Nov", "Dic"))

# Precio relativo: precio de la reserva entre el precio mediano de su hotel y
# mes (1 = precio habitual de ese mes). Así la temporada no influye.
x <- x %>%
  group_by(hotel, arrival_date_month) %>%
  mutate(adr_relativo = adr / median(adr)) %>%
  ungroup()

# La historia se centra en el resort del Algarve
resort <- x %>% filter(hotel == "Resort Hotel")

dir.create("datos", showWarnings = FALSE)

# --- 1. Precio relativo según la antelación -----------------------------------
resort %>%
  group_by(antelacion) %>%
  summarise(precio_relativo = median(adr_relativo),
            reservas = n()) %>%
  write_csv("datos/precio_antelacion.csv")

# --- 2. Última semana frente a 8-30 días, mes a mes ---------------------------
resort %>%
  filter(antelacion %in% c("0-7 días", "8-30 días")) %>%
  group_by(mes, antelacion) %>%
  summarise(precio_relativo = median(adr_relativo), .groups = "drop") %>%
  pivot_wider(names_from = antelacion, values_from = precio_relativo) %>%
  rename(ultima_semana = `0-7 días`, un_mes_antes = `8-30 días`) %>%
  mutate(ahorro = 1 - ultima_semana / un_mes_antes) %>%
  write_csv("datos/ultima_semana_mes.csv")

# --- 3. De cada 100 reservas: cuántas se cancelan y cuándo --------------------
# Solo cuentan como canceladas las de estado "Canceled" (los No-Show quedan en
# "no se cancelan", porque no avisan).
resort <- resort %>%
  mutate(fecha_estado = as.Date(as.character(reservation_status_date)),
         dias_antes = as.numeric(dia - fecha_estado),
         cancelada = reservation_status == "Canceled")

resort %>%
  summarise(no_se_cancelan = sum(!cancelada),
            se_cancelan_antes = sum(cancelada & dias_antes > 7),
            se_cancelan_ultima_semana = sum(cancelada & dias_antes <= 7)) %>%
  pivot_longer(everything(), names_to = "grupo", values_to = "reservas") %>%
  mutate(de_cada_100 = 100 * reservas / sum(reservas)) %>%
  write_csv("datos/cancelaciones_100.csv")

# --- 4. Cuándo se cancelan, contando sobre el total de reservas -------------
# Para cada tramo de tiempo antes de la llegada, cuántas reservas de cada 100
# (del total, incluidas las que no se cancelan) se cancelan en ese tramo.
resort %>%
  mutate(tramo = ifelse(!cancelada, "No se cancelan",
                        as.character(cut(dias_antes,
                                         breaks = c(-Inf, 7, 30, 90, 180, 365, Inf),
                                         labels = c("Última semana", "8-30 días", "1-3 meses",
                                                    "3-6 meses", "6-12 meses", "Más de 1 año"))))) %>%
  count(tramo, name = "reservas") %>%
  mutate(de_cada_100 = 100 * reservas / sum(reservas)) %>%
  write_csv("datos/cancelaciones_tramo.csv")

# Individuales (sin grupos ni cupos de agencias), para las cifras del texto
individuales <- resort %>%
  filter(cancelada, market_segment != "Groups", deposit_type != "Non Refund") %>%
  mutate(dias_desde_reserva = lead_time - dias_antes)

# --- 5. Cifras clave para los textos de la web ---------------------------------
ant <- read_csv("datos/precio_antelacion.csv", show_col_types = FALSE)
tibble(
  reservas_resort = nrow(resort),
  anio_inicio = min(resort$arrival_date_year),
  anio_fin = max(resort$arrival_date_year),
  ahorro_ultima_vs_mes = 1 - ant$precio_relativo[1] / ant$precio_relativo[2],
  cancelaciones_individuales = nrow(individuales),
  mediana_dias_antes = median(individuales$dias_antes),
  en_3_dias_tras_reservar = mean(individuales$dias_desde_reserva <= 3)
) %>%
  write_csv("datos/cifras.csv")
