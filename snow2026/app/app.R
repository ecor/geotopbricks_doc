## Teaching app: exploring GEOtop snow output with geotopbricks + Shiny
## Snow modelling course, University of Trento, February 2027
## Author: Emanuele Cordano (Rendena100)
##
## Run from the snow2026 folder:   shiny::runApp("app")
## or set the GEOTOP_WPATH environment variable to use another GEOtop simulation.

library(shiny)
library(leaflet)
library(ggplot2)
library(sf)

## helpers live in ../R (when run from snow2026/) or R/ (when app/ is the working dir)
helpers <- c("../R/snow_helpers.R", "R/snow_helpers.R")
source(helpers[file.exists(helpers)][1])

wpath  <- Sys.getenv("GEOTOP_WPATH", unset = default_wpath())
tz     <- geotop_tz
period <- snow_period(wpath, tz)
crs_sim <- raster::crs(get.geotop.inpts.keyword.value("DemFile", wpath = wpath, raster = TRUE))

## control points, also in lon/lat for leaflet
pts <- snow_points(wpath)
pts_ll <- st_coordinates(st_transform(st_as_sf(pts, coords = c("x", "y"), crs = st_crs(crs_sim)), 4326))
pts$lon <- pts_ll[, 1]
pts$lat <- pts_ll[, 2]

map_vars <- c("Snow water equivalent [mm]" = "SWEMapFile",
              "Snow depth [mm]"            = "SnowDepthMapFile")
pnt_vars <- c("Snow water equivalent [mm]" = "snow_water_equivalent.mm.",
              "Snow depth [mm]"            = "snow_depth.mm.",
              "Snow density [kg/m3]"       = "snow_density.kg.m3.",
              "Snow melt [mm]"             = "snow_melted.mm.",
              "Air temperature [C]"        = "Tair.C.")

## ---------------------------------------------------------------- UI
ui <- fluidPage(
  titlePanel("GEOtop snow explorer (geotopbricks + Shiny)"),
  sidebarLayout(
    sidebarPanel(width = 3,
      selectInput("keyword", "Map variable", map_vars),
      sliderInput("when", "Date", min = as.Date(period["start"]), max = as.Date(period["end"]) - 1,
                  value = as.Date("2011-02-15"), step = 1, timeFormat = "%Y-%m-%d",
                  animate = animationOptions(interval = 1500)),
      selectInput("point", "Control point (or click on the map)", choices = pts$id, selected = 6),
      selectInput("pvar", "Point variable", pnt_vars),
      helpText("Simulation: ", basename(wpath))
    ),
    mainPanel(width = 9,
      tabsetPanel(
        tabPanel("Map and point", leafletOutput("map", height = 450), plotOutput("series", height = 250)),
        tabPanel("Basin snow cover", plotOutput("basin", height = 450))
      )
    )
  )
)

## ---------------------------------------------------------------- SERVER
server <- function(input, output, session) {

  ## one geotopbricks call: the map at the selected date (read only when inputs change)
  snow <- reactive({
    r <- snow_map(wpath, paste(input$when, "12:00"), keyword = input$keyword, tz = tz)
    raster::crs(r) <- crs_sim
    r
  })

  output$map <- renderLeaflet({
    leaflet(pts) |>
      addProviderTiles(providers$OpenTopoMap) |>
      addCircleMarkers(~lon, ~lat, layerId = ~id, label = ~paste0("P", id),
                       radius = 5, color = "red", fillOpacity = 0.9)
  })

  ## redraw only the raster layer when date or variable change
  observe({
    r <- snow()
    vals <- raster::values(r)
    pal <- colorNumeric(c("#f0f0f0", "lightblue", "blue", "navy"),
                        domain = c(0, max(500, max(vals, na.rm = TRUE))), na.color = "transparent")
    leafletProxy("map") |>
      clearImages() |> clearControls() |>
      addRasterImage(r, colors = pal, opacity = 0.75) |>
      addLegend("bottomright", pal = pal, values = c(0, max(vals, na.rm = TRUE)),
                title = names(map_vars)[map_vars == input$keyword])
  })

  ## clicking a control point selects it
  observeEvent(input$map_marker_click, {
    updateSelectInput(session, "point", selected = input$map_marker_click$id)
  })

  ## second geotopbricks call: the point time series (cached per point)
  point_data <- reactive(snow_point_series(wpath, as.integer(input$point), tz = tz))

  output$series <- renderPlot({
    s <- daily_mean(point_data()[, input$pvar])
    df <- data.frame(time = zoo::index(s), value = as.numeric(s))
    ggplot(df, aes(time, value)) + geom_line(colour = "navy") +
      geom_vline(xintercept = input$when, colour = "red", linetype = 2) +
      labs(x = NULL, y = names(pnt_vars)[pnt_vars == input$pvar],
           title = sprintf("Control point P%s", input$point)) +
      theme_bw(base_size = 14)
  })

  ## third geotopbricks call: basin averages
  output$basin <- renderPlot({
    b <- daily_mean(snow_basin_series(wpath, tz = tz)[, c("perc.SCA", "SWEav")])
    df <- data.frame(time = zoo::index(b), zoo::coredata(b))
    ggplot(df, aes(time)) +
      geom_area(aes(y = perc.SCA), fill = "lightblue", alpha = 0.6) +
      geom_vline(xintercept = input$when, colour = "red", linetype = 2) +
      labs(x = NULL, y = "Snow covered area [%]") + theme_bw(base_size = 14)
  })
}

shinyApp(ui, server)
