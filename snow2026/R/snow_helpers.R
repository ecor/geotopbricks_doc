## snow_helpers.R
## Helper functions shared by the snow2026 presentation and the teaching Shiny app.
## Each function is a thin wrapper around geotopbricks: the GEOtop keyword
## (as written in geotop.inpts) is the only thing the user needs to know.
##
## Author: Emanuele Cordano (Rendena100)

library(geotopbricks)

## Default simulation: GEOtop 3D run on Val Venosta/Vinschgau (Oct 2010 - Oct 2012),
## the same used in erum2020 (no data duplication).
default_wpath <- function() {
  candidates <- c("../erum2020/resources/simulation/Vinschgau",
                  "../../erum2020/resources/simulation/Vinschgau")
  wp <- candidates[dir.exists(candidates)][1]
  if (is.na(wp)) stop("Vinschgau simulation not found: set wpath manually")
  normalizePath(wp)
}

geotop_tz <- "Etc/GMT-1"

## Simulation period from geotop.inpts
snow_period <- function(wpath, tz = geotop_tz) {
  c(start = get.geotop.inpts.keyword.value("InitDateDDMMYYYYhhmm", date = TRUE, wpath = wpath, tz = tz),
    end   = get.geotop.inpts.keyword.value("EndDateDDMMYYYYhhmm",  date = TRUE, wpath = wpath, tz = tz))
}

## Control points (CoordinatePointX/Y) as a data.frame, in the simulation CRS
snow_points <- function(wpath) {
  data.frame(
    id = get.geotop.inpts.keyword.value("PointID", wpath = wpath, numeric = TRUE),
    x  = get.geotop.inpts.keyword.value("CoordinatePointX", wpath = wpath, numeric = TRUE),
    y  = get.geotop.inpts.keyword.value("CoordinatePointY", wpath = wpath, numeric = TRUE)
  )
}

## Point output (PointOutputFile) for one control point: returns a zoo object
## with snow_depth.mm., snow_water_equivalent.mm., snow_melted.mm., ...
snow_point_series <- function(wpath, point = 1, tz = geotop_tz,
                              vars = c("snow_depth.mm.", "snow_water_equivalent.mm.",
                                       "snow_density.kg.m3.", "snow_melted.mm.",
                                       "Psnow_over_canopy.mm.", "Tair.C.")) {
  out <- get.geotop.inpts.keyword.value("PointOutputFile", wpath = wpath,
                                        data.frame = TRUE, level = point,
                                        date_field = "Date12.DDMMYYYYhhmm.", tz = tz)
  out[, intersect(vars, names(out))]
}

## Basin-averaged snow cover (SnowCoveredAreaFile): SWEav, snowDav, perc.SCA
snow_basin_series <- function(wpath, tz = geotop_tz) {
  suppressWarnings(
    get.geotop.inpts.keyword.value("SnowCoveredAreaFile", wpath = wpath,
                                   data.frame = TRUE, formatter = "",
                                   date_field = "DATE.day.month.year.hour.min.", tz = tz)
  )
}

## Spatial map(s) of a snow variable at given time(s):
## keyword is "SWEMapFile" or "SnowDepthMapFile"; returns a Raster* object
snow_map <- function(wpath, when, keyword = "SWEMapFile", tz = geotop_tz) {
  when <- as.POSIXct(when, tz = tz)
  out <- suppressMessages(
    rasterFromOutput2DMap(keyword, when = when, wpath = wpath, tz = tz,
                          use.read.raster.from.url = FALSE)
  )
  if (is.list(out)) {          ## several dates -> one RasterStack, one layer per date
    out <- raster::stack(out)
    names(out) <- format(when, "%Y-%m-%d")
  }
  out
}

## Daily aggregation of a zoo series (mean), handy for plotting
daily_mean <- function(x) {
  aggregate(x, as.Date(zoo::index(x)), mean, na.rm = TRUE)
}
