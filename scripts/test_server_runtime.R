#!/usr/bin/env Rscript
# Required Shiny lifecycle gate against the committed validated release corpus.

Sys.setenv(BRD_LIVE = "0")
suppressPackageStartupMessages(library(shiny))
source("global.R")
source("ui.R")
app_server <- source("server.R")$value

stopifnot(is.function(app_server), !is.null(SITE_INDEX), nrow(SITE_INDEX) == 47L,
          identical(sort(as.character(SITE_INDEX$site)), sort(as.character(neon_sites$site))))

# RELEASE-2026 retains every bird site while making the exact realized-month
# temperature boundary machine-testable. BARR and TOOL each have June + July
# counts but only one supported calendar-month climatology; neither partial
# window may be averaged or silently removed from the 47-row export.
partial_temperature <- SITE_CLIMATE[
  SITE_CLIMATE$n_supported_realized_months < SITE_CLIMATE$n_realized_months,
  , drop = FALSE
]
temperature_frame <- GRADIENT[
  is.finite(suppressWarnings(as.numeric(GRADIENT$breeding_temp_c))),
  , drop = FALSE
]
gradient_export <- GRADIENT[, intersect(GRADIENT_KEEP, names(GRADIENT)), drop = FALSE]
stopifnot(!is.null(SITE_CLIMATE), nrow(SITE_CLIMATE) == 47L,
          !is.null(GRADIENT), nrow(GRADIENT) == 47L,
          nrow(gradient_export) == 47L,
          identical(sort(as.character(partial_temperature$site)), c("BARR", "TOOL")),
          all(partial_temperature$n_realized_months == 2L),
          all(partial_temperature$n_supported_realized_months == 1L),
          all(is.na(partial_temperature$breeding_temp_c) &
                !is.nan(partial_temperature$breeding_temp_c)),
          nrow(temperature_frame) == 45L,
          !any(c("BARR", "TOOL") %in% as.character(temperature_frame$site)))

# Audit item 21: the page must carry a real <title> and lang = "en".
# bslib's page functions silently ignore unknown arguments such as
# window_title, so render the document and check the bytes a browser sees.
# Shiny takes <html lang> from the page object's "lang" attribute; save_html()
# always writes lang="en" itself, so the attribute is what is checked.
page_html_path <- tempfile(fileext = ".html")
htmltools::save_html(ui, page_html_path)
page_html <- paste(readLines(page_html_path, warn = FALSE), collapse = "\n")
stopifnot(grepl("<title>NEON Breeding Bird Explorer</title>", page_html, fixed = TRUE),
          identical(attr(ui, "lang"), "en"),
          !grepl("window_title", page_html, fixed = TRUE))

candidate <- NULL
for (site in as.character(SITE_INDEX$site)) {
  bundle <- load_site_bundle(site)
  if (is.null(bundle)) next
  board <- species_board(bundle$obs, bundle$points, bundle$meta$n_visits,
                         bundle$opportunity, bundle$visits,
                         bundle$meta$observer_support)
  if (!is.null(board) && nrow(board)) {
    candidate <- bundle
    break
  }
}
stopifnot(!is.null(candidate))

shiny::testServer(app_server, {
  ok <- ingest(candidate, paste(candidate$meta$site, "runtime fixture"))
  session$flushReact()
  stopifnot(isTRUE(ok), identical(rv$site, candidate$meta$site),
            rv$nvis == sum(candidate$visits$valid_count),
            rv$nopp == sum(candidate$opportunity$supported), nrow(rv$board) > 0L)

  # Force both a plot and its surrounding UI through their real render paths.
  prepared_obs <- bird_prepare_obs(candidate$obs)
  distance_support <- aggregate(
    as.integer(prepared_obs$distance_state == "observed" &
      is.finite(prepared_obs$observerDistance) & prepared_obs$observerDistance >= 0 &
      prepared_obs$observerDistance <= 200 & prepared_obs$enters_incidence),
    list(scientificName = prepared_obs$communityScientificName), sum, na.rm = TRUE)
  names(distance_support)[2] <- "n"
  usable <- distance_support$scientificName[distance_support$n >= 8L]
  if (length(usable)) {
    rv$sp <- usable[[1]]
    session$flushReact()
    stopifnot(!is.null(output$decayPlot), !is.null(output$speciesProfile))
  }
  stopifnot(!is.null(output$topBar), !is.null(output$heroStats))

  # Effort audit (2026-12-04): the hero names the years and valid counts behind
  # the species total, the grid panel names its valid counts, the species table
  # and the map link to the one sampling view, and that view carries the yearly
  # effort table and sourced notes.
  hero_html <- paste(as.character(output$heroStats), collapse = " ")
  counted_years <- range(candidate$visits$year[candidate$visits$valid_count %in% TRUE])
  stopifnot(grepl(sprintf("species detected, %d to %d, %s valid counts", counted_years[1], counted_years[2],
                          fmt_int(rv$nvis)), hero_html, fixed = TRUE),
            grepl("how this site was sampled", hero_html, fixed = TRUE),
            !is.null(rv$grids), nrow(rv$grids) >= 1L, !is.null(output$map))
  rv$grid <- rv$grids$plotID[[1]]
  session$flushReact()
  grid_html <- paste(as.character(output$gridPanel), collapse = " ")
  stopifnot(grepl(sprintf("%s valid counts", fmt_int(rv$grids$valid_counts[[1]])), grid_html, fixed = TRUE))
  if (length(usable))
    stopifnot(grepl("How this site was sampled", paste(as.character(output$speciesProfile), collapse = " "), fixed = TRUE))
  sampled_html <- paste(as.character(site_info_modal(rv$site, sampling_first = TRUE)), collapse = " ")
  stopifnot(grepl("How this site was sampled", sampled_html, fixed = TRUE),
            grepl("Marked impractical", sampled_html, fixed = TRUE),
            grepl("Valid counts per year here ranged from", sampled_html, fixed = TRUE),
            grepl("https://data.neonscience.org/data-products/DP1.10003.001", sampled_html, fixed = TRUE),
            !grepl("Explore this site", sampled_html, fixed = TRUE))
  other <- setdiff(c("TOOL", "SRER"), rv$site)[[1]]
  other_html <- paste(as.character(site_info_modal(other)), collapse = " ")
  stopifnot(grepl("Valid counts per year here ranged from", other_html, fixed = TRUE),
            grepl("Explore this site", other_html, fixed = TRUE))

  # A fully sampled all-zero record is valid evidence. It must replace the prior
  # site's state atomically, stay navigable, and never print an NA Chao2 estimate.
  zero <- candidate
  zero$obs <- candidate$obs[0, , drop = FALSE]
  zero$opportunity$eligible_detection_rows <- 0L
  zero$opportunity$eligible_birds <- 0
  zero$opportunity$eligible_species <- 0L
  zero$opportunity$flyover_rows <- 0L
  zero$opportunity$flyover_birds <- 0
  zero$opportunity$outcome <- ifelse(zero$opportunity$supported,
                                     "supported_zero", "unavailable")
  zero$visits$eligible_detection_rows <- 0L
  zero$visits$eligible_birds <- 0
  zero$visits$eligible_species <- 0L
  zero$visits$flyover_rows <- 0L
  zero$visits$flyover_birds <- 0
  zero$visits$support_state <- ifelse(zero$visits$valid_count, "supported", "held")
  zero$visits$outcome <- ifelse(zero$visits$valid_count, "supported_zero", "unavailable")
  zero$meta$n_supported_zero_counts <- sum(zero$visits$valid_count)
  zero$meta$n_supported_zero <- sum(zero$opportunity$supported)
  zero$meta$observer_support$by_species <- data.frame(
    scientificName = character(), n_observers = integer(),
    stringsAsFactors = FALSE
  )
  ok_zero <- ingest(zero, paste(zero$meta$site, "all-zero runtime fixture"))
  session$flushReact()
  stopifnot(isTRUE(ok_zero), identical(rv$site, zero$meta$site), nrow(rv$board) == 0L,
            rv$nvis == sum(zero$visits$valid_count), rv$nopp == sum(zero$opportunity$supported))
  overview <- paste(as.character(output$overviewInsight), collapse = " ")
  chao <- paste(as.character(output$chaoBanner), collapse = " ")
  species_empty <- paste(as.character(output$speciesProfile), collapse = " ")
  zero_report <- bird_report_export(
    rv$board, rv$site, NEON_RELEASE,
    site_birds(rv$obs, rv$points, rv$nvis, rv$opportunity,
               rv$visits, rv$observer_support),
    rv$visits, rv$opportunity)
  stopifnot(grepl("zero eligible", overview, ignore.case = TRUE),
            grepl("not estimable", chao, ignore.case = TRUE),
            !grepl("estimates NA|NA species", chao, ignore.case = TRUE),
            grepl("no eligible species profile", species_empty, ignore.case = TRUE),
            !is.null(output$topBar), !is.null(output$heroStats),
            !is.null(output$siteInsights), !is.null(output$accumPlot),
            !is.null(output$birdBoard), !is.null(output$map), !is.null(output$gridPanel))
  stopifnot(nrow(zero_report) == 1L,
            identical(zero_report$row_type, "site_summary"),
            is.na(zero_report$scientificName[[1]]),
            zero_report$site_n_species[[1]] == 0L,
            zero_report$site_n_valid_counts[[1]] == sum(zero$visits$valid_count),
            zero_report$site_n_supported_zero_counts[[1]] == sum(zero$visits$valid_count),
            zero_report$site_n_supported_point_years[[1]] == sum(zero$opportunity$supported),
            zero_report$site_n_supported_zero_point_years[[1]] == sum(zero$opportunity$supported))
})

server_source <- paste(readLines("server.R", warn = FALSE), collapse = "\n")
stopifnot(grepl("y=~relative_rate", server_source, fixed = TRUE),
          !grepl("y=~density", server_source, fixed = TRUE),
          grepl("Observer-estimated distance band (0–200 m)", server_source, fixed = TRUE),
          grepl("size = sub$n_points_window", server_source, fixed = TRUE),
          grepl("col = \"S_obs\"", server_source, fixed = TRUE),
          grepl("col = \"birds_per_count_window\"", server_source, fixed = TRUE),
          grepl("Unstandardized sample-incidence Hill q1", server_source, fixed = TRUE),
          grepl("Descriptive Spearman", server_source, fixed = TRUE),
          grepl("omitted only from the temperature gradient; no value is imputed",
                server_source, fixed = TRUE),
          !grepl("Fisher-z", server_source, fixed = TRUE),
          grepl("count_months", server_source, fixed = TRUE),
          grepl("d <- SEARCH_SITES", server_source, fixed = TRUE),
          !grepl("d <- site_table;", server_source, fixed = TRUE),
          grepl("SEARCH_SITES$S_rare", server_source, fixed = TRUE),
          !grepl("SEARCH_SITES$n_species", server_source, fixed = TRUE),
          !grepl("scientificName = c(\"# SITE\"", server_source, fixed = TRUE),
          grepl("row_type = \"site_summary\"", server_source, fixed = TRUE),
          grepl("body[, REPORT_KEEP", server_source, fixed = TRUE),
          grepl("names(out) <- GRIDCSV_KEEP", server_source, fixed = TRUE),
          all(c("eligible_birds", "detections", "grid_valid_counts", "grid_birds_per_count") %in% GRIDCSV_KEEP),
          grepl("distance_decay(rv$obs, sci, rv$opportunity, rv$visits, rv$nvis)",
                server_source, fixed = TRUE))
search_source <- paste(readLines("scripts/build_search_index.R", warn = FALSE), collapse = "\n")
stopifnot(grepl("visits$year >= BIRD_CROSS_SITE_YEAR_MIN", search_source, fixed = TRUE),
          grepl("visits$year <= BIRD_CROSS_SITE_YEAR_MAX", search_source, fixed = TRUE),
          grepl("CROSS_PATH", search_source, fixed = TRUE),
          !grepl("INDEX_PATH", search_source, fixed = TRUE),
          !grepl("site_index$n_species", search_source, fixed = TRUE))
ui_source <- paste(readLines("ui.R", warn = FALSE), collapse = "\n")
stopifnot(grepl("Temperature · complete realized months", ui_source, fixed = TRUE),
          grepl("47-site release roster; climate support is reported explicitly",
                ui_source, fixed = TRUE),
          grepl("Missing climate values are reported as unavailable and never imputed",
                ui_source, fixed = TRUE),
          !grepl("Temperature · 47 sites", ui_source, fixed = TRUE),
          !grepl("All 47 NEON sites, not just this one", ui_source, fixed = TRUE))
cat("OK: real positive-site, distance-profile, and opportunity-complete all-zero Shiny lifecycles passed.\n")
