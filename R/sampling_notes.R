# ---------------------------------------------------------------------------
# How each site was sampled: the one source of truth for dated sampling notes.
# The "How this site was sampled" view, the species caption, the PDF report and
# the Atlas feed all read from here. Every row is documented in NEON's issue log
# for DP1.10003.001 or measured from the RELEASE-2026 bundles in data/sites
# (scripts/test_helpers.R re-measures the measured rows). Columns:
#   site          site code, or "all"
#   start, end    dates; end is NA for a change that persists
#   kind          design, gap, site or method
#   label         at most 40 characters
#   text          one sentence, at most 30 words
#   source_label, source_url
# Needs R/site_metadata.R (BIRD_GRID_CUT_2018, BIRD_UBIQUITY_YEAR_MIN) and
# R/bird_helpers.R (bird_effort_by_year()).
# ---------------------------------------------------------------------------

BIRD_NOTES_ISSUE_LOG_URL <- "https://data.neonscience.org/data-products/DP1.10003.001"
BIRD_NOTES_BUNDLE_URL <- "https://doi.org/10.48443/v6hs-mx57"
BIRD_NOTES_MEASURED <- "Measured in the RELEASE-2026 bundle"

sampling_note_rows <- function(site, start, end, kind, label, text, source_label,
                               source_url = BIRD_NOTES_ISSUE_LOG_URL) {
  data.frame(site = site, start = as.Date(start), end = as.Date(end), kind = kind,
             label = label, text = text, source_label = source_label,
             source_url = source_url, stringsAsFactors = FALSE)
}

# Every site counted in 2020 with no valid count that year (all 2020 records
# dated April to July 2020, marked impractical; measured).
BIRD_NO_VALID_2020 <- c(ABBY = 20L, BARR = 63L, DSNY = 90L, SJER = 72L,
                        SOAP = 15L, TEAK = 90L, TOOL = 20L, WREF = 90L)

SAMPLING_NOTES <- rbind(
  sampling_note_rows("all", "2013-01-01", "2019-12-31", "method",
    "Missed counts recorded only from 2020",
    "Before 2020 the data had no field for a scheduled count that did not happen, so missed counts before 2020 are absent, not marked.",
    "NEON issue log 16607"),
  sampling_note_rows("all", "2020-03-23", "2021-12-31", "gap",
    "2020 to 2021: COVID-19, fewer counts",
    "COVID-19 safety rules reduced or cancelled counts from March 2020 to December 2021; valid counts across all sites fell to 2,556 in 2020 from 3,085 in 2019.",
    "NEON issue log 17938"),
  sampling_note_rows(BIRD_GRID_CUT_2018$site, "2018-01-01", NA, "design",
    sprintf("Grid cut: %d to %d points from 2018", BIRD_GRID_CUT_2018$points_before,
            BIRD_GRID_CUT_2018$points_after),
    sprintf("NEON capped every site at %d grids from 2018; up to %d points in %d grids were counted here in a year before, and up to %d since.",
            BIRD_GRID_CUT_2018$grids_after, BIRD_GRID_CUT_2018$points_before,
            BIRD_GRID_CUT_2018$grids_before, BIRD_GRID_CUT_2018$points_after),
    "NEON issue log 25404"),
  sampling_note_rows(names(BIRD_NO_VALID_2020), "2020-01-01", "2020-12-31", "gap",
    "2020: no valid count",
    sprintf("All %d counts recorded here in 2020 were marked impractical during NEON's COVID-19 restrictions, so 2020 has no valid count.",
            unname(BIRD_NO_VALID_2020)),
    "NEON issue log 17938"),
  sampling_note_rows("TOOL", "2020-03-23", "2022-12-31", "gap",
    "2020 to 2022: Toolik quarantine",
    "Toolik Field Station required a quarantine before field work from 2020 to 2022, so NEON could not complete every planned count here.",
    "NEON issue log 67504"),
  sampling_note_rows("TOOL", "2019-01-01", NA, "site",
    "One count a year per point from 2019",
    "NEON counted the 25 points here up to twice a year in 2017 and 2018, and once a year from 2019.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("TOOL", "2021-01-01", NA, "site",
    "20 points from 2021 (25 before)",
    "Points counted here fell from 25 through 2019 to 20 from 2021.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("SJER", "2021-01-01", NA, "site",
    "8 grids from 2021 (10 before)",
    "This site counted 10 grids of 9 points through 2019 and 8 grids from 2021.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("BARR", "2021-01-01", NA, "site",
    "7 grids from 2021 (8 before)",
    "This site counted 8 grids of 9 points through 2019 and 7 grids from 2021, with 6 in 2022.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("MOAB", "2020-01-01", NA, "site",
    "9 grids from 2020 (10 before)",
    "This site counted 10 grids of 9 points through 2019 and 9 grids from 2020.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("PUUM", "2018-01-01", NA, "site",
    "Counted in 2018, 2021 and 2024 only",
    "NEON counted birds here in 2018, 2021 and 2024 only, twice at each of 15 points.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("YELL", "2022-06-12", "2022-10-31", "gap",
    "2022: flood closed roads, no counts",
    "Flooding closed the roads into Yellowstone from June to October 2022; all 90 counts recorded here that year were marked impractical.",
    "NEON issue log 67505"),
  sampling_note_rows("DCFS", "2023-01-01", "2023-12-31", "gap",
    "2023: no valid count",
    "All 20 counts recorded here in 2023 were marked impractical, so 2023 has no valid count.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("LENO", "2023-01-01", "2023-12-31", "gap",
    "2023: no valid count",
    "All 23 counts recorded here in 2023 were marked impractical, so 2023 has no valid count.",
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL),
  sampling_note_rows("SOAP", "2023-01-01", NA, "site",
    "Plots relocated: 14 plots from 2023",
    "NEON relocated plots here in 2023 and 2024; plots counted went from 19 in 2017 to 15 in 2019 and 14 from 2023, though NEON lists 15.",
    "NEON issue log 106704"),
  sampling_note_rows("LAJA", "2024-01-01", NA, "site",
    "Plots relocated: 13 plots from 2024",
    "NEON relocated plots here in 2023 and 2024; plots counted went from 18 in 2017 to 16 from 2018 and 13 in 2024.",
    "NEON issue log 106804"),
  sampling_note_rows("DELA", "2025-12-31", NA, "site",
    "Site closed at the end of 2025",
    "NEON ended field sampling here at the end of December 2025 at the site host's request.",
    "NEON issue log 110504")
)
SAMPLING_NOTES <- SAMPLING_NOTES[order(SAMPLING_NOTES$site, SAMPLING_NOTES$start,
                                       SAMPLING_NOTES$label, method = "radix"), , drop = FALSE]
rownames(SAMPLING_NOTES) <- NULL

# One generated sentence per site from its visits, plus the ubiquity note where
# points left the design before 2018. Both are measured from the loaded bundle.
bird_valid_count_sentence <- function(visits) {
  eff <- bird_effort_by_year(visits)
  counted <- eff[eff$valid_counts > 0L, , drop = FALSE]
  if (!nrow(counted)) return(NULL)
  y0 <- min(counted$year); y1 <- max(counted$year)
  fmt <- function(x) format(x, big.mark = ",", trim = TRUE)
  text <- if (nrow(counted) == 1L)
    sprintf("There were %s valid counts here in %d.", fmt(counted$valid_counts), y0) else
    sprintf("Valid counts per year here ranged from %s to %s in the %d years counted from %d to %d.",
            fmt(min(counted$valid_counts)), fmt(max(counted$valid_counts)), nrow(counted), y0, y1)
  list(text = text, y0 = y0, y1 = y1)
}
bird_generated_sampling_notes <- function(visits) {
  vc <- bird_valid_count_sentence(visits)
  if (is.null(vc)) return(SAMPLING_NOTES[0, , drop = FALSE])
  out <- sampling_note_rows("site", sprintf("%d-01-01", vc$y0), sprintf("%d-12-31", vc$y1), "site",
                            "Valid counts per year", vc$text, BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL)
  v <- visits[visits$valid_count %in% TRUE, , drop = FALSE]
  last <- tapply(as.integer(v$year), as.character(v$pointkey), max)
  early <- sum(last < BIRD_UBIQUITY_YEAR_MIN)
  if (early > 0L) out <- rbind(out, sampling_note_rows("site",
    sprintf("%d-01-01", BIRD_UBIQUITY_YEAR_MIN), NA, "method",
    "Ubiquity uses points counted since 2018",
    sprintf("%d point%s here %s last counted before 2018, so the board's ubiquity counts only the points counted since 2018.",
            early, if (early == 1L) "" else "s", if (early == 1L) "was" else "were"),
    BIRD_NOTES_MEASURED, BIRD_NOTES_BUNDLE_URL))
  out
}

# The notes for one site: the "all" rows, the site's own rows and, given its
# visits, the generated rows. Sorted by start date.
sampling_notes_for <- function(site, visits = NULL) {
  site <- as.character(site)[1]
  out <- SAMPLING_NOTES[SAMPLING_NOTES$site %in% c("all", site), , drop = FALSE]
  if (!is.null(visits)) {
    gen <- bird_generated_sampling_notes(visits)
    if (nrow(gen)) { gen$site <- site; out <- rbind(out, gen) }
  }
  out <- out[order(out$start, out$site == "all", out$label, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  out
}

# The note sentences alone, for the report and the species caption.
bird_site_design_notes <- function(site, visits = NULL) sampling_notes_for(site, visits)$text
