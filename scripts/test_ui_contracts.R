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

cat(sprintf("\nAll %d UI contract checks passed.\n", passed))
