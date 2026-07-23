# Global data preparation for the Kenya Malaria Intelligence dashboard

required_packages <- c(
  "shiny", "bslib", "tidyverse", "plotly", "leaflet", "DT",
  "scales", "htmltools", "htmlwidgets", "readr", "dplyr", "tidyr", "ggplot2", "bsicons", "sf"
)

missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages) > 0) {
  stop(
    "Install the missing packages before launching the app: ",
    paste(missing_packages, collapse = ", "),
    call. = FALSE
  )
}

suppressPackageStartupMessages({
  library(shiny)
  library(bslib)
  library(tidyverse)
  library(plotly)
  library(leaflet)
  library(DT)
  library(scales)
  library(htmltools)
  library(readr)
  library(dplyr)
  library(tidyr)
  library(ggplot2)
  library(sf)
})

source(file.path("R", "helpers.R"), local = TRUE)

candidate_paths <- c(
  file.path("data", "kenya_synthetic_malaria_village_dataset_500.csv"),
  "kenya_synthetic_malaria_village_dataset_500.csv"
)
data_path <- candidate_paths[file.exists(candidate_paths)][1]
if (is.na(data_path)) {
  stop("Could not find the malaria CSV in the project root or data/ folder.", call. = FALSE)
}

malaria_data <- read_malaria_data(data_path)

boundary_paths <- c(
  file.path("data", "kenyan-counties.geojson"),
  file.path("data", "kenyan-counties .geojson"),
  "kenyan-counties.geojson",
  "kenyan-counties .geojson"
)
boundary_path <- boundary_paths[file.exists(boundary_paths)][1]
county_boundaries <- if (!is.na(boundary_path)) read_county_boundaries(boundary_path) else NULL

# The source data has no ITN field. Keep this explicit so the KPI is never misleading.
itn_available <- FALSE
