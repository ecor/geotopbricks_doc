# snow2026: geotopbricks and R/Shiny for snow modelling

Material for the seminar at the snow modelling course, University of Trento (February 2027).

- `presentation.qmd`: slides (Quarto, revealjs), rendered as a self-contained `presentation.html`
- `R/snow_helpers.R`: small wrappers around **geotopbricks** used by slides and app
- `app/app.R`: teaching Shiny app (SWE / snow depth maps, control-point series, basin snow cover)

The data come from the GEOtop 3D simulation of Val Venosta/Vinschgau already in this
repository (`../erum2020/resources/simulation/Vinschgau`, Oct 2010 - Oct 2012, 1 km grid,
12 control points): nothing is duplicated.

## Outline (30 min)

| Part | Time | Content |
|---|---|---|
| Context | 3 min | GEOtop and its snow output |
| geotopbricks | 8-10 min | keywords in `geotop.inpts` → R objects (maps, point and basin series) |
| Case study | 5 min | SWE along an elevation gradient, snow maps, basin snow cover, peak SWE vs elevation |
| Shiny | 10 min | why apps, anatomy of the teaching app, live demo |
| Way forward | 2 min | observations, terra, generic app, ensembles |

## Build

Requires the [Quarto CLI](https://quarto.org/docs/get-started/). In the slides: `S` opens speaker notes, `F` full screen, `E` PDF export mode.


```r
install.packages(c("geotopbricks", "ggplot2", "rmarkdown", "quarto", "shiny", "leaflet", "sf"))
setwd("snow2026")
quarto::quarto_render("presentation.qmd")   ## or, from a shell: quarto render presentation.qmd
shiny::runApp("app")
## another GEOtop simulation:
Sys.setenv(GEOTOP_WPATH = "/path/to/simulation"); shiny::runApp("app")
```

Full multi-simulation app (live): http://rendena101.cloud:3838/public/geotopshiny_dev/geotopshiny01point_multiwpath/
