# Reusable data, formatting, plotting, and map helpers

month_levels <- c("Jan", "Feb", "Mar", "Apr", "May", "Jun",
                  "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")

read_malaria_data <- function(path) {
  raw <- readr::read_csv(path, show_col_types = FALSE, na = c("", "NA", "NaN"))
  required <- c("ID", "County", "SubCounty", "Village", "Latitude", "Longitude",
                "MalariaCases", "Population", "Rainfall", "Temperature", "Humidity",
                "Elevation", "NDVI", "Month", "Year")
  missing <- setdiff(required, names(raw))
  if (length(missing) > 0) {
    stop("The CSV is missing required columns: ", paste(missing, collapse = ", "), call. = FALSE)
  }

  cleaned <- raw |>
    mutate(
      across(c(Latitude, Longitude, MalariaCases, Population, Rainfall,
               Temperature, Humidity, Elevation, NDVI, Year), as.numeric),
      County = as.character(County),
      SubCounty = as.character(SubCounty),
      Village = as.character(Village),
      Month = factor(Month, levels = month_levels, ordered = TRUE),
      Incidence = if_else(Population > 0, MalariaCases / Population * 1000, NA_real_),
      Risk = risk_class(Incidence),
      RecordLabel = paste(County, SubCounty, Village, sep = " | ")
    ) |>
    filter(!is.na(Latitude), !is.na(Longitude), !is.na(County))

  if (nrow(cleaned) == 0) stop("The CSV contains no usable observations.", call. = FALSE)
  cleaned
}

read_county_boundaries <- function(path) {
  boundaries <- sf::st_read(path, quiet = TRUE) |>
    sf::st_transform(4326)
  county_field <- names(boundaries)[toupper(names(boundaries)) == "COUNTY"][1]
  if (is.na(county_field)) {
    stop("The boundary file must contain a COUNTY field.", call. = FALSE)
  }
  boundaries |>
    mutate(County = as.character(.data[[county_field]])) |>
    select(County, geometry)
}

county_summary <- function(data) {
  data |>
    group_by(County) |>
    summarise(
      MalariaCases = sum(MalariaCases, na.rm = TRUE),
      Population = sum(Population, na.rm = TRUE),
      Temperature = mean(Temperature, na.rm = TRUE),
      Rainfall = mean(Rainfall, na.rm = TRUE),
      Humidity = mean(Humidity, na.rm = TRUE),
      Incidence = if_else(Population > 0, MalariaCases / Population * 1000, NA_real_),
      Records = n(),
      .groups = "drop"
    ) |>
    mutate(Risk = risk_class(Incidence))
}

risk_class <- function(incidence) {
  case_when(
    is.na(incidence) ~ "Unknown",
    incidence >= 8 ~ "High",
    incidence >= 4 ~ "Moderate",
    TRUE ~ "Low"
  )
}

filter_malaria_data <- function(data, years, counties, subcounties, months,
                                incidence_threshold, search_text) {
  filtered <- data |>
    filter(
      Year %in% years,
      County %in% counties,
      SubCounty %in% subcounties,
      as.character(Month) %in% months,
      Incidence >= incidence_threshold
    )

  if (nzchar(trimws(search_text))) {
    needle <- tolower(trimws(search_text))
    filtered <- filtered |>
      filter(str_detect(tolower(RecordLabel), fixed(needle)))
  }
  filtered
}

summarise_malaria <- function(data) {
  data |>
    summarise(
      cases = sum(MalariaCases, na.rm = TRUE),
      population = sum(Population, na.rm = TRUE),
      incidence = if_else(population > 0, cases / population * 1000, NA_real_),
      rainfall = mean(Rainfall, na.rm = TRUE),
      temperature = mean(Temperature, na.rm = TRUE),
      high_risk = sum(Risk == "High", na.rm = TRUE),
      .groups = "drop"
    )
}

format_number <- function(value, digits = 0) {
  if (length(value) == 0) return("-")
  formatted <- scales::number(value, accuracy = 10^(-digits), big.mark = ",", trim = TRUE)
  formatted[is.na(value)] <- "-"
  formatted
}

format_incidence <- function(value) {
  if (length(value) == 0 || is.na(value)) return("-")
  paste0(format_number(value, 1), " / 1,000")
}

safe_range <- function(values) {
  values <- values[is.finite(values)]
  if (length(values) < 2 || diff(range(values)) == 0) c(0, 1) else range(values)
}

empty_plot <- function(message = "No observations match the current filters") {
  ggplot() +
    annotate("text", x = 0, y = 0, label = message, size = 5, colour = "#637083") +
    theme_void()
}

plot_theme <- function() {
  theme_minimal(base_family = "sans") +
    theme(
      plot.title = element_text(face = "bold", colour = "#16202A", size = 14),
      plot.subtitle = element_text(colour = "#637083"),
      axis.title = element_text(colour = "#637083"),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = "#E7EBEF"),
      legend.position = "bottom"
    )
}

plot_monthly_trend <- function(data) {
  if (nrow(data) == 0) return(empty_plot())
  monthly <- data |>
    group_by(Month) |>
    summarise(cases = sum(MalariaCases, na.rm = TRUE), .groups = "drop") |>
    complete(Month = factor(month_levels, levels = month_levels, ordered = TRUE), fill = list(cases = 0))
  ggplot(monthly, aes(Month, cases, group = 1, text = paste0("Cases: ", format_number(cases)))) +
    geom_area(fill = "#D96B4C", alpha = 0.18) +
    geom_line(colour = "#B84E36", linewidth = 1.2) +
    geom_point(colour = "#B84E36", size = 2) +
    labs(title = "Seasonal malaria pattern", x = NULL, y = "Cases") + plot_theme()
}

plot_annual_trend <- function(data) {
  if (nrow(data) == 0) return(empty_plot())
  annual <- data |>
    group_by(Year) |>
    summarise(cases = sum(MalariaCases, na.rm = TRUE), .groups = "drop")
  ggplot(annual, aes(Year, cases, text = paste0("Year: ", Year, "<br>Cases: ", format_number(cases)))) +
    geom_col(fill = "#28666E", width = 0.65) +
    geom_text(aes(label = format_number(cases)), vjust = -0.35, size = 3.5) +
    labs(title = "Annual cases", x = NULL, y = "Cases") + plot_theme()
}

plot_top_counties <- function(data) {
  if (nrow(data) == 0) return(empty_plot())
  top <- data |>
    group_by(County) |>
    summarise(cases = sum(MalariaCases, na.rm = TRUE), .groups = "drop") |>
    slice_max(cases, n = 10) |>
    arrange(cases) |>
    mutate(County = factor(County, levels = County))
  ggplot(top, aes(County, cases, text = paste0(County, "<br>Cases: ", format_number(cases)))) +
    geom_col(fill = "#E5A93D") + coord_flip() +
    labs(title = "Counties with the most cases", x = NULL, y = "Cases") + plot_theme()
}

plot_environment <- function(data, x_col, x_label, colour) {
  if (nrow(data) < 2) return(empty_plot())
  ggplot(data, aes(.data[[x_col]], MalariaCases, text = paste0(
    "County: ", County, "<br>Cases: ", MalariaCases))) +
    geom_point(alpha = 0.62, colour = colour, size = 2.4) +
    geom_smooth(method = "lm", se = FALSE, colour = "#16202A", linewidth = 0.8) +
    labs(title = paste("Cases vs", x_label), x = x_label, y = "Malaria cases") + plot_theme()
}

plot_case_histogram <- function(data) {
  if (nrow(data) == 0) return(empty_plot())
  ggplot(data, aes(MalariaCases, text = paste0("Cases: ", MalariaCases))) +
    geom_histogram(bins = 14, fill = "#E5A93D", colour = "white") +
    labs(title = "Distribution of village cases", x = "Malaria cases", y = "Village records") + plot_theme()
}

plot_correlation <- function(data) {
  variables <- data |>
    select(MalariaCases, Temperature, Rainfall, Humidity) |>
    rename(Cases = MalariaCases) |>
    select(where(is.numeric))
  if (nrow(variables) < 2) return(empty_plot())
  correlation <- cor(variables, use = "pairwise.complete.obs") |>
    as.data.frame() |>
    rownames_to_column("Variable1") |>
    pivot_longer(-Variable1, names_to = "Variable2", values_to = "Correlation")
  ggplot(correlation, aes(Variable1, Variable2, fill = Correlation,
                         text = paste0(Variable1, " / ", Variable2, ": ", round(Correlation, 2)))) +
    geom_tile(colour = "white") +
    scale_fill_gradientn(colours = grDevices::rainbow(7, start = 0.02, end = 0.98), limits = c(-1, 1)) +
    labs(title = "Pearson correlation", x = NULL, y = NULL, fill = "r") + plot_theme() +
    theme(axis.text.x = element_text(angle = 35, hjust = 1))
}

map_palette <- function(values) {
  # Rainbow palette follows the requested low-to-high visual encoding.
  colorNumeric(palette = grDevices::rainbow(7, start = 0.02, end = 0.98),
               domain = safe_range(values), na.color = "#C9D1D9")
}
