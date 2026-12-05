# Build data/annual_signals.rds, the Atlas feed (contract
# "neon-annual-signals-v1"): one row per site, year with a valid count, and
# signal, built from the committed site bundles with this app's own functions
# (wren's effort audit, 2026-12-04). Long format; columns, in order,
#   site (character), year (integer), signal, value (double), unit, effort
#   (double), effort_unit, thin (logical), note ("" when empty)
# Signals (bird_annual_signals() in R/bird_helpers.R):
#   bird_index          eligible birds over the year's valid six-minute counts,
#                       counts with no detection included in the denominator;
#                       above-species, flyover and other non-eligible rows out
#   bird_richness_rare  species incidence-rarefied over the year's valid counts
#                       to the site's smallest non-thin annual number of them,
#                       the number the unit names
# effort is the year's valid counts. A thin year has fewer valid counts than half
# the site's median over its counted years (bird_effort_by_year()); every value
# it can compute stays filled, thin is TRUE and note says why. A value that
# cannot be computed (richness in a thin year with fewer counts than the site's
# rarefaction level, birds when an eligible detection lacks a count) is NA on a
# row marked thin, with a note. A true zero stays 0. A year whose recorded
# counts were all marked impractical was not sampled and has no row. value and
# effort are rounded to 6 decimals, so a rebuild on another platform matches,
# and the attributes carry no build time.
#   BIRD_OUTPUT_ROOT         tree holding data/sites (default ".")
#   BIRD_ANNUAL_SIGNALS_OUT  output file (default <root>/data/annual_signals.rds)
# scripts/verify_bundle.R re-derives the whole table without these helpers, and
# scripts/test_annual_signals.R checks the contract and that a rebuild matches.

suppressPackageStartupMessages({ library(dplyr) })
source("R/site_metadata.R")
source("R/bird_helpers.R")

ROOT <- Sys.getenv("BIRD_OUTPUT_ROOT", ".")
SITE_DIR <- file.path(ROOT, "data", "sites")
OUT <- Sys.getenv("BIRD_ANNUAL_SIGNALS_OUT", file.path(ROOT, "data", "annual_signals.rds"))
files <- list.files(SITE_DIR, pattern = "^[A-Z]{4}[.]rds$", full.names = TRUE)
files <- files[order(basename(files), method = "radix")]
codes <- sub("[.]rds$", "", basename(files))
if (!identical(codes, sort(as.character(neon_sites$site), method = "radix")) || length(codes) != 47L)
  stop("Annual signals require the exact 47-site release roster.", call. = FALSE)

meta <- vector("list", length(files))
annual <- do.call(rbind, lapply(seq_along(files), function(i) {
  b <- readRDS(files[i])
  if (!identical(as.integer(b$meta$schema_version), 4L))
    stop(codes[i], " is not a schema-v4 physical-count bundle.", call. = FALSE)
  valid_dates <- substr(as.character(b$visits$startDate[b$visits$valid_count %in% TRUE]), 1L, 10L)
  meta[[i]] <<- list(product = as.character(b$meta$product), release = as.character(b$meta$release),
                     last_valid = max(valid_dates))
  bird_annual_signals(codes[i], b$obs, b$opportunity, b$visits)
}))
product <- unique(vapply(meta, `[[`, character(1), "product"))
release <- unique(vapply(meta, `[[`, character(1), "release"))
data_through <- max(vapply(meta, `[[`, character(1), "last_valid"))
if (!identical(product, "DP1.10003.001") || length(release) != 1L || !nzchar(release) ||
    !grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", data_through) || is.na(as.Date(data_through, "%Y-%m-%d")))
  stop("Bundles disagree on product or release, or a valid count lacks a date.", call. = FALSE)

annual <- annual[order(annual$site, annual$year, annual$signal, method = "radix"), , drop = FALSE]
rownames(annual) <- NULL
annual$value <- round(annual$value, 6)
annual$effort <- round(annual$effort, 6)
attr(annual, "contract") <- BIRD_ANNUAL_CONTRACT
attr(annual, "product") <- product
attr(annual, "release") <- release
attr(annual, "data_through") <- data_through
if (!identical(BIRD_THIN_SHARE, 0.5)) stop("Update the thin_rule sentence for the new floor.", call. = FALSE)
attr(annual, "thin_rule") <- paste(
  "A site-year is thin when its valid six-minute counts are under half the site's median over the years",
  "it has a valid count, and a row whose value cannot be computed is thin too.")
attr(annual, "signals") <- c(
  bird_index = "Eligible protocol-window non-flyover species-level birds over the year's valid six-minute counts, counts with no detection included; a detection index, not abundance.",
  bird_richness_rare = "Species incidence-rarefied over the year's valid six-minute counts to the site's smallest non-thin annual number of valid counts, the number the unit names; NA in a thin year with fewer counts than that.")

# The contract, checked before anything is written.
key <- paste(annual$site, annual$year, annual$signal, sep = "|")
units_per_site <- tapply(annual$unit, paste(annual$site, annual$signal), function(u) length(unique(u)))
rich <- annual$signal == "bird_richness_rare"
t_level <- suppressWarnings(as.integer(sub("^species expected in ([0-9]+) valid counts$", "\\1",
                                           annual$unit)))
types <- c(site = "character", year = "integer", signal = "character", value = "double",
           unit = "character", effort = "double", effort_unit = "character",
           thin = "logical", note = "character")
fails <- c(
  "columns, order or types" = !identical(names(annual), BIRD_ANNUAL_COLUMNS) ||
    !identical(vapply(annual, typeof, character(1)), types),
  "NA in site, year, signal, unit, effort_unit, thin or note" =
    anyNA(annual[c("site", "year", "signal", "unit", "effort_unit", "thin", "note")]),
  "a duplicate site, year and signal" = anyDuplicated(key) > 0L,
  "the 47-site roster" = !setequal(unique(annual$site), codes),
  "signal names" = !all(annual$signal %in% names(attr(annual, "signals"))),
  "a sampled year lacks a signal" = any(table(paste(annual$site, annual$year)) != 2L),
  "effort not finite and positive" = any(!is.finite(annual$effort)) || any(annual$effort < 1),
  "a richness unit that does not name the site's level" = anyNA(t_level[rich]) || any(t_level[rich] < 1L),
  "a signal's unit changes within a site" = any(units_per_site != 1L),
  "an NA value on a row not marked thin or without a note" =
    any(is.na(annual$value) & (!annual$thin | !nzchar(annual$note))),
  "a richness value missing where the year reached the level" =
    any(rich & is.na(annual$value) & annual$effort >= t_level, na.rm = TRUE),
  "a richness value below the level without its extrapolation note" =
    any(rich & !is.na(annual$value) & annual$effort < t_level &
          !grepl("Extrapolated from", annual$note, fixed = TRUE), na.rm = TRUE),
  "a bird index missing without a reason" =
    any(!rich & is.na(annual$value) & !grepl("Birds unavailable", annual$note, fixed = TRUE)),
  "a thin row without a note" = any(annual$thin & !nzchar(annual$note)),
  "a non-finite or negative value" = any(!is.na(annual$value) & (!is.finite(annual$value) | annual$value < 0)))
if (any(fails))
  stop("Annual signals failed the neon-annual-signals-v1 contract: ",
       paste(names(fails)[fails], collapse = "; "), ".", call. = FALSE)
dir.create(dirname(OUT), recursive = TRUE, showWarnings = FALSE)
saveRDS(annual, OUT, compress = "xz", version = 3)
cat(sprintf("OK: wrote %s: %d rows, %d site-years at 47 sites, %d thin rows, %d NA values, data through %s.\n",
            OUT, nrow(annual), nrow(annual) / 2L, sum(annual$thin), sum(is.na(annual$value)), data_through))
