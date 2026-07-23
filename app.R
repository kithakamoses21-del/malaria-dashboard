# Kenya Malaria Intelligence Dashboard
# Launch locally with: shiny::runApp()

source("global.R", local = TRUE)

ui <- page_navbar(
  title = div(class = "brand-mark", span(class = "brand-dot"), "KENYA MALARIA SURVEILLANCE"),
  id = "main_nav",
  theme = bs_theme(
    version = 5,
    bg = "#F4F7F6",
    fg = "#16202A",
    primary = "#28666E",
    secondary = "#D96B4C",
    font_scale = 0.94
  ),
  header = tagList(
    tags$link(rel = "stylesheet", type = "text/css", href = "styles.css"),
    tags$link(rel = "preconnect", href = "https://fonts.googleapis.com"),
    tags$link(rel = "preconnect", href = "https://fonts.gstatic.com", crossorigin = "anonymous"),
    tags$link(href = "https://fonts.googleapis.com/css2?family=DM+Sans:wght@400;500;600;700&family=Space+Grotesk:wght@500;600;700&display=swap", rel = "stylesheet")
  ),
  nav_panel(
    "Overview",
    layout_sidebar(
      sidebar = sidebar(
        width = 280,
        open = "desktop",
        div(class = "sidebar-intro", span(class = "eyebrow"), h5("Explore the signal"), p("Adjust the view to compare malaria patterns across time and place.")),
        selectizeInput("year", "Year", choices = sort(unique(malaria_data$Year)), multiple = TRUE, selected = sort(unique(malaria_data$Year))),
        selectizeInput("county", "County", choices = sort(unique(malaria_data$County)), multiple = TRUE, selected = sort(unique(malaria_data$County))),
        selectizeInput("subcounty", "Sub-county", choices = sort(unique(malaria_data$SubCounty)), multiple = TRUE, selected = sort(unique(malaria_data$SubCounty))),
        selectizeInput("month", "Month", choices = month_levels, multiple = TRUE, selected = month_levels),
        sliderInput("incidence_threshold", "Minimum incidence / 1,000", min = 0, max = max(malaria_data$Incidence, na.rm = TRUE), value = 0, step = 0.1),
        textInput("search", "Search village or district", placeholder = "e.g. Kisumu, Tassia..."),
        actionButton("reset", "Reset filters", class = "btn-reset", icon = icon("rotate-left")),
        hr(),
        div(class = "source-note", strong("Dataset"), p("500 synthetic village observations, 2022-2024. County boundaries are loaded from the supplied GeoJSON."))
      ),
      div(
        class = "dashboard-shell",
        div(class = "page-kicker", "PUBLIC HEALTH / SITUATIONAL AWARENESS"),
        div(class = "page-heading", h1("Malaria across Kenya"), p("Explore county burden, hotspots, and environmental context from the supplied malaria observations.")),
        div(class = "notice-strip", icon("circle-info"), span("Rainbow map scale: low burden moves from violet/blue through green and yellow to red at the highest burden. Click a county for detail.")),
        layout_column_wrap(
          width = 1/4,
          value_box(title = "Total cases", value = textOutput("kpi_cases", inline = TRUE), showcase = bsicons::bs_icon("activity", size = "1.5em"), theme = "primary"),
          value_box(title = "Counties in view", value = textOutput("kpi_counties", inline = TRUE), showcase = bsicons::bs_icon("map", size = "1.5em"), theme = "secondary"),
          value_box(title = "Highest burden", value = textOutput("kpi_highest", inline = TRUE), showcase = bsicons::bs_icon("arrow-up-circle", size = "1.5em"), theme = "warning"),
          value_box(title = "Lowest burden", value = textOutput("kpi_lowest", inline = TRUE), showcase = bsicons::bs_icon("arrow-down-circle", size = "1.5em"), theme = "success")
        ),
        layout_column_wrap(
          width = 1/4,
          value_box(title = "Average cases / county", value = textOutput("kpi_average_cases", inline = TRUE), showcase = bsicons::bs_icon("bar-chart", size = "1.5em"), theme = "light"),
          value_box(title = "Average temperature", value = textOutput("kpi_temperature", inline = TRUE), showcase = bsicons::bs_icon("thermometer-half", size = "1.5em"), theme = "light"),
          value_box(title = "Average rainfall", value = textOutput("kpi_rainfall", inline = TRUE), showcase = bsicons::bs_icon("cloud-rain", size = "1.5em"), theme = "light"),
          value_box(title = "Average humidity", value = textOutput("kpi_humidity", inline = TRUE), showcase = bsicons::bs_icon("droplet", size = "1.5em"), theme = "light")
        ),
        layout_columns(
          col_widths = c(7, 5),
          card(
            card_header(div(class = "card-title-row", span("County malaria burden"), downloadButton("download_map", "Download map", class = "btn-download"))),
            leafletOutput("malaria_map", height = 510)
          ),
          card(
            card_header(div(class = "card-title-row", span("Selected county"), span(class = "card-meta", "Click any county"))),
            div(class = "county-detail", h3(textOutput("selected_county", inline = TRUE)), p(textOutput("selected_county_stats")), strong("Risk classification"), p(textOutput("selected_county_risk")))
          )
        ),
        layout_columns(
          col_widths = c(7, 5),
          card(card_header("Monthly malaria trend"), plotlyOutput("monthly_plot", height = 420)),
          card(card_header("Top 10 counties"), plotlyOutput("county_plot", height = 420))
        ),
        layout_columns(
          col_widths = c(6, 6),
          card(card_header("Annual trajectory"), plotlyOutput("annual_plot", height = 360)),
          card(card_header("Case distribution"), plotlyOutput("histogram_plot", height = 360))
        ),
        layout_columns(
          col_widths = c(4, 4, 4),
          card(card_header("Rainfall vs cases"), plotlyOutput("rainfall_plot", height = 330)),
          card(card_header("Temperature vs cases"), plotlyOutput("temperature_plot", height = 330)),
          card(card_header("Humidity vs cases"), plotlyOutput("humidity_plot", height = 330))
        ),
        layout_columns(
          col_widths = c(6, 6),
          card(card_header("Correlation heatmap"), plotlyOutput("correlation_plot", height = 390)),
          card(card_header("County statistics"), DTOutput("county_table"))
        ),
        card(
          card_header(div(class = "card-title-row", span("Filtered village records"), downloadButton("download_data", "Download CSV", class = "btn-download"))),
          DTOutput("malaria_table")
        ),
        div(class = "footer-note", "Kenya Malaria Surveillance Dashboard • Supplied synthetic data • For analytical exploration, not clinical decision-making")
      )
    )
  ),
  nav_panel(
    "Method notes",
    div(class = "method-page", h1("How to read this dashboard"), p("The county choropleth aggregates malaria cases from the village observations and joins them to the supplied 47-county GeoJSON. Counties without matching observations remain visible in gray. Click a polygon to update the county detail panel."), h3("Risk classification"), tags$ul(tags$li("Low: fewer than 4 cases per 1,000 observed population"), tags$li("Moderate: 4 to below 8 per 1,000"), tags$li("High: 8 or more per 1,000")), h3("Data quality"), p("Missing numeric values are handled in county summaries with NA-safe means. The map and charts are linked to the active sidebar filters. The supplied CSV does not include ITN coverage, so that measure is not displayed."))
  )
)

server <- function(input, output, session) {
  selected_county <- reactiveVal(sort(unique(malaria_data$County))[1])

  selected_data <- reactive({
    req(input$year, input$county, input$subcounty, input$month)
    filter_malaria_data(malaria_data, input$year, input$county, input$subcounty,
                        input$month, input$incidence_threshold, input$search)
  })

  observeEvent(input$county, {
    available <- malaria_data |> filter(County %in% input$county) |> pull(SubCounty) |> unique() |> sort()
    current <- intersect(input$subcounty, available)
    updateSelectizeInput(session, "subcounty", choices = available, selected = if (length(current)) current else available, server = TRUE)
  }, ignoreInit = TRUE)

  observeEvent(input$reset, {
    updateSelectizeInput(session, "year", selected = sort(unique(malaria_data$Year)))
    updateSelectizeInput(session, "county", selected = sort(unique(malaria_data$County)))
    updateSelectizeInput(session, "subcounty", choices = sort(unique(malaria_data$SubCounty)), selected = sort(unique(malaria_data$SubCounty)), server = TRUE)
    updateSelectizeInput(session, "month", selected = month_levels)
    updateSliderInput(session, "incidence_threshold", value = 0)
    updateTextInput(session, "search", value = "")
  })

  observeEvent(input$malaria_map_shape_click, {
    clicked <- input$malaria_map_shape_click$id
    if (!is.null(clicked) && nzchar(clicked)) selected_county(clicked)
  })

  output$kpi_cases <- renderText(format_number(sum(selected_data()$MalariaCases, na.rm = TRUE)))
  output$kpi_counties <- renderText(dplyr::n_distinct(selected_data()$County))
  output$kpi_highest <- renderText({
    summary <- county_summary(selected_data())
    if (nrow(summary) == 0) "-" else summary$County[which.max(summary$MalariaCases)]
  })
  output$kpi_lowest <- renderText({
    summary <- county_summary(selected_data())
    if (nrow(summary) == 0) "-" else summary$County[which.min(summary$MalariaCases)]
  })
  output$kpi_average_cases <- renderText(format_number(mean(county_summary(selected_data())$MalariaCases, na.rm = TRUE)))
  output$kpi_rainfall <- renderText(paste0(format_number(mean(selected_data()$Rainfall, na.rm = TRUE), 1), " mm"))
  output$kpi_temperature <- renderText(paste0(format_number(mean(selected_data()$Temperature, na.rm = TRUE), 1), " °C"))
  output$kpi_humidity <- renderText(paste0(format_number(mean(selected_data()$Humidity, na.rm = TRUE), 1), " %"))

  output$selected_county <- renderText(selected_county())
  output$selected_county_stats <- renderText({
    summary <- county_summary(selected_data()) |> filter(County == selected_county())
    if (nrow(summary) == 0) return("The selected county is outside the active filters.")
    paste0("Cases: ", format_number(summary$MalariaCases), " | Incidence: ", format_incidence(summary$Incidence),
           " | Temperature: ", format_number(summary$Temperature, 1), " °C | Rainfall: ",
           format_number(summary$Rainfall, 1), " mm | Humidity: ", format_number(summary$Humidity, 1), " %")
  })
  output$selected_county_risk <- renderText({
    summary <- county_summary(selected_data()) |> filter(County == selected_county())
    if (nrow(summary) == 0) "No risk classification available" else summary$Risk
  })

  output$malaria_map <- renderLeaflet({
    data <- selected_data()
    validate(need(nrow(data) > 0, "No observations match the current filters."))
    summary <- county_summary(data)
    if (!is.null(county_boundaries)) {
      map_data <- county_boundaries |> left_join(summary, by = "County")
      palette <- map_palette(map_data$MalariaCases)
      leaflet(map_data) |>
        addProviderTiles(providers$CartoDB.Positron, group = "Light map") |>
        addPolygons(
          layerId = ~County, fillColor = ~palette(MalariaCases), fillOpacity = 0.78,
          color = ~ifelse(County == selected_county(), "#16202A", "white"), weight = ~ifelse(County == selected_county(), 3, 1),
          label = ~paste0(County, " | Cases: ", ifelse(is.na(MalariaCases), "No data", format_number(MalariaCases))),
          popup = ~paste0("<strong>", htmlEscape(County), "</strong><br><b>Cases:</b> ", ifelse(is.na(MalariaCases), "No data", MalariaCases),
                          "<br><b>Average temperature:</b> ", ifelse(is.na(Temperature), "No data", round(Temperature, 1)), " °C",
                          "<br><b>Average rainfall:</b> ", ifelse(is.na(Rainfall), "No data", round(Rainfall, 1)), " mm",
                          "<br><b>Average humidity:</b> ", ifelse(is.na(Humidity), "No data", round(Humidity, 1)), " %",
                          "<br><b>Risk:</b> ", ifelse(is.na(Risk), "No data", Risk))
        ) |>
        addLegend("bottomright", pal = palette, values = ~MalariaCases, title = "County cases", opacity = 0.9) |>
        addLayersControl(baseGroups = c("Light map"), options = layersControlOptions(collapsed = FALSE)) |>
        fitBounds(33.8, -4.8, 41.9, 5.2)
    } else {
      palette <- map_palette(data$MalariaCases)
      leaflet(data) |>
        addProviderTiles(providers$CartoDB.Positron, group = "Light map") |>
        addCircleMarkers(lng = ~Longitude, lat = ~Latitude, radius = ~pmax(5, pmin(16, 4 + sqrt(MalariaCases) * 1.4)),
                         color = ~palette(MalariaCases), fillColor = ~palette(MalariaCases), fillOpacity = 0.78,
                         label = ~paste(County, "·", Village), layerId = ~County) |>
        addLegend("bottomright", pal = palette, values = ~MalariaCases, title = "Cases", opacity = 0.9) |>
        fitBounds(min(data$Longitude), min(data$Latitude), max(data$Longitude), max(data$Latitude))
    }
  })

  to_plotly <- function(plot) {
    ggplotly(plot, tooltip = "text") |> layout(font = list(family = "DM Sans"), margin = list(l = 48, r = 16, b = 42, t = 54))
  }
  output$monthly_plot <- renderPlotly(to_plotly(plot_monthly_trend(selected_data())))
  output$annual_plot <- renderPlotly(to_plotly(plot_annual_trend(selected_data())))
  output$county_plot <- renderPlotly(to_plotly(plot_top_counties(selected_data())))
  output$rainfall_plot <- renderPlotly(to_plotly(plot_environment(selected_data(), "Rainfall", "Rainfall (mm)", "#28666E")))
  output$temperature_plot <- renderPlotly(to_plotly(plot_environment(selected_data(), "Temperature", "Temperature (°C)", "#D96B4C")))
  output$humidity_plot <- renderPlotly(to_plotly(plot_environment(selected_data(), "Humidity", "Humidity (%)", "#8E44AD")))
  output$histogram_plot <- renderPlotly(to_plotly(plot_case_histogram(selected_data())))
  output$correlation_plot <- renderPlotly(to_plotly(plot_correlation(selected_data())))

  output$county_table <- renderDT({
    county_summary(selected_data()) |>
      transmute(County, MalariaCases, Temperature = round(Temperature, 1), Rainfall = round(Rainfall, 1), Humidity = round(Humidity, 1), Risk) |>
      datatable(rownames = FALSE, filter = "top", extensions = "Buttons", options = list(pageLength = 8, dom = "Bfrtip", buttons = c("copy", "csv", "excel")),
                colnames = c("County", "Cases", "Temperature (C)", "Rainfall (mm)", "Humidity (%)", "Risk"))
  })

  output$malaria_table <- renderDT({
    selected_data() |>
      transmute(ID, County, SubCounty, Village, Month, Year, MalariaCases,
                Population, Incidence = round(Incidence, 2), Risk, Rainfall,
                Temperature, Humidity) |>
      datatable(
        rownames = FALSE, filter = "top", extensions = "Buttons",
        options = list(pageLength = 10, scrollX = TRUE, dom = "Bfrtip",
                       buttons = c("copy", "csv", "excel", "print")),
        colnames = c("ID", "County", "Sub-county", "Village", "Month", "Year", "Cases", "Population", "Incidence / 1,000", "Risk", "Rainfall (mm)", "Temperature (C)", "Humidity (%)")
      )
  })

  output$download_data <- downloadHandler(
    filename = function() paste0("kenya-malaria-filtered-", Sys.Date(), ".csv"),
    content = function(file) write_csv(selected_data(), file)
  )

  output$download_map <- downloadHandler(
    filename = function() paste0("kenya-malaria-map-", Sys.Date(), ".html"),
    content = function(file) {
      map_widget <- isolate(output$malaria_map)
      htmlwidgets::saveWidget(map_widget, file, selfcontained = FALSE)
    }
  )
}

shinyApp(ui, server)
