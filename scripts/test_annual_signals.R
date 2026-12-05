# The Atlas feed, data/annual_signals.rds, against the Atlas's contract
# "neon-annual-signals-v1" (rules 1 to 7), then rule 8: a rebuild from the
# committed bundles into a temporary file must be identical() to the committed
# file. If the rebuild check fails, run
#   Rscript --vanilla scripts/build_annual_signals.R
# and commit data/annual_signals.rds.

ROOT <- Sys.getenv("BIRD_OUTPUT_ROOT", ".")
COMMITTED <- file.path(ROOT, "data", "annual_signals.rds")
passed <- 0L
check <- function(ok, rule) {
  if (!isTRUE(ok)) stop("data/annual_signals.rds breaks neon-annual-signals-v1 ", rule,
                        ". Fix scripts/build_annual_signals.R or R/bird_helpers.R and rebuild.", call. = FALSE)
  passed <<- passed + 1L
}
one_sentence <- function(x) is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x) &&
  grepl("[.]$", x) && !grepl("[.!?]\\s+[A-Z]", x)

a <- readRDS(COMMITTED)
types <- c(site = "character", year = "integer", signal = "character", value = "double",
           unit = "character", effort = "double", effort_unit = "character",
           thin = "logical", note = "character")

# 1. A plain data frame with exactly these columns, in order, of these types.
check(identical(class(a), "data.frame"), "rule 1 (a plain data frame)")
check(identical(vapply(a, typeof, character(1)), types), "rule 1 (columns, order and types)")
# 2. No NA in site, year, signal, unit, effort_unit or thin; note is "" when empty.
check(!anyNA(a[c("site", "year", "signal", "unit", "effort_unit", "thin")]), "rule 2 (NA in a key column)")
check(!anyNA(a$note), "rule 2 (note is NA)")
# 3. One row per site, year and signal; a year with no sampling has no row.
check(!anyDuplicated(a[c("site", "year", "signal")]), "rule 3 (duplicate site, year and signal)")
check(all(table(paste(a$site, a$year)) == 2L), "rule 3 (a sampled year lacks a signal)")
check(all(a$effort > 0), "rule 3 (a year with no valid count has a row)")
# 4. value is a rate or an index, never a raw count, and stays filled on thin rows.
check(all(a$unit[a$signal == "bird_index"] == "birds per valid six-minute count") &&
        all(grepl("^species expected in [0-9]+ valid counts$", a$unit[a$signal == "bird_richness_rare"])),
      "rule 4 (value is not a rate or an effort-standardised index)")
check(all(is.finite(a$value[a$thin])), "rule 4 (a thin row lost its value)")
check(all(a$value >= 0, na.rm = TRUE), "rule 4 (negative value)")
# 5. One unit per signal; it differs between sites only by the site-fixed number it names.
check(all(tapply(a$unit, paste(a$site, a$signal), function(u) length(unique(u))) == 1L),
      "rule 5 (a signal's unit changes within a site)")
check(length(unique(sub("[0-9]+", "N", a$unit[a$signal == "bird_richness_rare"]))) == 1L &&
        length(unique(a$unit[a$signal == "bird_index"])) == 1L,
      "rule 5 (units differ by more than a site-fixed number)")
# 6. effort is finite and not negative on every row.
check(all(is.finite(a$effort)) && all(a$effort >= 0), "rule 6 (effort)")
# 7. Attributes, and no build date or time anywhere.
at <- attributes(a)
check(setequal(names(at), c("names", "class", "row.names", "contract", "product", "release",
                            "data_through", "thin_rule", "signals")), "rule 7 (attribute set)")
check(identical(at$contract, "neon-annual-signals-v1"), "rule 7 (contract)")
check(identical(at$product, "DP1.10003.001"), "rule 7 (product)")
check(is.character(at$release) && length(at$release) == 1L && grepl("^RELEASE-[0-9]{4}$", at$release),
      "rule 7 (release)")
check(is.character(at$data_through) && length(at$data_through) == 1L &&
        grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", at$data_through) &&
        !is.na(as.Date(at$data_through, "%Y-%m-%d")) &&
        as.integer(substr(at$data_through, 1L, 4L)) == max(a$year), "rule 7 (data_through)")
check(one_sentence(at$thin_rule), "rule 7 (thin_rule is one sentence)")
check(is.character(at$signals) && setequal(names(at$signals), unique(a$signal)) &&
        all(vapply(at$signals, one_sentence, logical(1))), "rule 7 (signals, one sentence each)")
check(!any(vapply(a, function(x) inherits(x, c("Date", "POSIXt")), logical(1))) &&
        !any(grepl("built|build_time|created|timestamp", names(at), ignore.case = TRUE)),
      "rule 7 (a build date or time)")
# Signal names stay as the Atlas knows them.
check(setequal(unique(a$signal), c("bird_index", "bird_richness_rare")), "signal names")

# 8. The committed file is exactly what the committed bundles build.
tmp <- tempfile(fileext = ".rds")
status <- system2(file.path(R.home("bin"), "Rscript"), c("--vanilla", "scripts/build_annual_signals.R"),
                  env = paste0("BIRD_ANNUAL_SIGNALS_OUT=", shQuote(tmp)))
if (!identical(as.integer(status), 0L) || !file.exists(tmp))
  stop("scripts/build_annual_signals.R failed on the committed bundles.", call. = FALSE)
if (!identical(readRDS(tmp), a))
  stop("data/annual_signals.rds is not what the committed bundles build (neon-annual-signals-v1 rule 8). ",
       "Run `Rscript --vanilla scripts/build_annual_signals.R` and commit data/annual_signals.rds.", call. = FALSE)
passed <- passed + 1L
unlink(tmp)
cat(sprintf("OK: %d neon-annual-signals-v1 checks passed on %d rows; a rebuild from the committed bundles is identical.\n",
            passed, nrow(a)))
