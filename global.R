# ===========================================================================
# NEON Breeding Bird Explorer — global.R
# A NEONize sibling (Desert Data Labs) for Breeding landbird point counts
# (DP1.10003.001). Chrome + bundling spine + pin-card interaction ported from
# the prior siblings; the analysis layer is point-count / avian-survey native.
# ===========================================================================
suppressPackageStartupMessages({
  library(shiny); library(bslib); library(bsicons)
  library(dplyr); library(tidyr); library(stringr); library(tibble)
  library(plotly); library(leaflet); library(DT)
  library(shinyjs); library(shinycssloaders); library(RColorBrewer); library(htmltools)
  library(jsonlite); library(digest)
})
# ---- basemap --------------------------------------------------------------
# CARTO watermarks unauthenticated basemaps.cartocdn.com raster tiles ("API KEY
# REQUIRED", since 2026-08-26; suite record: NEON-Driver-Cascade
# docs/SUITE-BASEMAP-INCIDENT-2026-08.md). The key rides in the tile URL, so it
# is a public rate-limited identifier, not a credential; Sys.getenv keeps it out
# of git and makes rotation a Connect Cloud setting. addProviderTiles() cannot
# carry it (the bundled CartoDB template has no {apikey} slot), hence addTiles().
# Accepts either a leaflet provider name or a CARTO variant, so ui.R basemap
# choices stay exactly as they are and any non-CARTO provider passes straight
# through. Without the key it falls back to Esri's keyless grey canvas — clean,
# but content-free past z16 at rural sites, so the cap keeps the zoom honest.
add_suite_basemap <- function(map, basemap = "light_all", noWrap = FALSE) {
  variant <- switch(basemap,
    "light_all" = ,
    "CartoDB.Positron" = "light_all",
    "dark_all" = ,
    "CartoDB.DarkMatter" = "dark_all",
    NULL)
  if (is.null(variant))
    return(leaflet::addProviderTiles(map, basemap,
      options = leaflet::providerTileOptions(noWrap = noWrap)))
  key <- Sys.getenv("CARTO_BASEMAP_KEY", "")
  if (nzchar(key)) {
    leaflet::addTiles(map,
      urlTemplate = sprintf(
        "https://{s}.basemaps.cartocdn.com/%s/{z}/{x}/{y}{r}.png?key=%s", variant, key),
      attribution = paste(
        '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a> contributors',
        '&copy; <a href="https://carto.com/attributions">CARTO</a>'),
      options = leaflet::tileOptions(subdomains = "abcd", maxZoom = 20, noWrap = noWrap))
  } else {
    leaflet::addTiles(map,
      urlTemplate = sprintf(
        "https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_%s_Gray_Base/MapServer/tile/{z}/{y}/{x}",
        if (identical(variant, "dark_all")) "Dark" else "Light"),
      attribution = 'Tiles &copy; Esri &mdash; Esri, HERE, Garmin, &copy; OpenStreetMap contributors',
      options = leaflet::tileOptions(maxNativeZoom = 16, maxZoom = 19, noWrap = noWrap))
  }
}

source("R/site_metadata.R", local = FALSE)
source("R/bird_helpers.R", local = FALSE)
source("R/sampling_notes.R", local = FALSE)
# Each site's stated climate driver (R/climate.R, the same file in every app of
# the suite): Daymet seasons, the site's climate setting, and the driver stated
# for that setting before any test. CLIM_FEED is this app's yearly birds per
# valid count per site with its thin years marked (scripts/build_annual_signals.R).
source("R/climate.R", local = FALSE)
CLIM <- tryCatch(climate_load("data/climate.rds"), error = function(e) NULL)
CLIM_FEED <- tryCatch({
  f <- readRDS("data/annual_signals.rds")
  f[f$signal == "bird_index", c("site", "year", "value", "effort", "thin", "note"), drop = FALSE]
}, error = function(e) NULL)
# The other seasons shown one click away, never on the main card.
CLIM_EXPLORE <- c(precip_gs = 0L, temp_spring = 0L)
source("R/report_pdf.R", local = FALSE)

NEON_DPID <- "DP1.10003.001"   # Breeding landbird point counts
NEON_RELEASE <- "RELEASE-2026"
NEON_DOI <- "10.48443/v6hs-mx57"
# Bird record covered by the pinned release (moves with a release rollover).
NEON_DATA_SPAN <- "June 2013 to July 2024"
APP_RELEASE_MARKER <- "breeding-birds-release-2026-v1"
LIVE_FETCH <- FALSE              # production and local runtime are bundle-only

# ---- NEON explorer suite registry --------------------------------------------
# from tgilbert14/NEON-Small-Mammal-Tracker-App@1dea916 global.R (SUITE_APPS).
# The ten Shiny explorers in suite order; names and URLs match the suite roster
# (TG-Data-Apps .claude/neon/suite.json). One frame feeds the footer directory
# and the About grid. is_self marks this app.
SUITE_APPS <- data.frame(
  key = c("small-mammal", "plant-diversity", "breeding-birds", "phenology",
          "veg-structure", "ground-beetle", "water-chem", "mosquito", "inverts", "atlas"),
  name = c("Small Mammal Tracker", "Plant Diversity Explorer", "Breeding Bird Explorer",
           "Plant Phenology Explorer", "Vegetation Structure Explorer",
           "Ground Beetle Tracker", "Water Chemistry Analyte Viewer", "Mosquito Pulse",
           "My Little Inverts", "NEON Cross-Product Response Atlas"),
  app_url = c(
    "https://019ec337-7100-317e-5052-c3bf32ffcb79.share.connect.posit.cloud/",
    "https://019ee109-30ae-006e-cb3b-143afeac57e3.share.connect.posit.cloud/",
    "https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/",
    "https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/",
    "https://019ee110-8fd3-abae-aee3-02ea8e4274c8.share.connect.posit.cloud/",
    "https://019ec8ff-2a4b-e0e9-871d-07a047a571d3.share.connect.posit.cloud/",
    "https://019ebf59-b2ff-a20a-cb35-6d227ca6261a.share.connect.posit.cloud/",
    "https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/",
    "https://019ef4fb-c6c4-7ddf-2667-7e1021b2ef10.share.connect.posit.cloud/",
    "https://019ee1cf-a484-44eb-a181-cd495df24b3b.share.connect.posit.cloud/"),
  cover_url = c(
    "https://tgilbert14.github.io/NEON-Small-Mammal-Tracker-App/",
    "https://tgilbert14.github.io/NEON-Plant-Diversity/",
    "https://tgilbert14.github.io/NEON-Breeding-Birds/",
    "https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/",
    "https://tgilbert14.github.io/NEON-Vegetation-Structure-Explorer/",
    "https://tgilbert14.github.io/NEON-Ground-Beetle-Tracker/",
    "https://tgilbert14.github.io/NEON-WaterChemistry-Analyte-Viewer-App/",
    "https://tgilbert14.github.io/NEON-Mosquito-Pulse/",
    "https://tgilbert14.github.io/NEON-My-Little-Inverts/",
    "https://tgilbert14.github.io/NEON-Driver-Cascade/"),
  stringsAsFactors = FALSE)
SUITE_APPS$is_self <- SUITE_APPS$key == "breeding-birds"

# Footer suite directory, built from SUITE_APPS (from the same Small Mammal
# commit, ui.R). This app is marked and not linked; the others open their covers.
suite_directory_nav <- function(apps = SUITE_APPS) {
  if (is.null(apps) || !nrow(apps)) return(NULL)
  tags$nav(class = "suite-dir", `aria-label` = "NEON Explorer Suite directory",
    tags$ul(class = "suite-dir-list",
      lapply(seq_len(nrow(apps)), function(i) {
        tags$li(if (isTRUE(apps$is_self[i]))
          tags$span(class = "suite-dir-self", `aria-current` = "page", apps$name[i])
        else
          tags$a(href = apps$cover_url[i], target = "_blank", rel = "noopener", apps$name[i]))
      })))
}

# A deterministic exact-payload identity is written only after the clean
# validator rebuilds every derived artifact. It binds the acquisition receipts,
# Shiny runtime bytes, Pages poster bytes, and canonical Connect dependency
# contract to one public ID. Keep it in the initial HTML so a production probe
# can prove that Pages and Shiny expose the same candidate—not merely two generic
# RELEASE-2026 shells.
RELEASE_STAMP_PATH <- "data/release_stamp.json"
RELEASE_STAMP <- tryCatch(
  jsonlite::fromJSON(RELEASE_STAMP_PATH, simplifyVector = FALSE),
  error = function(error) {
    stop("Cannot read deterministic release stamp: ", conditionMessage(error), call. = FALSE)
  }
)
stamp_chr <- function(field) {
  value <- RELEASE_STAMP[[field]]
  if (is.null(value) || length(value) != 1L || is.na(value)) "" else as.character(value)
}
stamp_hash <- function(field) stamp_chr(field)
required_stamp_fields <- c(
  "schema_version", "app_id", "product", "release", "doi",
  "source_receipt_sha256", "environment_receipt_sha256", "payload_sha256",
  "manifest_contract_sha256", "release_id"
)
if (!identical(names(RELEASE_STAMP), required_stamp_fields) ||
    !identical(as.integer(RELEASE_STAMP$schema_version), 3L) ||
    !identical(stamp_chr("app_id"), "NEON-Breeding-Birds") ||
    !identical(stamp_chr("product"), NEON_DPID) ||
    !identical(stamp_chr("release"), NEON_RELEASE) ||
    !identical(stamp_chr("doi"), NEON_DOI) ||
    !grepl("^[0-9a-f]{64}$", stamp_hash("source_receipt_sha256")) ||
    !grepl("^[0-9a-f]{64}$", stamp_hash("environment_receipt_sha256")) ||
    !grepl("^[0-9a-f]{64}$", stamp_hash("payload_sha256")) ||
    !grepl("^[0-9a-f]{64}$", stamp_hash("manifest_contract_sha256"))) {
  stop("Deterministic release stamp does not match the app release contract.", call. = FALSE)
}
release_identity_material <- paste(
  "neon-breeding-birds-release-instance-v3", "NEON-Breeding-Birds",
  NEON_DPID, NEON_RELEASE, NEON_DOI,
  stamp_hash("source_receipt_sha256"), stamp_hash("environment_receipt_sha256"),
  stamp_hash("payload_sha256"), stamp_hash("manifest_contract_sha256"),
  sep = "\n"
)
RELEASE_STAMP_ID <- paste0(
  "sha256:",
  digest::digest(release_identity_material, algo = "sha256", serialize = FALSE)
)
if (!identical(stamp_chr("release_id"), RELEASE_STAMP_ID)) {
  stop("Deterministic release ID does not re-derive from its exact payload stamp.", call. = FALSE)
}

SITE_DIR  <- "data/sites"
DEMO_PATH <- "data-sample/demo.rds"
# Demo fallback is the SRER bundle (the suite's default site); ordinary entry asks the visitor to
# choose any of the 47 release sites, so the demo is only a local resilience path.
DEMO_META <- list(site = "SRER", label = "SRER · Santa Rita Experimental Range · demo")

read_bundle <- function(f) {
  if (!file.exists(f)) return(NULL)
  out <- tryCatch(readRDS(f), error = function(e) { warning(sprintf("read_bundle('%s'): %s", f, conditionMessage(e))); NULL })
  if (is.null(out)) return(NULL)
  if (!is.list(out) || !all(c("obs", "visits", "opportunity", "points", "held", "meta") %in% names(out))) return(NULL)
  if (!identical(out$meta$release, NEON_RELEASE) || !identical(as.integer(out$meta$schema_version), 4L)) return(NULL)
  if (!nrow(out$opportunity)) NULL else out
}
# A site code is accepted only when it is a single four-letter code in the
# release roster. Every path that reaches the file system goes through this
# check first, so a forged pickSite / site value can never build another path.
is_release_site_code <- function(site) {
  is.character(site) && length(site) == 1L && !is.na(site) &&
    grepl("^[A-Z]{4}$", site) && site %in% neon_sites$site
}
load_site_bundle <- function(site) {
  if (!is_release_site_code(site)) return(NULL)
  read_bundle(file.path(SITE_DIR, paste0(site, ".rds")))
}
load_demo <- function() { b <- load_site_bundle(DEMO_META$site); if (!is.null(b)) b else read_bundle(DEMO_PATH) }

# ---- prepared-site cache (app scope) ---------------------------------------
# Site bundles are immutable within a release, so the validated preparation of a
# site (effort checks, held ledger, species board, hero summary) is identical
# for every visitor. Each successful preparation is kept for the life of the R
# process, keyed by site code; a failed preparation is never stored.
bird_empty_board <- function() data.frame(
  scientificName=character(), vernacular=character(), detections=integer(),
  detections_without_count=integer(), index_birds=numeric(),
  n_points=integer(), n_detected_counts=integer(), n_point_years=integer(),
  n_grids=integer(), mean_cluster=numeric(),
  method=character(), n_observers=integer(), distance_n_observed=integer(),
  distance_n_used=integer(), distance_n_outside_truncation=integer(),
  distance_n_unavailable=integer(), ubiquity=numeric(), n_visits=numeric(), index=numeric(),
  detection_frequency=numeric(), distance_usable_pct=numeric(), observer_support_complete=logical(),
  opportunity_complete=logical(), flyover_detections=integer(), flyover_birds=numeric(),
  total_birds=numeric(), stringsAsFactors=FALSE)
prepare_site_bundle <- function(b) {
  nvis <- sum(b$visits$valid_count %in% TRUE)
  nopp <- sum(b$opportunity$supported %in% TRUE)
  if (nvis <= 0L || nopp <= 0L) stop("site has no supported survey effort")
  bird_validate_effort(b$opportunity, b$visits, b$obs)
  held <- bird_prepare_held(b$held)
  board <- species_board(b$obs, b$points, nvis, b$opportunity, b$visits,
                         b$meta$observer_support)
  if (is.null(board)) board <- bird_empty_board()
  if (nrow(board)) {
    missing_name <- is.na(board$vernacular) | !nzchar(trimws(board$vernacular))
    board$vernacular[missing_name] <- board$scientificName[missing_name]
    missing_method <- is.na(board$method) | !nzchar(trimws(board$method))
    board$method[missing_method] <- "unknown"
  }
  sb <- site_birds(b$obs, b$points, nvis, b$opportunity, b$visits,
                   b$meta$observer_support, board = board)
  # Effort tables for the map, the QC flags and the sampling view, prepared
  # once per site with the rest of the bundle.
  list(nvis=nvis, nopp=nopp, board=board, held=held, sb=sb,
       point_effort = bird_point_effort(b$visits, b$meta$site),
       grids = bird_grid_summary(b$obs, b$visits),
       effort_years = bird_effort_by_year(b$visits))
}
SITE_PREP_CACHE <- new.env(parent = emptyenv())
site_prep_get <- function(site) {
  if (!is_release_site_code(site)) return(NULL)
  SITE_PREP_CACHE[[site]]
}
site_prep_put <- function(site, bundle, prepared) {
  if (is_release_site_code(site))
    assign(site, list(bundle = bundle, prepared = prepared), envir = SITE_PREP_CACHE)
  invisible(NULL)
}

SITE_INDEX <- tryCatch(readRDS("data/site_index.rds"), error = function(e) NULL)
BUNDLED <- if (!is.null(SITE_INDEX)) SITE_INDEX$site else character(0)

# ---- network search index (built by scripts/build_search_index.R) -----------
# One small .rds loaded ONCE at boot. Both $taxa and $sites are derived only from
# valid physical counts in the fixed 2017-2024 window; lifetime SITE_INDEX values
# are not permitted in this multi-site comparison artifact.
SEARCH_INDEX <- tryCatch(readRDS("data/search_index.rds"), error = function(e) NULL)
search_taxa_fields <- c(
  "scientificName", "vernacular", "site", "name", "state",
  "analysis_year_min", "analysis_year_max", "detection_index_window",
  "detection_frequency_window", "detection_rows_window",
  "n_detected_counts_window", "n_points_detected_window",
  "distance_usable_pct_window", "distance_n_used_window",
  "distance_n_outside_truncation_window", "method", "year_min", "year_max",
  "n_sites_window")
search_site_fields <- c(
  "site", "name", "state", "analysis_year_min", "analysis_year_max",
  "bird_year_min", "bird_year_max", "S_obs", "S_rare", "t_used", "T_counts",
  "n_points_window", "n_birds_window", "n_positive_counts_window",
  "n_supported_zero_counts_window", "birds_per_count_window",
  "top_species_window", "coverage")
if (is.null(SEARCH_INDEX) || !is.list(SEARCH_INDEX) ||
    !identical(names(SEARCH_INDEX), c("schema_version", "analysis_year_min",
      "analysis_year_max", "incidence_unit", "taxa", "sites")) ||
    !identical(as.integer(SEARCH_INDEX$schema_version), 4L) ||
    !identical(as.integer(SEARCH_INDEX$analysis_year_min), BIRD_CROSS_SITE_YEAR_MIN) ||
    !identical(as.integer(SEARCH_INDEX$analysis_year_max), BIRD_CROSS_SITE_YEAR_MAX) ||
    !is.data.frame(SEARCH_INDEX$taxa) || !is.data.frame(SEARCH_INDEX$sites) ||
    !identical(names(SEARCH_INDEX$taxa), search_taxa_fields) ||
    !identical(names(SEARCH_INDEX$sites), search_site_fields) ||
    nrow(SEARCH_INDEX$sites) != 47L ||
    any(SEARCH_INDEX$taxa$analysis_year_min != BIRD_CROSS_SITE_YEAR_MIN) ||
    any(SEARCH_INDEX$taxa$analysis_year_max != BIRD_CROSS_SITE_YEAR_MAX) ||
    any(SEARCH_INDEX$sites$analysis_year_min != BIRD_CROSS_SITE_YEAR_MIN) ||
    any(SEARCH_INDEX$sites$analysis_year_max != BIRD_CROSS_SITE_YEAR_MAX))
  SEARCH_INDEX <- NULL
SEARCH_TAXA  <- if (!is.null(SEARCH_INDEX)) SEARCH_INDEX$taxa  else NULL
SEARCH_SITES <- if (!is.null(SEARCH_INDEX)) SEARCH_INDEX$sites else NULL
# autocomplete choices: "Common Name · Scientific name" -> scientificName
SEARCH_SPECIES_CHOICES <- if (!is.null(SEARCH_TAXA)) {
  u <- SEARCH_TAXA[!duplicated(SEARCH_TAXA$scientificName), c("scientificName", "vernacular")]
  u <- u[order(u$vernacular), ]
  setNames(u$scientificName, sprintf("%s · %s", u$vernacular, u$scientificName))
} else character(0)
site_table <- if (length(BUNDLED)) {
  m <- neon_sites[match(BUNDLED, neon_sites$site), ]
  cbind(m, SITE_INDEX[match(m$site, SITE_INDEX$site),
    c("n_species", "n_points", "n_visits", "n_supported_zero_counts",
      "n_opportunities", "n_supported_zero", "birds_per_count", "top_species")])
} else neon_sites[0, ]

bird_state_choices <- function() {
  st <- sort(unique(site_table$state)); if (!length(st)) return(NULL)
  setNames(st, sprintf("%s (%d)", state_names[st] %||% st, as.integer(table(site_table$state)[st])))
}
bird_sites_in_state <- function(stt) {
  rows <- site_table[site_table$state == stt, ]; rows <- rows[order(rows$name), ]
  if (!nrow(rows)) return(character(0))
  setNames(rows$site, sprintf("%s · %s", rows$site, rows$name))
}

# Field Guide palette (parchment / ink / rust / goldfinch — an Audubon-plate look,
# deliberately distinct from the mammal app's navy/cardinal house style). OLD key
# names are kept and remapped so existing references (e.g. server.R's DDL$sky) keep
# working; the detection-method data colors (sing/call/vis) are LOCKED.
DDL <- list(
  parchment = "#f7f3e9", paper = "#fffdf6", bg = "#f7f3e9",
  ink = "#2b2722", ink2 = "#4a443c", muted = "#7a6f5d", line = "#e3d9c4",
  rust = "#c1502e", rust2 = "#a23f22", goldfinch = "#e8a317", gold_ink = "#9a6b0f",
  sing = "#1a8a5a", call = "#3a8fd6", vis = "#D55E00",            # detection palette (luminance-separated, CVD-safe; mirrors METHOD_COLS)
  dawn1 = "#f6c89a", dawn2 = "#e8a37a", dawn3 = "#c98ba0", dawn4 = "#8fb0c9",
  # legacy aliases -> Field Guide, so old code paths stay on-theme
  navy = "#2b2722", navy2 = "#4a443c", cardinal = "#c1502e",
  gold = "#e8a317", gold2 = "#9a6b0f", sky = "#2f7fb5",
  green = "#1a7f37", green2 = "#12612a")
# The names below are local/system fallback stacks only. No font is downloaded at
# app startup or in the browser; this keeps cold starts and offline source checks
# independent of Google Fonts or another network service.
rubik_stack <- bslib::font_collection(
  "Rubik", "system-ui", "-apple-system", "Segoe UI", "Roboto", "Helvetica Neue", "Arial", "sans-serif")
# The same stack as one CSS font-family string for plotly. A bare "Rubik" made
# every chart fall back to the browser's serif default wherever Rubik is not
# installed locally.
PLOT_FONT <- "Rubik, system-ui, -apple-system, 'Segoe UI', Roboto, 'Helvetica Neue', Arial, sans-serif"
app_theme <- bs_theme(version = 5, bg = "#fffdf6", fg = DDL$ink,
  primary = DDL$rust, secondary = DDL$goldfinch, success = DDL$sing, info = DDL$call,
  warning = DDL$goldfinch, danger = DDL$rust2,
  base_font = rubik_stack, heading_font = rubik_stack, "border-radius" = "10px")

asset_url <- function(path) { f <- file.path("www", path)
  v <- if (file.exists(f)) as.integer(as.numeric(file.mtime(f))) else 0L; sprintf("%s?v=%s", path, v) }
spin <- function(x, img = NULL) shinycssloaders::withSpinner(x, color = DDL$sky, type = 6)
info_pop <- function(title, ..., placement = "auto")
  bslib::popover(tags$span(class = "info-dot", `aria-label` = paste("About:", title),
                           bsicons::bs_icon("info-circle")), ..., title = title, placement = placement)
# Data-derived text placed inside a JavaScript string in an onclick attribute:
# drop quote, backslash and line-break characters first (an entity would be
# decoded back before the script runs). Use js_attr_text() inside raw HTML
# strings; tag attributes are escaped by htmltools, so use js_str_text() there.
js_str_text <- function(x) gsub("['\"\\\\\r\n<>]", "", as.character(x))
js_attr_text <- function(x) htmltools::htmlEscape(js_str_text(x), attribute = TRUE)
esc_html <- function(x) htmltools::htmlEscape(as.character(x))
insight_banner <- function(icon, ..., tone = "navy")
  div(class = paste("chart-insight", paste0("ci-", tone)), bsicons::bs_icon(icon), div(class = "ci-text", ...))
glow_badge <- function(label, color = "#c1502e", glow = color)
  span(class = "glow-badge", style = sprintf("color:#fff; background:%s; border-color:%s;", color, color), label)
card_head <- function(icon, title, ...)
  bslib::card_header(class = "with-info", bsicons::bs_icon(icon), tags$span(class = "ch-title", " ", title), ...)
fmt_int <- function(x) format(round(as.numeric(x)), big.mark = ",", trim = TRUE)
# A detection index can be unavailable (eligible detections without a usable
# clusterSize, as at PUUM); show "n/a", never a zero or the literal "NA".
fmt_index <- function(x, digits = 2) {
  x <- suppressWarnings(as.numeric(x))
  ifelse(is.finite(x), formatC(x, format = "f", digits = digits), "n/a")
}

# temperature display — Fahrenheit (default, US audience) or Celsius. Stored data
# is always °C; these convert for display only. (Spearman/rank stats are unit-free.)
temp_val  <- function(c, unit = "F") if (identical(unit, "C")) c else c * 9 / 5 + 32
temp_unit_lab <- function(unit = "F") if (identical(unit, "C")) "°C" else "°F"
temp_disp <- function(c, unit = "F") {                       # vectorised; NA -> "n/a"
  c <- suppressWarnings(as.numeric(c))
  s <- if (identical(unit, "C")) sprintf("%.1f°C", c) else sprintf("%.0f°F", c * 9 / 5 + 32)
  s[is.na(c)] <- "n/a"; s
}

# ---- biome classification (cross-site gradient color / legend) --------------
# Manual per-site biome (domain alone mixes biomes); anything unlisted = forest.
SITE_BIOME <- c(
  BARR="tundra", TOOL="tundra", NIWO="tundra",
  JORN="desert", SRER="desert", MOAB="desert", ONAQ="desert",
  WOOD="grassland", DCFS="grassland", NOGP="grassland", KONZ="grassland", KONA="grassland",
  CPER="grassland", STER="grassland", OAES="grassland", CLBJ="grassland", YELL="grassland", SJER="grassland",
  GUAN="tropical", LAJA="tropical")
biome_of  <- function(site) { b <- unname(SITE_BIOME[site]); ifelse(is.na(b), "forest", b) }
# Biome hues are LUMINANCE-LADDERED (Okabe-Ito-derived) so the 5 biomes stay
# distinguishable for colour-vision-deficient readers and in grayscale: relative
# luminances run desert .10 < forest .19 < tropical .26 < grassland .42 < tundra
# .51 (min adjacent gap .066). The old set put forest/desert/tropical within .02 L,
# which washed out under CVD. Each biome also carries a redundant plotly marker
# SYMBOL (BIOME_SYM) so colour is never the only channel on the gradient scatter.
BIOME_COL <- c(forest="#1a8a5a", grassland="#E69F00", desert="#9c3a17", tundra="#7fc7ec", tropical="#b07aa1")
BIOME_SYM <- c(forest="circle", grassland="square", desert="diamond", tundra="triangle-up", tropical="cross")
BIOME_LAB <- c(forest="Forest", grassland="Grassland / prairie", desert="Desert / shrub",
               tundra="Tundra / alpine", tropical="Tropical dry forest")
biome_col <- function(b) { out <- unname(BIOME_COL[b]); ifelse(is.na(out), "#9aa6b2", out) }

# ---- precomputed climate / cross-site tables (built by scripts/, loaded once) -
SITE_CLIMATE    <- tryCatch(readRDS("data/site_climate.rds"),    error = function(e) NULL)
SITE_MONTH_CLIM <- tryCatch(readRDS("data/site_month_clim.rds"), error = function(e) NULL)
CROSS_SITE      <- tryCatch(readRDS("data/cross_site.rds"),      error = function(e) NULL)

# One row per site for the "Across the continent" tab. Every bird metric comes
# exclusively from the 2017-2024 cross-site artifact; lifetime SITE_INDEX values
# are deliberately not rejoined. Climate realized-month support uses the same
# bird-window constants and remains explicit in the export.
GRADIENT <- local({
  if (is.null(SITE_CLIMATE) || is.null(CROSS_SITE)) return(NULL)
  climate_fields <- setdiff(names(SITE_CLIMATE), c("analysis_year_min", "analysis_year_max"))
  g <- merge(SITE_CLIMATE[, climate_fields, drop = FALSE], CROSS_SITE,
             by = "site", all = FALSE)
  if (nrow(g) != 47L || any(g$analysis_year_min != BIRD_CROSS_SITE_YEAR_MIN) ||
      any(g$analysis_year_max != BIRD_CROSS_SITE_YEAR_MAX)) return(NULL)
  m <- neon_sites[match(g$site, neon_sites$site), ]
  g$name <- m$name; g$state <- m$state; g$bio <- m$bio
  g$biome <- biome_of(g$site); g$biome_col <- biome_col(g$biome); g$biome_lab <- unname(BIOME_LAB[g$biome])
  # Order the comparison by the exact realized-month temperature estimand.
  # Available-record MAT remains contextual metadata and never substitutes for
  # an unsupported breeding window.
  g[order(g$breeding_temp_c, g$site, na.last = TRUE, method = "radix"), ]
})
