#!/usr/bin/env Rscript

# Static checks of how the app says a site is ready. They read server.R and
# www/app.js; nothing is sourced or started.
# Run from the repository root: Rscript --vanilla scripts/test_ui_contracts.R

args <- commandArgs(trailingOnly = FALSE)
file_arg <- sub("^--file=", "", args[grepl("^--file=", args)])
root <- if (length(file_arg)) normalizePath(file.path(dirname(file_arg), "..")) else
  normalizePath(".")

passed <- 0L
check <- function(ok, label) {
  if (!isTRUE(ok)) stop(sprintf("FAIL: %s", label), call. = FALSE)
  passed <<- passed + 1L
  cat(sprintf("PASS %02d: %s\n", passed, label))
}

# ---- a tab chosen at "ready" stays chosen (2026-12-05) ----------------------
# A load ends with nav_select("tabs", "overview"), which reaches the browser
# with the rest of that flush, while a custom message goes out at once: sent
# straight after it, the loadDone hid the overlay before the switch landed, and
# a tab chosen then was switched back. So in any block that switches tabs, a
# later loadDone or countUp goes out from session$onFlushed(). Refused loads
# switch no tab and send loadDone at once. The browser check is
# scripts/check_tab_after_load.mjs.
on_session <- function(f, fn) {
  is.call(f) && identical(f[[1]], as.name("$")) &&
    identical(f[[2]], as.name("session")) && identical(f[[3]], as.name(fn))
}
ready_sends <- function(e, flushed = FALSE) {
  if (!is.call(e)) return(NULL)
  out <- NULL
  if (on_session(e[[1]], "sendCustomMessage") && length(e) >= 2L &&
      is.character(e[[2]]) && e[[2]] %in% c("loadDone", "countUp")) {
    out <- data.frame(msg = e[[2]], flushed = flushed)
  }
  inner <- flushed || on_session(e[[1]], "onFlushed")
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) out <- rbind(out, ready_sends(e[[i]], inner))
  }
  out
}
tab_switch <- function(s) {
  is.call(s) && identical(s[[1]], as.name("nav_select")) && length(s) >= 3L &&
    identical(s[[2]], "tabs")
}
switch_blocks <- list()
find_switch_blocks <- function(e) {
  if (!is.call(e)) return(invisible())
  if (identical(e[[1]], as.name("{"))) {
    stmts <- as.list(e)[-1L]
    k <- which(vapply(stmts, tab_switch, logical(1)))
    if (length(k)) {
      after <- do.call(rbind, lapply(stmts[seq_along(stmts) > min(k)], ready_sends))
      switch_blocks[[length(switch_blocks) + 1L]] <<-
        if (is.null(after)) data.frame(msg = character(), flushed = logical()) else after
    }
  }
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) find_switch_blocks(e[[i]])
  }
}
server_exprs <- parse(file.path(root, "server.R"), keep.source = FALSE)
for (ex in server_exprs) find_switch_blocks(ex)
all_sends <- do.call(rbind, lapply(server_exprs, ready_sends))
check(length(switch_blocks) >= 1L &&
        all(vapply(switch_blocks, function(s) all(s$flushed), logical(1))) &&
        any(vapply(switch_blocks, function(s) {
          all(c("loadDone", "countUp") %in% s$msg[s$flushed])
        }, logical(1))),
      "after nav_select(\"tabs\", ...) a load sends its countUp and loadDone from session$onFlushed(), not at once")
check(!is.null(all_sends) && any(all_sends$msg == "countUp") &&
        all(all_sends$flushed[all_sends$msg == "countUp"]),
      "server.R sends countUp only from session$onFlushed()")

js_text <- paste(readLines(file.path(root, "www", "app.js"), warn = FALSE, encoding = "UTF-8"),
                 collapse = "\n")
js_lines <- strsplit(js_text, "\n", fixed = TRUE)[[1]]
js_code <- js_lines[!grepl("^\\s*(//|/?\\*)", js_lines)]
done_calls <- grep("smtLoadDone(", js_code, fixed = TRUE, value = TRUE)
count_body <- regmatches(js_text, regexpr("function animateCount\\(el\\) \\{[\\s\\S]*?\\n\\}",
                                          js_text, perl = TRUE))
check(length(done_calls) == 2L &&
        sum(grepl("^function smtLoadDone\\(", done_calls)) == 1L &&
        sum(grepl('Shiny.addCustomMessageHandler("loadDone", function (_payload) { smtLoadDone(); });',
                  done_calls, fixed = TRUE)) == 1L &&
        length(count_body) == 1L && !grepl("smtLoadDone", count_body, fixed = TRUE),
      "www/app.js: only the loadDone handler calls smtLoadDone(); the hero count-up only counts")

# ---- the overlay's safety net (2026-12-06) -----------------------------------
# When no loadDone comes, smtLoadStart() writes a note at 90 s and lifts the
# overlay 5 s later. The 5 s lift was an unstored setTimeout inside the 90 s
# callback, so a late loadDone and a new start inside those 5 s let the earlier
# load's lift close the new load's overlay. Both steps are now stored in
# smtSafetyTimer, which smtLoadDone() and the next smtLoadStart() clear first
# (as in Small Mammal's scripts/test_ready_signal.R). smtLoadStart() also sets a
# 0 ms focus timer, which lifts nothing and is not counted. This check fails on
# master cf78113; the browser version is the safety-net part of
# scripts/check_tab_after_load.mjs.
src <- gsub("/\\*.*?\\*/", "", js_text, perl = TRUE)                  # block comments out
src <- gsub("(^|[^:\"'\\\\])//[^\n]*", "\\1", src, perl = TRUE)      # line comments out
body_of <- function(src, name) {
  at <- regexpr(sprintf("function %s(", name), src, fixed = TRUE)
  if (at < 0) return("")
  chars <- strsplit(substring(src, at), "")[[1]]
  open <- match("{", chars)
  if (is.na(open)) return("")
  depth <- 0L
  for (i in seq.int(open, length(chars))) {
    if (chars[i] == "{") depth <- depth + 1L
    if (chars[i] == "}") {
      depth <- depth - 1L
      if (depth == 0L) return(paste(chars[(open + 1L):(i - 1L)], collapse = ""))
    }
  }
  ""
}
count_of <- function(x, re) sum(gregexpr(re, x, perl = TRUE)[[1]] > 0)
load_start <- body_of(src, "smtLoadStart")
load_done <- body_of(src, "smtLoadDone")
lift_re <- "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\(\\s*smtLoadDone\\s*,\\s*5000\\s*\\)"
note_re <- "\\bsmtSafetyTimer\\s*=\\s*setTimeout\\s*\\(\\s*function\\s*\\(\\s*\\)\\s*\\{[^}]*?loadNote[\\s\\S]*?\\},\\s*90000\\s*\\)"
clear_at <- regexpr("clearTimeout(smtSafetyTimer)", load_start, fixed = TRUE)
set_at <- regexpr("smtSafetyTimer = setTimeout(", load_start, fixed = TRUE)
check(count_of(src, "\\bsetTimeout\\s*\\(\\s*smtLoadDone\\b") == 1L && count_of(load_start, lift_re) == 1L &&
        count_of(load_start, note_re) == 1L &&
        grepl("^\\s*clearTimeout\\(smtSafetyTimer\\);", load_done) && clear_at > 0 && set_at > clear_at,
      paste("www/app.js: both steps of the safety net in smtLoadStart() are stored in smtSafetyTimer (the 90 s note",
            "and the one timed lift, smtSafetyTimer = setTimeout(smtLoadDone, 5000)), and smtLoadDone() and",
            "smtLoadStart() clear smtSafetyTimer first"))

# ---- a statistic stays on one line of the page (2026-12-06) -------------------
# Climate layer 2026-12-4's climate_nbsp() puts a no-break space on each side of
# the "=" in "r = " and "p = " and between a number and "°C", so a phone does
# not break a statistic from its value. It goes where a card line becomes HTML:
# the card's setting, driver and caveat lines, the "in context" line and the
# modal's setting line. Not the "Why this driver" line (table text, which holds
# no statistic) and nothing written to a file. This check fails on master
# ad89e5c, where those lines go onto the page as plain text.
nbsp_call <- function(e) is.call(e) && identical(e[[1]], as.name("climate_nbsp"))
class_of <- function(e) {
  k <- if (is.null(names(e))) integer() else which(names(e) == "class")
  if (length(k) == 1L && is.character(e[[k]])) e[[k]] else NA_character_
}
card_fields <- list()
card_blocks <- list()
walk_card <- function(e, parent = NULL) {
  if (!is.call(e)) return(invisible())
  if (identical(e[[1]], as.name("$")) && identical(e[[2]], as.name("ln")) &&
      as.character(e[[3]]) %in% c("setting", "driver", "caveat")) {
    guard <- is.call(parent) && identical(parent[[1]], as.name("is.null"))
    if (!guard) card_fields[[length(card_fields) + 1L]] <<-
      data.frame(field = as.character(e[[3]]), wrapped = nbsp_call(parent))
  }
  cls <- class_of(e)
  if (!is.na(cls) && (startsWith(cls, "ec-clim-line") || identical(cls, "clim-context"))) {
    nm <- names(e)
    if (is.null(nm)) nm <- rep("", length(e))
    body <- as.list(e)[-1L][!nzchar(nm[-1L])]
    card_blocks[[length(card_blocks) + 1L]] <<-
      data.frame(class = cls, wrapped = length(body) > 0L && all(vapply(body, nbsp_call, logical(1))))
  }
  for (i in seq_along(e)[-1L]) {
    if (!identical(e[[i]], quote(expr = ))) walk_card(e[[i]], e)
  }
}
for (ex in server_exprs) walk_card(ex)
fields <- do.call(rbind, card_fields)
blocks <- do.call(rbind, card_blocks)
check(!is.null(fields) && all(fields$wrapped) &&
        identical(as.integer(table(factor(fields$field, c("setting", "driver", "caveat")))), c(2L, 1L, 1L)),
      "server.R: the card's setting, driver and caveat lines and the modal's setting line pass through climate_nbsp()")
check(!is.null(blocks) && all(blocks$wrapped) && sum(startsWith(blocks$class, "ec-clim-line")) == 3L &&
        sum(blocks$class == "clim-context") == 1L,
      "server.R: each ec-clim-line div and the \"in context\" paragraph carry their text through climate_nbsp()")

cat(sprintf("\nAll %d UI contract checks passed.\n", passed))
