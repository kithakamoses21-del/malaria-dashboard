# Kenya Malaria Intelligence Dashboard

An interactive R Shiny dashboard for exploring the supplied synthetic Kenya village malaria dataset.

## Project structure

```text
R.app/
├── app.R
├── global.R
├── kenya_synthetic_malaria_village_dataset_500.csv
├── kenyan-counties .geojson
├── R/
│   ├── helpers.R
│   └── app_ui_server.R
└── www/
    └── styles.css
```

The app also checks `data/kenya_synthetic_malaria_village_dataset_500.csv` first, so the CSV can be moved into a `data/` folder without changing code.

## Install packages

Run this once in R or RStudio:

```r
install.packages(c(
  "shiny", "bslib", "tidyverse", "plotly", "leaflet", "DT",
  "scales", "htmltools", "htmlwidgets", "readr", "dplyr", "tidyr", "ggplot2",
  "bsicons", "sf"
))
```

`bsicons` is used by the KPI cards. The dashboard validates the core packages at startup and reports any missing package clearly.
`bsicons` is used by the KPI cards and `sf` reads the supplied county GeoJSON. The dashboard validates the core packages at startup and reports any missing package clearly.

## Run locally

Open the project folder in RStudio and run:

```r
shiny::runApp()
```

The dashboard includes year, county, sub-county, month, minimum-incidence, and text search filters. Use the table buttons for CSV/Excel export and the card-level Download CSV button for the filtered data.
The dashboard includes county, year, month, minimum-case, temperature, rainfall, and humidity analysis through the supplied data and sidebar filters. It uses the supplied 47-county GeoJSON for a reactive choropleth, with a rainbow low-to-high burden scale, clickable county details, Plotly charts, correlation heatmap, and county/village tables. Use the table buttons for CSV/Excel export, the map button for an HTML map export, and the card-level Download CSV button for filtered village data.
The county choropleth aggregates village observations by `County` and joins them to `kenyan-counties .geojson`. The CSV does not include ITN coverage, so that measure is intentionally omitted. If a replacement boundary file is used, it should contain a `COUNTY` attribute and be placed in `data/kenyan-counties.geojson` or the project root.

## Deployment

### shinyapps.io

1. Install and configure `rsconnect`.
2. In RStudio, choose **Publish > Publish Application** while `app.R` is open.
3. Select the app files and deploy. Keep the CSV inside the published application directory.

### Posit Connect or Shiny Server

Copy the complete project folder to the server. Ensure the server R installation has all packages listed above, then configure the application entry point as `app.R`.

## Interpretation note

Incidence is calculated as `MalariaCases / Population * 1000`. The CSV does not include ITN coverage, so the ITN KPI deliberately displays `N/A`. The map uses point observations because no county or sub-county polygon geometry is included; add a validated GeoJSON layer later if a true polygon choropleth is required.
