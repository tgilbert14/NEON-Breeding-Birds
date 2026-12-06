# ===========================================================================
# NEON Breeding Bird Explorer — server.R
# ===========================================================================
bird_report_export <- function(board, site, release, site_summary, visits, opportunity) {
  body <- board
  if (nrow(body)) {
    body$row_type <- rep("species", nrow(body))
  } else {
    # A fully sampled all-zero site is evidence, not an empty export. Preserve
    # its denominators and supported-zero counts in one explicit summary row.
    body <- data.frame(row_type = "site_summary", scientificName = NA_character_,
                       stringsAsFactors = FALSE)
  }
  nr <- nrow(body)
  supported_years <- opportunity$year[opportunity$supported %in% TRUE]
  yrs <- if (length(supported_years)) range(supported_years) else c(NA_integer_, NA_integer_)
  body$site <- rep(site, nr)
  body$release <- rep(release, nr)
  body$site_year_min <- rep(if (!any(is.na(yrs))) yrs[[1]] else NA_integer_, nr)
  body$site_year_max <- rep(if (!any(is.na(yrs))) yrs[[2]] else NA_integer_, nr)
  body$site_n_species <- rep(site_summary$n_species, nr)
  body$site_n_points <- rep(site_summary$n_points, nr)
  body$site_n_valid_counts <- rep(site_summary$n_visits, nr)
  body$site_n_supported_zero_counts <- rep(sum(visits$outcome == "supported_zero"), nr)
  body$site_n_supported_point_years <- rep(sum(opportunity$supported %in% TRUE), nr)
  body$site_n_supported_zero_point_years <- rep(sum(opportunity$outcome == "supported_zero"), nr)
  body$site_birds_per_count <- rep(site_summary$birds_per_count, nr)
  body$site_n_detections_without_count <- rep(site_summary$n_detections_without_count %||% 0L, nr)
  body$site_n_detections_count_read_as_one <- rep(site_summary$n_detections_count_read_as_one %||% 0L, nr)
  body$site_flyover_birds <- rep(site_summary$flyover_birds %||% 0, nr)
  for (cc in setdiff(REPORT_KEEP, names(body))) body[[cc]] <- rep(NA, nr)
  body[, REPORT_KEEP, drop = FALSE]
}

server <- function(input, output, session) {
  is_dark <- function() identical(input$colorMode, "dark")
  plotly_theme <- function(p, legend = TRUE) {
    dark <- is_dark(); ink <- if (dark) "#efe7d6" else "#2b2722"
    grid <- if (dark) "rgba(239,231,214,0.09)" else "rgba(43,39,34,0.07)"; zero <- if (dark) "rgba(239,231,214,0.20)" else "rgba(43,39,34,0.14)"
    lin <- if (dark) "#3a3328" else "#e3d9c4"; legc <- if (dark) "#cabfa8" else "#4a443c"
    p %>% plotly::layout(paper_bgcolor = "rgba(0,0,0,0)", plot_bgcolor = "rgba(0,0,0,0)",
      font = list(color = ink, family = PLOT_FONT),
      xaxis = list(gridcolor = grid, zerolinecolor = zero, linecolor = lin),
      yaxis = list(gridcolor = grid, zerolinecolor = zero, linecolor = lin),
      legend = list(bgcolor = "rgba(0,0,0,0)", orientation = "h", y = -0.2, font = list(color = legc)),
      margin = list(l = 55, r = 30, t = 48, b = 44),
      hoverlabel = list(bgcolor = if (dark) "rgba(38,33,27,0.97)" else "rgba(43,39,34,0.95)", bordercolor = "#e8a317", font = list(color = "#fff", family = PLOT_FONT, size = 13))) %>%
      plotly::config(displayModeBar = FALSE, responsive = TRUE)
  }
  note_plot <- function(msg, icon = "\U0001F426") plotly::plot_ly(type="scatter", mode="markers") %>%
    plotly::layout(paper_bgcolor="rgba(0,0,0,0)", plot_bgcolor="rgba(0,0,0,0)", xaxis=list(visible=FALSE), yaxis=list(visible=FALSE),
      annotations=list(list(text=paste0(icon,"<br>",msg), showarrow=FALSE, font=list(color=if(is_dark())"#b3a692" else "#7a6f5d", size=15), align="center"))) %>%
    plotly::config(displayModeBar = FALSE)

  # A chart's own width, steadied (the Small Mammal Tracker pattern). A chart
  # that reads its width straight from session$clientData is redrawn on every
  # pixel of change, and each redraw swaps the chart for the loading spinner. A
  # scrollbar that comes and goes with the chart moves the width by about 17 px,
  # so a width is taken once and replaced only when it moves by 24 px or more;
  # a hidden chart (width 0) keeps its last width.
  chart_widths <- reactiveValues()
  for (id in c("topBar", "decayPlot")) local({
    key <- id; input_name <- paste0("output_", id, "_width")
    observe({
      x <- session$clientData[[input_name]]
      if (is.null(x) || !is.finite(x) || x <= 0) return()
      cur <- isolate(chart_widths[[key]])
      if (is.null(cur) || abs(x - cur) >= 24) chart_widths[[key]] <- x
    }, priority = 100)
  })
  chart_width <- function(id) chart_widths[[id]]

  # wren's on-page caveat where the index reads blank cluster sizes as one bird.
  read_as_one_caveat <- function(sb = rv$sb) {
    if (is.null(sb) || (sb$n_detections_count_read_as_one %||% 0L) <= 0L) return(NULL)
    bird_cluster_read_caveat(rv$site, sb$read_as_one_years, sb$n_detections_count_read_as_one, sb$index_birds)
  }
  # Search captions: name the sites whose 2017-2024 index reads blank cluster
  # sizes as one bird (wren's ruling), when any is among the rows shown.
  read_as_one_search_note <- function(sites) {
    if (is.null(CROSS_SITE) || !"n_detections_count_read_as_one_window" %in% names(CROSS_SITE)) return("")
    hit <- intersect(sites, CROSS_SITE$site[CROSS_SITE$n_detections_count_read_as_one_window > 0L])
    if (!length(hit)) return("")
    listed <- vapply(hit, function(code) sprintf("%s (%s)", code, paste(
      BIRD_CLUSTER_READ_AS_ONE$year[BIRD_CLUSTER_READ_AS_ONE$site == code], collapse = ", ")), character(1))
    sprintf(" At %s the index reads each blank cluster size as one bird, because NEON crews there wrote a size only for groups; if any blank was an uncounted group, the true figure is higher.",
            paste(listed, collapse = " and "))
  }
  # 2017-2024 detections read as one bird, per site (0 where none or unknown).
  read_as_one_window <- function(sites) {
    if (is.null(CROSS_SITE) || !"n_detections_count_read_as_one_window" %in% names(CROSS_SITE))
      return(rep(0L, length(sites)))
    v <- CROSS_SITE$n_detections_count_read_as_one_window[match(sites, CROSS_SITE$site)]
    ifelse(is.na(v), 0L, as.integer(v))
  }
  # Protected-species caveat plus this site's share of records above species level.
  richness_minimum_text <- function() {
    share <- bird_coarse_record_share(rv$obs, rv$held)
    coarse <- if (!is.null(share) && share$k > 0L) sprintf(
      " %s of %s bird records here are above species level, for protection or because the bird was not identified to species.",
      fmt_int(share$k), fmt_int(share$n)) else ""
    paste0(BIRD_PROTECTED_CAVEAT, coarse)
  }

  rv <- reactiveValues(obs=NULL, held=NULL, visits=NULL, opportunity=NULL, points=NULL,
    observer_support=NULL, board=NULL, sb=NULL, point_effort=NULL, grids=NULL, effort_years=NULL,
    nvis=0, nopp=0, label=NULL, site=NULL, sp=NULL, ctx=NULL, is_demo=FALSE, grid=NULL, pendingSite=NULL)
  empty_board <- bird_empty_board

  # chao2_points(), site_coverage() and bird_accum() each rebuild the incidence
  # support from the whole detection ledger (1.6 to 2.4 s apiece at SRER), and the
  # Overview and Community outputs called them seven times per site. Compute each
  # once per loaded site and share it; the helpers and their results are unchanged.
  site_chao2 <- reactive(chao2_points(rv$obs, rv$visits))
  site_cov <- reactive(site_coverage(rv$obs, rv$visits))
  site_accum <- reactive(bird_accum(rv$obs, rv$visits))

  observe({ ch <- bird_state_choices(); updateSelectInput(session, "stateSel", choices = ch, selected = if ("AZ" %in% ch) "AZ" else NULL) })
  # State cascade. When a map dot or browse-list card was tapped, rv$pendingSite
  # holds the picked site so the dropdowns snap to THAT site (not site #1 of the
  # state) and we load it, keeping the sidebar in sync with the map. A plain
  # state change (user spinning the dropdown) just lists the state's sites.
  observeEvent(input$stateSel, {
    sites <- bird_sites_in_state(input$stateSel)
    pend  <- rv$pendingSite
    # Consume a pending pick only on the echo of ITS state; an earlier state's
    # echo during rapid picks must not drop the latest pick.
    if (!is.null(pend) && pend %in% sites) {
      rv$pendingSite <- NULL
      updateSelectInput(session, "site", choices = sites, selected = pend)
      load_site(pend)   # map/browse pick -> load it
    } else updateSelectInput(session, "site", choices = sites, selected = if (length(sites)) sites[[1]] else NULL)
  }, ignoreInit = FALSE, ignoreNULL = TRUE)
  # ---- The site's stated climate driver (R/climate.R) -------------------------
  # The driver comes from the site's climate setting through the stated table
  # (data/driver_priors.csv), never from a search for the best correlation. The
  # response is this app's yearly birds per valid six-minute count with thin years removed, the
  # same series the Atlas reads; the weather is Daymet, complete for 1991 on.
  clim_site <- reactive({
    s <- input$site; if (is.null(s) || !nzchar(s)) NULL else s
  })
  clim_feed <- reactive({
    s <- clim_site(); if (is.null(s) || is.null(CLIM_FEED)) return(NULL)
    f <- CLIM_FEED[CLIM_FEED$site == s, , drop = FALSE]
    if (nrow(f)) f[order(f$year), , drop = FALSE] else NULL
  })
  clim_test <- reactive({
    s <- clim_site(); f <- clim_feed()
    if (is.null(s) || is.null(f) || is.null(CLIM)) return(NULL)
    y <- f[!f$thin & is.finite(f$value), c("year", "value"), drop = FALSE]
    tryCatch(climate_driver_test(CLIM, s, "bird_index", y, explore = CLIM_EXPLORE), error = function(e) NULL)
  })
  clim_lines <- reactive(climate_card_lines(clim_test(), "Birds per count", "breeding birds", up = "were higher", down = "were lower"))

  output$climateDriver <- renderUI({
    ln <- clim_lines(); if (is.null(ln)) return(NULL)
    rail <- switch(ln$tier %||% "none", supported = "rail-strong", suggestive = "rail-mod", "rail-weak")
    div(class = paste("ec ec-climate", rail),
      div(class = "ec-eyebrow", bs_icon("cloud-sun"), tags$span("this site's climate driver")),
      div(class = "ec-clim-line ec-clim-setting", climate_nbsp(ln$setting)),
      if (!is.null(ln$driver)) div(class = "ec-clim-line ec-clim-driver", climate_nbsp(ln$driver)),
      if (!is.null(ln$caveat)) div(class = "ec-clim-line ec-clim-caveat", climate_nbsp(ln$caveat)),
      div(class = "ec-clim-more",
        actionLink("climDetail", "Why this driver, and the years behind it")))
  })

  # the driver and response paired by year, for the scatter and the context line
  clim_pairs <- reactive({
    t <- clim_test(); f <- clim_feed(); s <- clim_site()
    if (is.null(t) || is.null(t$links) || is.null(f)) return(NULL)
    L <- t$links[t$links$role == "lead", , drop = FALSE]; if (!nrow(L)) return(NULL)
    y <- f[!f$thin & is.finite(f$value), c("year", "value"), drop = FALSE]
    m <- climate_pairs(climate_driver_series(CLIM, s, L$driver[1]), y, L$lag[1])
    if (is.null(m) || !nrow(m)) return(NULL)
    list(m = m, L = L[1, ], unit = climate_driver_words(CLIM, s, L$driver[1])$unit)
  })

  output$climScatter <- renderPlotly({
    cp <- clim_pairs()
    if (is.null(cp)) return(plotly::plotly_empty(type = "scatter", mode = "markers"))
    m <- cp$m; L <- cp$L
    xlab <- sprintf("%s (%s)", L$label, cp$unit)   # the lag is in the note under the chart
    m$pos <- label_positions(m$x, m$y)   # close points put their years on different sides
    p <- plot_ly(m, x = ~x, y = ~y, type = "scatter", mode = "markers+text", text = ~response_year,
                 textposition = ~pos, textfont = list(size = 11), cliponaxis = FALSE,
                 marker = list(size = 9, color = "#2f6f9f"),
                 hovertemplate = paste0("%{text}<br>", L$label, ": %{x:.0f} ", cp$unit,
                                        "<br>birds per valid count: %{y:.1f}<extra></extra>"))
    if (nrow(m) >= 6 && is.finite(L$r)) {
      fit <- stats::lm(y ~ x, data = m); xs <- range(m$x)
      p <- add_lines(p, x = xs, y = as.numeric(stats::predict(fit, data.frame(x = xs))), inherit = FALSE,
                     line = list(color = "#8a97a8", dash = "dash", width = 1.5), hoverinfo = "skip")
    }
    layout(p, showlegend = FALSE, margin = list(t = 18, r = 12),
           xaxis = list(title = xlab, zeroline = FALSE),
           yaxis = list(title = "Birds per valid six-minute count", zeroline = FALSE, rangemode = "tozero")) |>
      config(displayModeBar = FALSE)
  })

  observeEvent(input$climDetail, {
    t <- clim_test(); ln <- clim_lines(); f <- clim_feed(); s <- clim_site()
    if (is.null(t) || is.null(ln)) return()
    pri <- t$priors; lead <- pri[pri$tier == "lead", , drop = FALSE]
    why_row <- if (nrow(lead)) lead[1, ] else if (!is.null(t$none)) as.data.frame(t$none, stringsAsFactors = FALSE) else NULL
    src <- if (!is.null(why_row) && nzchar(why_row$source_label %||% "")) {
      word <- if (identical(why_row$basis, "published study")) "Source: " else "Related: "
      lab <- htmltools::htmlEscape(why_row$source_label)
      HTML(paste0(word, if (nzchar(why_row$source_url %||% ""))
        sprintf("<a href='%s' target='_blank' rel='noopener'>%s</a>", htmltools::htmlEscape(why_row$source_url, attribute = TRUE), lab)
        else lab, "."))
    }
    cp <- clim_pairs()
    context <- if (!is.null(cp)) {
      m <- cp$m; yrs <- m$response_year - cp$L$lag
      pick <- unique(c(yrs[which.min(m$x)], yrs[which.max(m$x)]))
      words <- vapply(pick, function(yr) sprintf("%d: %s", yr,
        climate_rank_words(CLIM, s, cp$L$driver, yr) %||% ""), "")
      tags$p(class = "clim-context", climate_nbsp(paste0(paste(words, collapse = "; "), ".")))
    }
    links <- t$links
    tab <- if (!is.null(links) && nrow(links)) {
      fmt_r <- function(r) ifelse(is.finite(r), sprintf("%+.2f", r), "")
      fmt_p <- function(p) ifelse(is.finite(p), ifelse(p < 0.001, "under 0.001", formatC(p, format = "f", digits = 2)), "")
      role <- c(lead = "Expected main driver", second = "Second stated driver", explore = "Also tried")[links$role]
      tags$table(class = "table table-sm clim-table",
        tags$thead(tags$tr(tags$th("Driver"), tags$th("Role"), tags$th("Lag, years"), tags$th("Pairs"),
                           tags$th("r"), tags$th("Corrected p"))),
        tags$tbody(lapply(seq_len(nrow(links)), function(i) tags$tr(
          tags$td(links$label[i]), tags$td(unname(role[i])), tags$td(links$lag[i]), tags$td(links$n[i]),
          tags$td(if (links$n[i] >= 6) fmt_r(links$r[i]) else ""),
          tags$td(if (links$n[i] >= 6) fmt_p(links$p_adj[i]) else "")))))
    }
    thin <- if (!is.null(f)) f[f$thin, , drop = FALSE] else NULL
    showModal(modalDialog(
      title = HTML(sprintf("This site's climate driver <span class='si-code'>(%s)</span>", htmltools::htmlEscape(s))),
      easyClose = TRUE, size = "l", footer = modalButton("Close"),
      tags$p(tags$b(climate_nbsp(ln$setting))),
      if (!is.null(why_row)) tags$p(tags$b("Why this driver. "), paste0(sub("\\.$", "", why_row$reason), ". "), src),
      if (!is.null(cp)) tagList(
        plotlyOutput("climScatter", height = "320px"),
        tags$p(class = "clim-note",
          if (nrow(cp$m) < 6) sprintf("%d of 6 %s so far.", nrow(cp$m), if (cp$L$lag == 0L) "years" else "year-pairs")   # the card's own words
          else if (cp$L$lag == 1L) "Each point is one survey year, labelled with that year and set against the season the year before. The dashed line is a straight-line fit."
          else "Each point is one survey year, labelled with that year. The dashed line is a straight-line fit."),
        context),
      if (!is.null(tab)) tagList(
        tags$p(class = "clim-note", tags$b("Every driver tried on this card. "),
               "Only the expected main driver can be called supported; the others can say no more than suggestive. ",
               "The corrected p counts all of them."),
        div(class = "clim-table-wrap", tab)),
      if (!is.null(thin) && nrow(thin)) tags$p(class = "clim-note", tags$b("Years left out for thin sampling. "),
        paste0(paste(sprintf("%d (%s)", thin$year, sub("^thin: ", "", thin$note)), collapse = "; "), ".")),
      tags$p(class = "clim-note", tags$b("Where the weather comes from. "),
        HTML(sprintf(paste0("Seasonal rain and temperature are from <a href='%s' target='_blank' rel='noopener'>Daymet v4 R1</a>, ",
          "daily 1 km estimates at the site's coordinates for %d to %d. NEON's own gauge and sensors stay on the monthly ",
          "overlay below; the gauge has gaps that would drop whole seasons."),
          htmltools::htmlEscape(CLIM$meta$doi, attribute = TRUE), CLIM$meta$years[1], CLIM$meta$years[2])))))
  })

  output$siteBio <- renderUI({ req(input$site); b <- site_bio(input$site); if (is.null(b)) return(NULL); div(class="site-bio", bs_icon("info-circle-fill"), span(b)) })
  output$siteCards <- renderUI({
    if (is.null(SITE_INDEX) || !nrow(site_table)) return(NULL)
    div(class="site-cards", lapply(seq_len(nrow(site_table)), function(i){ r <- site_table[i,]
      w <- if (!is.null(SEARCH_SITES)) SEARCH_SITES[SEARCH_SITES$site == r$site, , drop = FALSE] else NULL
      comparison <- if (!is.null(w) && nrow(w) == 1L)
        sprintf("%s · 2017–2024 · %s rarefied species · %s valid counts",
                r$state, w$S_rare, fmt_int(w$T_counts)) else
        sprintf("%s · 2017–2024 comparison unavailable", r$state)
      tags$a(class="site-card", href="#",
        onclick=sprintf("smtLoadStart('%s · loading…');Shiny.setInputValue('pickSite','%s',{priority:'event'});return false;", js_str_text(r$name), r$site),
        div(class="sc-emoji","\U0001F985"),
        div(class="sc-body", div(class="sc-name", tags$b(r$site), sprintf(" · %s", r$name)),
          div(class="sc-meta", comparison))) }))
  })
  shinyjs::hide("mainTabsWrap")

  ingest <- function(b, label, is_demo = FALSE, cache_key = NULL) {
    if (is.null(b) || !all(c("obs","visits","opportunity","points","held","meta") %in% names(b)) ||
        !identical(b$meta$release, NEON_RELEASE) || !identical(as.integer(b$meta$schema_version), 4L)) {
      session$sendCustomMessage("loadDone", list())
      showNotification("This site is not in the validated RELEASE-2026 bundle.", type="error")
      return(invisible())
    }
    # Bundles are immutable per release: a site prepared once in this R process
    # (global.R SITE_PREP_CACHE) is reused for every later visitor and pick.
    hit <- if (!is.null(cache_key)) site_prep_get(cache_key) else NULL
    prepared <- if (!is.null(hit) && identical(hit$bundle, b)) hit$prepared else
      tryCatch(prepare_site_bundle(b), error=function(e) e)
    if (inherits(prepared, "error")) {
      session$sendCustomMessage("loadDone", list())
      showNotification(paste("Site bundle failed scientific validation:", conditionMessage(prepared)), type="error")
      return(invisible())
    }
    if (!is.null(cache_key) && is.null(hit)) site_prep_put(cache_key, b, prepared)
    # Commit the new site only after every validation succeeds; a failed load can
    # never leave observations from one site mixed with effort from another.
    rv$obs <- b$obs; rv$held <- prepared$held; rv$visits <- b$visits; rv$opportunity <- b$opportunity; rv$points <- b$points
    rv$observer_support <- b$meta$observer_support
    rv$nvis <- prepared$nvis; rv$nopp <- prepared$nopp; rv$board <- prepared$board; rv$sb <- prepared$sb
    rv$point_effort <- prepared$point_effort; rv$grids <- prepared$grids; rv$effort_years <- prepared$effort_years
    rv$label <- label; rv$site <- b$meta$site; rv$is_demo <- is_demo; rv$sp <- NULL; rv$grid <- NULL
    yrs <- range(b$opportunity$year[b$opportunity$supported %in% TRUE], na.rm=TRUE)
    rv$ctx <- paste0(b$meta$site, " · ", if (yrs[1]==yrs[2]) yrs[1] else paste0(yrs[1],"–",yrs[2]))
    shinyjs::show("mainTabsWrap"); shinyjs::hide("splash")
    if (nrow(rv$board)) shinyjs::show("spPickerWrap") else shinyjs::hide("spPickerWrap")
    ch <- setNames(rv$board$scientificName, sprintf("%s · %s", rv$board$vernacular, rv$board$scientificName))
    updateSelectizeInput(session, "spSel", choices = c("Pick a species…"="", ch), selected = "", server = TRUE)
    nav_select("tabs", "overview")
    # nav_select() and the update*Input() calls above wait for the end of this
    # flush, but a custom message goes out at once. Sent here, "ready" reached
    # the browser before the switch to Overview and the hero, and a tab chosen
    # in that moment was switched back when the flush landed. So the count-up
    # and the ready message go after the flush (the browser handles messages in
    # order): by "ready", the switch and the hero are applied.
    session$onFlushed(function() {
      session$sendCustomMessage("countUp", list())
      session$sendCustomMessage("loadDone", list())
    }, once = TRUE)
    # Record the loaded site in the URL so back / forward / refresh restore it.
    if (!is_demo && is_release_site_code(rv$site)) updateQueryString(paste0("?site=", rv$site), mode = "replace")
    if (!nrow(rv$board))
      showNotification("Supported surveys are available, but no eligible non-flyover species were detected.", type="message")
    invisible(TRUE)
  }
  load_site <- function(site){ if (!is_release_site_code(site)) { session$sendCustomMessage("loadDone", list()); return() }
    hit <- site_prep_get(site)
    b <- if (!is.null(hit)) hit$bundle else load_site_bundle(site); if (is.null(b)) { session$sendCustomMessage("loadDone", list()); showNotification("That site isn't in the RELEASE-2026 bundle.", type="error"); return() }
    row <- site_table[site_table$site==site,]; ingest(b, sprintf("%s · %s", site, if (nrow(row)) row$name else site), cache_key = site) }
  observeEvent(input$loadBtn, { rv$pendingSite <- NULL; load_site(input$site) })
  # Map dot / browse-list pick. Drive the sidebar selectors so the state + site
  # dropdowns end up reading the picked site, then load. Same state -> set the
  # site dropdown and load directly (the cascade won't re-fire on an unchanged
  # state). Different state -> stash pendingSite and switch stateSel, and the
  # cascade above lists the new state's sites, selects this one, and loads it.
  pick_site <- function(code) {
    # Reject anything outside the release roster before any lookup or file access.
    if (!is_release_site_code(code)) { session$sendCustomMessage("loadDone", list()); return() }
    st <- neon_sites$state[neon_sites$site == code][1]
    if (is.na(st)) { rv$pendingSite <- NULL; load_site(code); return() }
    if (identical(input$stateSel, st)) {
      rv$pendingSite <- NULL
      updateSelectInput(session, "site", choices = bird_sites_in_state(st), selected = code)
      load_site(code)
    } else {
      rv$pendingSite <- code
      updateSelectInput(session, "stateSel", selected = st)
    }
  }
  observeEvent(input$pickSite, {
    removeModal()   # if the pick came from the "About this site" card, close it
    pick_site(input$pickSite)
  })
  # ?site=CODE (written on every load) restores that site on a fresh session,
  # so back / forward / refresh land on the same record. Only a bundled
  # release code is honoured.
  observeEvent(session$clientData$url_search, {
    q <- parseQueryString(session$clientData$url_search %||% "")$site
    if (is_release_site_code(q) && q %in% BUNDLED) {
      row <- site_table[site_table$site == q, ]
      session$sendCustomMessage("smtLoadStart",
        list(label = sprintf("%s · %s", q, if (nrow(row)) row$name else q)))
      pick_site(q)
    }
  }, once = TRUE, ignoreNULL = TRUE)
  # (v2 flow: the LBJ Grassland demo path is gone — users pick a real site on the
  #  map, the Browse-all-sites list, or the by-name select panel. demoBtn/demoBtn2
  #  and their observers were removed with it.)

  # "Change site" (in the hero band) -> back to the picker-map landing.
  observeEvent(input$changeSite, {
    rv$obs <- NULL; rv$visits <- NULL; rv$opportunity <- NULL; rv$points <- NULL; rv$observer_support <- NULL
    rv$board <- NULL; rv$sb <- NULL; rv$nvis <- 0; rv$nopp <- 0; rv$label <- NULL; rv$site <- NULL; rv$sp <- NULL; rv$grid <- NULL
    shinyjs::hide("mainTabsWrap"); shinyjs::hide("spPickerWrap"); shinyjs::show("splash")
    updateQueryString("?", mode = "replace")
    # the picker map was hidden while a site was loaded; nudge it to recompute its
    # size now that it's visible again so it never paints blank/half-width on return
    session$sendCustomMessage("kickMaps", list())
  })

  # ---- site report (hero "report (PDF)" and "report (CSV)" downloads) -------
  # The CSV is a tidy species-row table; the PDF (output$reportPdf, R/report_pdf.R)
  # is a two-page printable summary built from the same loaded bundle.
  # Site/release/support fields repeat explicitly on each species row. A sampled
  # all-zero site emits one typed site_summary row; scientificName is never
  # overloaded with sentinel metadata text.
  output$reportCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_report_%s_%s.csv",
      gsub("[^A-Za-z0-9]+", "-", rv$site %||% "site"), format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      brd <- rv$board; sb <- rv$sb
      if (is.null(brd) || is.null(sb)) { utils::write.csv(data.frame(note = "No site loaded"), file, row.names = FALSE); return() }
      out <- bird_report_export(brd, rv$site, NEON_RELEASE, sb, rv$visits, rv$opportunity)
      utils::write.csv(out, file, row.names = FALSE, na = "")
    },
    contentType = "text/csv")
  output$reportPdf <- downloadHandler(
    filename = function() sprintf("NEON-Birds_report_%s_%s.pdf",
      gsub("[^A-Za-z0-9]+", "-", rv$site %||% "site"), format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      req(!is.null(rv$board), !is.null(rv$sb), is_release_site_code(rv$site))
      render_bird_report_pdf(file, rv$site, neon_sites$name[match(rv$site, neon_sites$site)],
        rv$obs, rv$held, rv$visits, rv$opportunity, rv$points, rv$board, rv$sb)
    },
    contentType = "application/pdf")

  pick_species <- function(sci, navigate=FALSE){ if (is.null(sci)||is.na(sci)||sci=="") return()
    if (is.null(rv$board) || !(sci %in% rv$board$scientificName)) return()
    rv$sp <- sci; if (!identical(input$spSel, sci)) updateSelectizeInput(session, "spSel", selected=sci); if (navigate) nav_select("tabs","species") }
  observeEvent(input$spSel, if (nzchar(input$spSel %||% "")) pick_species(input$spSel, navigate=TRUE), ignoreInit=TRUE)
  observeEvent(input$qcCardRequest, if (nzchar(input$qcCardRequest %||% "")) pick_species(input$qcCardRequest, navigate=TRUE), ignoreInit=TRUE)
  observeEvent(input$surpriseBtn, { req(rv$board, nrow(rv$board) > 0); pick_species(sample(rv$board$scientificName, 1), navigate=TRUE) })
  observeEvent(input$goCommunity, nav_select("tabs","community")); observeEvent(input$goBoard, nav_select("tabs","board"))
  observeEvent(input$goSpecies, { if (is.null(rv$sp) && !is.null(rv$board) && nrow(rv$board)) rv$sp <- rv$board$scientificName[1]; nav_select("tabs","species") })
  observeEvent(input$goMap, nav_select("tabs","map"))
  observeEvent(input$goClimate, nav_select("tabs","climate"))

  # ---- Search the network -------------------------------------------------
  # Filters the bundled SEARCH_INDEX in memory (no fetch). The "Go to site"
  # button in each row reuses the shared pickSite path: it loads that site from
  # its bundle (instant) and lands the user on the Overview, identical to a map
  # dot or browse-list pick.
  go_btn <- function(code, name) {
    if (!grepl("^[A-Z]{4}$", code %||% "")) return("")
    sprintf(
    "<button class='smt-clear-btn search-go' onclick=\"smtLoadStart('%s · loading…');Shiny.setInputValue('pickSite','%s',{priority:'event'});\">Go to this site &rarr;</button>",
    js_attr_text(name), code) }
  # Index columns stay numeric so they sort as numbers; an unavailable value is
  # null in the table data and renders as "n/a".
  search_dt <- function(df, na_cols = character()) {
    defs <- list(list(orderable = FALSE, targets = ncol(df) - 1))
    na_idx <- which(names(df) %in% na_cols) - 1L
    if (length(na_idx)) defs <- c(defs, list(list(targets = na_idx, render = DT::JS(
      "function(data, type) { return (type === 'display' && (data === null || data === '')) ? 'n/a' : data; }"))))
    DT::datatable(df, rownames = FALSE, escape = FALSE,
      selection = "none", class = "compact stripe hover",
      options = list(pageLength = 12, dom = "tip", order = list(), columnDefs = defs))
  }

  # autocomplete: populate server-side from the index (independent of loaded site)
  updateSelectizeInput(session, "searchSp",
    choices = c("Pick a species…" = "", SEARCH_SPECIES_CHOICES), selected = "", server = TRUE)

  # (a) FIND A SPECIES — every site where it was detected
  sp_hits <- reactive({
    if (is.null(SEARCH_TAXA)) return(NULL)
    sci <- input$searchSp %||% ""; if (!nzchar(sci)) return(NULL)
    h <- SEARCH_TAXA[SEARCH_TAXA$scientificName == sci, , drop = FALSE]
    if (!nrow(h)) return(h)
    h[order(-h$detection_index_window), , drop = FALSE]
  })
  output$searchSpCaption <- renderUI({
    if (is.null(SEARCH_TAXA)) return(div(class = "search-empty", "Search index not available."))
    sci <- input$searchSp %||% ""
    if (!nzchar(sci)) return(div(class = "search-empty", bs_icon("arrow-up"), " Pick a species to see where it turns up across the 47 sites."))
    h <- sp_hits()
    if (is.null(h) || !nrow(h)) return(div(class = "search-empty", bs_icon("emoji-frown"), " Not detected at any bundled site."))
    vn <- h$vernacular[1] %||% sci
    tagList(
      div(class = "search-count", sprintf("%d of %d sites", nrow(h), nrow(SEARCH_SITES %||% h))),
    div(class = "search-note", bs_icon("info-circle"),
        sprintf(" %s (%s), using only valid physical counts from 2017–2024. The index is eligible in-window non-flyover birds per valid count. It is not abundance, density, occupancy, breeding status, or a population estimate.%s", vn, sci, read_as_one_search_note(h$site))))
  })
  output$searchSpTable <- DT::renderDT({
    h <- sp_hits(); req(!is.null(h)); if (!nrow(h)) return(NULL)
    yrs <- ifelse(is.finite(h$year_min) & is.finite(h$year_max),
                  ifelse(h$year_min == h$year_max, as.character(h$year_min),
                         paste0(h$year_min, "–", h$year_max)), "n/a")
    df <- data.frame(Site = h$site, Name = h$name %||% h$site, State = h$state %||% "",
                     `Detection index · 2017–2024` = round(h$detection_index_window, 3),
                     `% of valid counts detected` = round(h$detection_frequency_window, 1),
                     `Detection rows` = h$detection_rows_window, Years = yrs,
                     ` ` = mapply(go_btn, h$site, h$name %||% h$site),
                     check.names = FALSE, stringsAsFactors = FALSE)
    search_dt(df, na_cols = "Detection index · 2017–2024")
  })

  # (b) THRESHOLD QUERY
  thresh_hits <- reactive({
    kind <- input$threshKind %||% "wide"
    if (kind == "wide") {
      if (is.null(SEARCH_TAXA)) return(NULL)
      n <- input$threshN %||% 20
      tab <- SEARCH_TAXA[!duplicated(SEARCH_TAXA$scientificName),
                         c("scientificName", "vernacular", "n_sites_window"), drop = FALSE]
      tab <- tab[tab$n_sites_window > n, , drop = FALSE]
      tab[order(-tab$n_sites_window, tab$vernacular), , drop = FALSE]
    } else {
      if (is.null(SEARCH_SITES)) return(NULL)
      x <- input$threshX %||% 100
      s <- SEARCH_SITES[is.finite(SEARCH_SITES$S_rare) & SEARCH_SITES$S_rare > x, , drop = FALSE]
      s[order(-s$S_rare, -s$S_obs, s$site), , drop = FALSE]
    }
  })
  output$searchThreshCaption <- renderUI({
    kind <- input$threshKind %||% "wide"; h <- thresh_hits()
    if (kind == "wide") {
      total <- if (!is.null(SEARCH_TAXA)) length(unique(SEARCH_TAXA$scientificName)) else 0L
      if (is.null(h) || !nrow(h)) return(div(class = "search-empty", bs_icon("emoji-frown"), " No species pass that threshold. Lower the site count."))
      tagList(div(class = "search-count", sprintf("%d of %d species", nrow(h), total)),
        div(class = "search-note", bs_icon("info-circle"),
          sprintf(" Species detected at more than %d of the 47 sites during valid physical counts in 2017–2024. Flyovers are excluded; a missing detection is not an absence-confirmed site.", input$threshN %||% 20)))
    } else {
      total <- if (!is.null(SEARCH_SITES)) nrow(SEARCH_SITES) else 0L
      if (is.null(h) || !nrow(h)) return(div(class = "search-empty", bs_icon("emoji-frown"), " No sites pass that threshold. Lower the richness cutoff."))
      tagList(div(class = "search-count", sprintf("%d of %d sites", nrow(h), total)),
        div(class = "search-note", bs_icon("info-circle"),
          sprintf(" Sites with 2017–2024 richness rarefied above %d species at the common support of %s valid counts. Rarefaction standardizes count-sample size only; completeness and detectability can still differ.%s", input$threshX %||% 100, if (nrow(h)) h$t_used[[1]] else "n/a", read_as_one_search_note(h$site))))
    }
  })
  output$searchThreshTable <- DT::renderDT({
    kind <- input$threshKind %||% "wide"; h <- thresh_hits(); req(!is.null(h)); if (!nrow(h)) return(NULL)
    if (kind == "wide") {
      df <- data.frame(Species = h$vernacular, `Scientific name` = h$scientificName,
                       `Sites · 2017–2024` = h$n_sites_window,
                       check.names = FALSE, stringsAsFactors = FALSE)
      return(DT::datatable(df, rownames = FALSE, selection = "none",
        class = "compact stripe hover", options = list(pageLength = 12, dom = "tip")))
    }
    df <- data.frame(Site = h$site, Name = h$name %||% h$site, State = h$state %||% "",
                     `Rarefied species` = h$S_rare, `Observed species` = h$S_obs,
                     `Valid counts` = h$T_counts, Points = h$n_points_window,
                     `Birds/count` = round(h$birds_per_count_window, 2),
                     Coverage = ifelse(is.finite(h$coverage), paste0(round(100 * h$coverage), "%"), "n/a"),
                     Top = ifelse(is.na(h$top_species_window), "unavailable", h$top_species_window),
                     ` ` = mapply(go_btn, h$site, h$name %||% h$site),
                     check.names = FALSE, stringsAsFactors = FALSE)
    search_dt(df, na_cols = "Birds/count")
  })

  # ---- hero ----
  output$heroStats <- renderUI({
    sb <- rv$sb; if (is.null(sb)) return(NULL)
    # The species total grows with effort, so its tile names the years and the
    # valid counts behind it (effort audit, 2026-12-04).
    ey <- rv$effort_years
    counted <- if (!is.null(ey)) ey$year[ey$valid_counts > 0L] else integer()
    species_label <- if (length(counted))
      sprintf("species detected, %s, %s valid counts",
              if (min(counted) == max(counted)) as.character(min(counted)) else
                sprintf("%d to %d", min(counted), max(counted)), fmt_int(rv$nvis)) else "species detected"
    # The count-up animation reads a missing value as 0, so an unavailable value
    # (PUUM's birds per count) renders as static "n/a" instead.
    hero <- function(v,l,suf="",icon,tone,info=NULL) div(class=paste0("hero-stat hero-",tone),
      div(class="hs-icon", bs_icon(icon)),
      div(if (length(v) == 1L && is.finite(suppressWarnings(as.numeric(v))))
            div(class="hs-v count-up", `data-target`=v, `data-suffix`=suf, "0") else
            div(class="hs-v hs-v-na", "n/a"),
          div(class="hs-l", l, if (!is.null(info)) info)))
    div(class="hero-band",
      div(class="hero-title", bs_icon("broadcast"), tags$h1(class="hero-title-h", rv$label),
        actionLink("changeSite", tagList(bs_icon("arrow-left-circle"), " change site"), class = "hero-change"),
        downloadLink("reportPdf", tagList(bs_icon("file-earmark-pdf"), " report (PDF)"), class = "hero-report"),
        downloadLink("reportCsv", tagList(bs_icon("file-earmark-arrow-down"), " report (CSV)"), class = "hero-report"),
        actionLink("howSampledHero", tagList(bs_icon("calendar3"), " how this site was sampled"), class = "hero-report")),
      div(class="hero-grid",
        hero(sb$n_species, species_label, icon="feather", tone="navy",
          info=info_pop("Species", p("The number of different eligible bird species ", tags$b("detected"), " here across supported point counts. 'Detected' matters: a species can be present and still be missed, so observed richness is not a complete inventory."),
            p("More years and counts find more species, so this total does not compare sites; the cross-site view rarefies richness to equal counts."))),
        hero(sb$n_points, "count points", icon="geo", tone="pine",
          info=info_pop("Count points", p("The fixed spots where an observer stands and records every bird detected by sight or sound in a ", tags$b("6-minute count", .noWS = "outside"), ". NEON returns to the same points each breeding season."))),
        hero(sb$birds_per_count, "birds / count", icon="soundwave", tone="gold",
          info=info_pop("Birds per count", p("Average birds tallied in one 6-minute count, a ", tags$b("detection index, not a population", .noWS = "outside"), ". Loud, conspicuous species inflate it; quiet, skulking ones are undercounted, so it can't be compared between species as abundance."),
            p(tags$b("Flyovers are excluded operationally."), paste0(" A detection method containing ‘flyover’ means a bird was recorded passing overhead; those rows do not enter this on-point community detection index",
              if (!is.null(sb$flyover_birds) && sb$flyover_birds > 0) sprintf(", %s flyover bird%s retained in the audit here", fmt_int(sb$flyover_birds), if (sb$flyover_birds == 1) "" else "s") else "", ".")),
            if ((sb$n_detections_without_count %||% 0L) > 0L)
              p(tags$b("Unavailable here."), sprintf(" %s eligible detections have no recorded cluster size, so the number of birds in them is unknown and is not counted as zero. They still count toward species, detection frequency, and Chao2.", fmt_int(sb$n_detections_without_count))),
            if (!is.null(read_as_one_caveat(sb))) p(class = "pop-caveat", read_as_one_caveat(sb)))),
        hero(sb$n_visits, "point-counts run", icon="clipboard-check", tone="terra",
          info=info_pop("Point-counts run", p("The total number of ", tags$b("6-minute counts", .noWS = "outside"), " performed here. A point counted twice in one year counts as two. This is the effort behind the ", tags$b("birds / count", .noWS = "outside"), " average.")))))
  })

  # ---- Overview ----
  output$topBar <- renderPlotly({
    brd <- rv$board; req(!is.null(brd))
    if (!nrow(brd)) return(note_plot("Supported counts, zero eligible in-window non-flyover detections"))
    n_unranked <- sum(!is.finite(brd$index))
    brd <- brd[is.finite(brd$index), , drop = FALSE]
    if (!nrow(brd)) return(note_plot("Birds per count is unavailable here: eligible detections have no recorded cluster size"))
    brd <- head(brd[order(-brd$index),], 18)
    brd$lab <- factor(brd$vernacular, levels = rev(brd$vernacular))
    # Colour each bar by its canonical first-detection method, but draw one trace
    # PER method so the chart carries a LEGEND (the bar colour is meaningless without
    # one). canon_method collapses compound NEON methods to a display channel.
    brd$cmeth <- canon_method(brd$method)
    meth_lab <- c(singing="singing", calling="calling", visual="visual", drumming="drumming",
                  flyover="flyover", other="other", unknown="unknown")
    ord_m <- intersect(c("singing","calling","visual","drumming","flyover","other","unknown"), unique(brd$cmeth))
    p <- plot_ly()
    for (mm in ord_m) { sub <- brd[brd$cmeth == mm, ]
      p <- p %>% add_trace(data=sub, x=~index, y=~lab, type="bar", orientation="h",
        name = unname(meth_lab[mm]) %||% mm, marker=list(color=method_col(mm)),
        text=~paste0(method), hovertemplate="%{y}<br>%{x:.2f} birds/count · %{text}<extra></extra>") }
    scope <- sprintf("at <b>%s</b> · this site only", rv$site %||% "this site")
    unranked <- if (n_unranked > 0L) sprintf("%d species without a recorded cluster size not ranked", n_unranked) else ""
    note_col <- if (is_dark()) "#b3a692" else "#7a6f5d"
    # On a phone the 170 px name margin left the bars about 100 px wide, so plotly
    # stood the x ticks on end and cut off the axis title and the scope note. A
    # narrow chart gets a smaller name margin and font, flat ticks, the measure's
    # name in the note above the bars, and no in-bar method labels (the legend and
    # the hover still name the method).
    narrow <- isTRUE((chart_width("topBar") %||% 1000) < 520)
    if (narrow) return(p %>% plotly::style(textposition = "none") %>% plotly_theme() %>% plotly::layout(
        barmode="stack", showlegend=TRUE,
        legend=list(orientation="h", x=0, y=-0.17, yanchor="top", title=list(text="first detected by")),
        xaxis=list(title=list(text="birds / point-count", font=list(size=11)), tickangle=0, nticks=4),
        yaxis=list(title="", tickfont=list(size=10.5)), margin=list(l=118, r=12, t=58, b=96),
        annotations=list(list(text=paste0("Detection index<br>", scope, if (nzchar(unranked)) paste0("<br>", sub(" cluster", "<br>cluster", unranked)) else ""),
          x=1, y=1, xref="paper", yref="paper", yanchor="bottom", showarrow=FALSE, xanchor="right", align="right",
          font=list(color=note_col, size=10.5)))))
    p %>% plotly_theme() %>% plotly::layout(barmode="stack", showlegend=TRUE,
        legend=list(orientation="h", x=0, y=-0.16, title=list(text="first detected by")),
        xaxis=list(title="Detection index (birds / point-count)"), yaxis=list(title=""), margin=list(l=170, t=34, b=58),
        annotations=list(list(text=paste0(scope, if (nzchar(unranked)) paste0(" · ", unranked) else ""),
          x=0, y=1.07, xref="paper", yref="paper", showarrow=FALSE, xanchor="left", font=list(color=note_col, size=11))))
  })
  output$overviewInsight <- renderUI({
    brd <- rv$board; req(!is.null(brd))
    if (!nrow(brd)) return(insight_banner("clipboard-check", tone="gold",
      HTML(sprintf("NEON completed <b>%s</b> valid point-counts across <b>%s</b> supported point-years here, with <b>zero eligible non-flyover species detections</b>. That is a supported zero record, not missing survey effort and not proof that birds were absent.", fmt_int(rv$nvis), fmt_int(rv$nopp)))))
    freq <- brd[which.max(brd$detection_frequency),]
    n_without <- sum(brd$detections_without_count %||% 0L, na.rm = TRUE)
    if (n_without > 0L || !all(is.finite(brd$index)))
      return(insight_banner("soundwave", tone="navy", HTML(sprintf("<b>%s</b> appears on the largest share of valid six-minute counts (%.0f%%). The site has <span class='ci-hero'>%d</span> detected species. Birds per count is unavailable here: <b>%s</b> eligible detections have no recorded cluster size, so the number of birds in them is unknown. Every detection still counts toward species and detection frequency.",
        esc_html(freq$vernacular %||% freq$scientificName), freq$detection_frequency, nrow(brd), fmt_int(n_without)))))
    top <- brd[which.max(brd$index),]
    caveat <- read_as_one_caveat()
    insight_banner("soundwave", tone="navy", HTML(sprintf("<b>%s</b> has the highest detection index here (%.2f birds per count); <b>%s</b> appears on the largest share of valid six-minute counts (%.0f%%). The site has <span class='ci-hero'>%d</span> detected species.%s",
      esc_html(top$vernacular %||% top$scientificName), top$index, esc_html(freq$vernacular %||% freq$scientificName), freq$detection_frequency, nrow(brd),
      if (is.null(caveat)) "" else paste0(" ", esc_html(caveat)))))
  })
  output$siteInsights <- renderUI({
    brd <- rv$board; req(!is.null(brd)); ch <- site_chao2()
    yrs <- range(rv$opportunity$year[rv$opportunity$supported %in% TRUE], na.rm=TRUE)
    yr_lab <- if (yrs[1]==yrs[2]) as.character(yrs[1]) else sprintf("%d–%d", yrs[1], yrs[2])
    if (!nrow(brd)) return(tags$ul(class="insight-list",
      tags$li(HTML(sprintf("Over <b>%s</b>, NEON ran <b>%s</b> valid six-minute counts across <b>%s</b> supported point-years.", yr_lab, fmt_int(rv$nvis), fmt_int(rv$nopp)))),
      tags$li(HTML("Those supported opportunities contained <b>zero eligible non-flyover species detections</b>. The scientific value is zero for this sampled record; unsurveyed opportunities remain unavailable rather than zero.")),
      tags$li(HTML("No detection index, observer-distance profile, or Chao2 point estimate is inferred from an empty detection record."))))
    freq <- brd[which.max(brd$detection_frequency),]
    nm <- function(r) esc_html(r$vernacular %||% r$scientificName)
    eligible <- eligible_breeding_detections(rv$obs)
    sing_share <- round(100 * mean(eligible$method_singing %in% TRUE, na.rm=TRUE))
    n_without <- sum(brd$detections_without_count %||% 0L, na.rm = TRUE)
    pts <- if (n_without > 0L || !all(is.finite(brd$index))) c(
      sprintf("Over <b>%s</b>, NEON ran <b>%s</b> valid six-minute point-counts at <b>%d</b> points here. Those counts produced <b>%s</b> eligible in-window non-flyover detections of <b>%d</b> species.",
        yr_lab, fmt_int(rv$nvis), sum(rv$points$n_visits > 0), fmt_int(sum(brd$detections)), nrow(brd)),
      sprintf("<b>%s</b> of those detections have no recorded cluster size, so bird totals and birds per count are unavailable here; a missing count is not read as zero birds. Species, detection frequency, and Chao2 use every detection. The <b>%s</b> was detected on <b>%.0f%%</b> of valid six-minute counts.",
        fmt_int(n_without), nm(freq), freq$detection_frequency)) else {
      top <- brd[which.max(brd$index),]
      c(sprintf("Over <b>%s</b>, NEON ran <b>%s</b> valid six-minute point-counts at <b>%d</b> points here. Those counts produced <b>%s</b> eligible in-window non-flyover birds across <b>%d</b> detected species.",
          yr_lab, fmt_int(rv$nvis), sum(rv$points$n_visits > 0), fmt_int(sum(brd$index_birds)), nrow(brd)),
        sprintf("The highest detection index belongs to the <b>%s</b> (<i>%s</i>), about <b>%.2f</b> birds per count; the <b>%s</b> was detected on <b>%.0f%%</b> of valid six-minute counts.",
          nm(top), esc_html(top$scientificName), top$index, nm(freq), freq$detection_frequency))
    }
    if (is.finite(sing_share)) pts <- c(pts, sprintf("<b>%d%%</b> of eligible detections included <i>singing</i> as a recorded detection channel; other records included calling or visual channels. This method mix does not establish territory or breeding status.", sing_share))
    caveat <- read_as_one_caveat()
    if (!is.null(caveat)) pts <- c(pts, esc_html(caveat))
    if (!is.null(ch)) {
      cov <- site_cov()
      richness <- if (ch$unstable && is.finite(cov))
        sprintf("Observers detected <b>%d</b> species, and estimated incidence <b>coverage is %.0f%%</b> (the share of incidence probability represented by detected species). The Chao2 point does not lead here because %s, so read the measured support and uncertainty rather than a single projected number.", ch$S_obs, round(100 * cov), esc_html(ch$suppressed_reason))
      else
        sprintf("Observers detected <b>%d</b> species; bias-corrected <b>Chao2</b> across %s valid six-minute counts estimates <b>%.0f</b>, with its uncertainty shown in Community. Counts are repeated protocol samples, not independent places, and can miss secretive, nocturnal, and rare birds.", ch$S_obs, fmt_int(ch$m), ch$chao2)
      pts <- c(pts, paste(richness, esc_html(richness_minimum_text())))
    }
    pts <- c(pts, "Remember: birds per count is a <b>detection index</b>, not a census. A loud species and a quiet one at equal density give unequal counts. Open a species profile for its descriptive distance signature and full support audit.")
    tags$ul(class="insight-list", lapply(pts, function(t) tags$li(HTML(t))))
  })

  # ---- Community ----
  output$accumPlot <- renderPlotly({
    ac <- site_accum(); if (is.null(ac)) return(note_plot("Not enough valid six-minute counts for an accumulation curve"))
    plot_ly(ac, x=~counts, y=~richness, type="scatter", mode="lines", line=list(color=DDL$rust, width=3),
      fill="tozeroy", fillcolor="rgba(193,80,46,0.08)",
      hovertemplate="%{x} valid counts<br>%{y:.0f} species<extra></extra>") %>%
      plotly_theme(legend=FALSE) %>% plotly::layout(xaxis=list(title="Valid six-minute counts"), yaxis=list(title="Species detected"))
  })
  output$accumInsight <- renderUI({
    ac <- site_accum(); req(!is.null(ac))
    # wren's verdict: the final slope is Q1/T species per valid count, from the
    # same Chao2 incidence record as the Community panel.
    ch <- site_chao2()
    verdict <- if (!is.null(ch) && ch$S_obs > 0L) bird_accumulation_verdict(ch$Q1, ch$m) else NULL
    shape <- if (is.null(verdict)) "" else verdict$text
    insight_banner("graph-up", tone="pine", HTML(sprintf("By <b>%d</b> valid six-minute counts, <span class='ci-hero'>%.0f</span> species had been detected. %s This describes only the sampled curve, not what future counts would find.",
      ac$counts[nrow(ac)], ac$richness[nrow(ac)], shape)))
  })
  output$chaoBanner <- renderUI({
    ch <- site_chao2(); req(!is.null(ch))
    if (ch$S_obs == 0L) return(insight_banner("calculator", tone="gold", HTML(sprintf(
      "Across <b>%d valid six-minute counts</b>, no eligible non-flyover species were detected. Chao2 is <b>not estimable</b> from an all-zero incidence record; this is supported sampling evidence, not proof of ecological absence.", ch$m))))
    cov <- site_cov()
    ci_clause <- if (is.finite(ch$ci_lo) && is.finite(ch$ci_hi))
      sprintf("95%% CI %.0f–%.0f species; asymmetric log-normal interval", ch$ci_lo, ch$ci_hi) else
      "interval unavailable (insufficient singleton signal)"
    # Chao2 estimate and, when singleton support exists, its analytic 95% CI.
    chao_pop <- info_pop("Chao2 estimate",
      p(tags$b("Bias-corrected Chao2"), " estimates ", tags$b(sprintf("%.0f", ch$chao2)), " species from valid-count incidence (", tags$b(ci_clause, .noWS = "outside"), "). This is an extrapolation, not a census of species at the site."),
      if (ch$unstable) p(class="pop-caveat", bsicons::bs_icon("exclamation-triangle"),
        sprintf(" The point estimate does not lead because %s (Q1 = %d, Q2 = %d). Read the interval, coverage, and support rather than the single point estimate.", ch$suppressed_reason, ch$Q1, ch$Q2)),
      p(class="pop-caveat", richness_minimum_text()))
    if (ch$unstable && is.finite(cov)) {
      # lead with the honest completeness story; the volatile point estimate hides behind the click
      insight_banner("calculator", tone="gold", HTML(sprintf("Detected <b>%d</b> species across %d valid six-minute counts. Estimated incidence <b>coverage is %.0f%%</b> (the share of incidence probability represented by detected species). The Chao2 estimate does not lead here because %s. ", ch$S_obs, ch$m, round(100 * cov), esc_html(ch$suppressed_reason))), chao_pop)
    } else {
      insight_banner("calculator", tone="gold", HTML(sprintf("Detected <b>%d</b> species across %d valid six-minute counts. Bias-corrected <b>Chao2</b> estimates <span class='ci-hero'>%.0f</span> species from that incidence record (%s).",
        ch$S_obs, ch$m, ch$chao2, ci_clause)), chao_pop)
    }
  })

  # ---- Bird Board (flagship) ----
  output$birdBoard <- renderPlotly({
    brd <- rv$board; req(!is.null(brd))
    if (!nrow(brd)) return(note_plot("No eligible species to place on the Bird Board"))
    n_unplaced <- sum(!is.finite(brd$index))
    brd <- brd[is.finite(brd$index), , drop = FALSE]
    if (!nrow(brd)) return(note_plot(sprintf("Birds per count is unavailable for all %d species here: their detections have no recorded cluster size", n_unplaced)))
    brd$reliable <- brd$detections >= 3
    brd$col <- method_col(brd$method); brd$col[!brd$reliable] <- "rgba(138,129,117,0.35)"   # faded ink, parchment-friendly
    brd$tip <- paste0("<span class='smt-pin-emoji'>\U0001F426</span> <b>", esc_html(brd$vernacular %||% brd$scientificName), "</b><br/>",
      "<em>", esc_html(brd$scientificName), "</em><br/>",
      "<span class='smt-pin-stats'>", brd$index, " birds/count · ", brd$detection_frequency, "% of valid counts<br/>",
      brd$detections, " detections · mostly ", esc_html(brd$method %||% "n/a"), "</span>",
      ifelse(brd$reliable, "", "<br/><span class='smt-pin-rar' style='color:#ffd9a7'>⚠ few detections</span>"),
      "<br/><span class='smt-open' role='button' tabindex='0' data-tag='", htmltools::htmlEscape(brd$scientificName, attribute = TRUE), "'>\U0001F985 Open species profile &rarr;</span>",
      "<br/><em class='smt-pin-hint'>Tap the dot to pin this card</em>")
    qcol <- if (is_dark()) "#9a8f7c" else "#b3a892"; muted <- if (is_dark()) "#b3a692" else "#7a6f5d"
    p <- plot_ly()
    # one trace per detection method so the legend reads
    for (m in unique(brd$method)) { sub <- brd[brd$method %in% m, ]
      # redundant non-colour channel: each method also gets a distinct marker SYMBOL
      # (●▲■◆) so the board is legible without relying on hue (CVD-safe). The symbol is
      # constant per method, so the plotly legend swatch shows symbol + colour paired.
      p <- p %>% add_trace(data=sub, x=~detection_frequency, y=~index, type="scatter", mode="markers",
        name=sprintf("%s %s", method_glyph(m), m %||% "n/a"),
        customdata=~tip, marker=list(color=sub$col, symbol=method_sym(m), size=11, opacity=0.82, line=list(color="#fff", width=0.5)),
        text=~paste0(vernacular %||% scientificName), hovertemplate="%{text}<br>%{x}% of valid counts · %{y:.2f}/count<extra></extra>") }
    mx <- stats::median(brd$detection_frequency); my <- stats::median(brd$index[brd$reliable])
    xr <- range(brd$detection_frequency); yr <- range(brd$index); px <- diff(xr)*0.02; py <- diff(yr)*0.02
    qlab <- function(x,y,t,xa,ya) list(text=t, x=x, y=y, xref="x", yref="y", showarrow=FALSE, xanchor=xa, yanchor=ya, font=list(color=qcol, size=10.5))
    ann <- list(list(text=sprintf("at <b>%s</b> · each dot is a species · valid-count detection frequency × detection index%s", rv$site %||% "this site",
        if (n_unplaced > 0L) sprintf(" · %d species without a recorded cluster size not placed", n_unplaced) else ""), x=0, y=1.07, xref="paper", yref="paper", showarrow=FALSE, xanchor="left", font=list(color=muted, size=11)),
      qlab(xr[2]-px, yr[2]-py, "FREQUENTLY DETECTED \U0001F3C6", "right", "top"),
      qlab(xr[1]+px, yr[2]-py, "HIGH INDEX · LOW DETECTION FREQUENCY", "left", "top"),
      qlab(xr[2]-px, yr[1]+py, "HIGH DETECTION FREQUENCY · LOW INDEX", "right", "bottom"),
      qlab(xr[1]+px, yr[1]+py, "SELDOM DETECTED", "left", "bottom"))
    if (!is.null(rv$sp)) { ir <- brd[brd$scientificName == rv$sp, ]
      if (nrow(ir)==1) p <- p %>% add_trace(x=ir$detection_frequency, y=ir$index, type="scatter", mode="markers", name="★ viewing", customdata=ir$tip, showlegend=TRUE,
        marker=list(symbol="diamond", size=18, color="#e8a317", line=list(color="#fff", width=1.6)), hovertemplate=paste0("viewing ", ir$vernacular %||% ir$scientificName, "<extra></extra>")) }
    p %>% plotly_theme() %>% plotly::layout(xaxis=list(title="Detection frequency (% of valid six-minute counts)"), yaxis=list(title="Detection index (birds / valid point-count)", rangemode="tozero"),
      shapes=list(list(type="line", xref="x", yref="paper", x0=mx, x1=mx, y0=0, y1=1, line=list(color=qcol, dash="dot", width=1)),
                  list(type="line", xref="paper", yref="y", x0=0, x1=1, y0=my, y1=my, line=list(color=qcol, dash="dot", width=1))),
      annotations=ann, hovermode="closest")
  })
  output$spCardSlot <- renderUI({
    if (!is.null(rv$board) && !nrow(rv$board)) return(div(class="qc-empty",
      div(class="qc-empty-icon", "\U0001F4CB"), h4("Supported counts, no eligible species detections"),
      p("There is no species card to open for this sampled record. This is a supported zero, not missing effort.")))
    if (is.null(rv$sp)) return(div(class="qc-empty", div(class="qc-empty-icon","\U0001F426"), h4("Tap a species to see its card"),
      p("Tap a dot above and choose “Open species profile”, or pick one in “Open a species profile” at the top.")))
    r <- rv$board[rv$board$scientificName == rv$sp,]; if (!nrow(r)) return(NULL)
    div(class="lab-sel", span(class="ls-emoji","\U0001F985"),
      div(class="ls-body", div(class="ls-id", tags$b(r$vernacular %||% r$scientificName), sprintf(" · %s birds/count · %.0f%% of valid counts", fmt_index(r$index), r$detection_frequency)),
        div(class="ls-dom", em(r$scientificName))),
      actionButton("goSpFromCard", tagList(bs_icon("arrows-fullscreen"), " Open full profile"), class="btn-outline-dark btn-sm"))
  })
  observeEvent(input$goSpFromCard, nav_select("tabs","species"))

  # ---- Species Profile (downloadable card) ----
  output$decayPlot <- renderPlotly({
    sci <- rv$sp; req(sci)
    dd <- distance_decay(rv$obs, sci, rv$opportunity, rv$visits, rv$nvis)
    if (is.null(dd)) return(note_plot("At least 8 usable distances and complete visit effort are required"))
    bar_col <- method_col((rv$board$method[rv$board$scientificName == sci])[1] %||% "other")  # match its Bird Board dot
    narrow <- isTRUE((chart_width("decayPlot") %||% 1000) < 520)
    plot_ly(dd, x=~band, y=~relative_rate, type="bar", marker=list(color=bar_col),
            customdata=~n, hovertemplate="%{x} m<br>relative rate %{y:.4f} · %{customdata} detections<extra></extra>") %>%
      plotly_theme(legend=FALSE) %>% plotly::layout(
        # The one-line y title ran past both ends of this short chart and was cut;
        # on a phone the x title and the band labels did the same sideways.
        xaxis=if (narrow) list(title=list(text="Observer-estimated distance<br>band (0–200 m)", font=list(size=11)),
                               tickangle=-40, tickfont=list(size=10))
              else list(title="Observer-estimated distance band (0–200 m)"),
        yaxis=list(title=list(text="Relative rate<br>(area- and effort-<br>standardized)", font=list(size=if (narrow) 10 else 11))),
        margin=if (narrow) list(l=70,r=8,t=10,b=86) else list(l=84,r=10,t=10,b=40))
  })
  # data-quality flags for the viewed species (recomputed per species; cheap)
  qc <- reactive({ req(rv$sp); bird_qc(rv$obs, rv$sp, rv$points, rv$point_effort) })
  qc_icon <- function(level) switch(level, high = "exclamation-octagon-fill", warn = "exclamation-triangle-fill", info = "info-circle-fill", "check-circle-fill")

  output$speciesProfile <- renderUI({
    if (!is.null(rv$board) && !nrow(rv$board)) return(div(class="qc-empty",
      div(class="qc-empty-icon", "\U0001F4CB"), h4("No eligible species profile for this sampled record"),
      p("Valid point-counts were completed, but no eligible non-flyover species were detected. Annual and community views retain that zero without inventing a species-level profile.")))
    if (is.null(rv$sp)) return(div(class="qc-empty", div(class="qc-empty-icon","\U0001F426"), h4("Pick a species to open its profile"),
      p("Pick one in “Open a species profile” above, or open one from the Bird Board.")))
    r <- rv$board[rv$board$scientificName == rv$sp,]; req(nrow(r)==1)
    my <- detection_by_year(rv$obs, rv$sp, rv$opportunity); mm <- method_mix(rv$obs, rv$sp)
    dist_rows <- eligible_breeding_detections(rv$obs)
    dist_rows <- dist_rows[dist_rows$communityScientificName == rv$sp, , drop = FALSE]
    dist_finite <- dist_rows$distance_state == "observed" & is.finite(dist_rows$observerDistance)
    dist_used <- sum(dist_finite & dist_rows$observerDistance >= 0 & dist_rows$observerDistance <= 200)
    dist_outside <- sum(dist_finite & (dist_rows$observerDistance < 0 | dist_rows$observerDistance > 200))
    dist_unavailable <- sum(!dist_finite)
    tile <- function(v,l) div(class="qc-tile", div(class="qc-tile-v", v), div(class="qc-tile-l", l))
    qf <- qc()$flags
    qc_block <- tagList(
      div(class="qc-section-h", bs_icon("clipboard-check"), " Data-quality review flags ",
        tags$span(class="qcf-sub","· verify, not errors")),
      if (length(qf)) tagList(
        div(class="qc-flags", lapply(qf, function(f) div(
          class = paste0("qc-flag qc-flag-", f$level, " qc-flag-click"), role = "button", tabindex = "0",
          onclick = sprintf("Shiny.setInputValue('birdQcInspect','%s',{priority:'event'})", f$key),
          bs_icon(qc_icon(f$level)),
          div(class="qcf-body",
            div(class="qcf-title", f$title, tags$span(class="qcf-n", f$n)),
            div(class="qcf-detail", f$detail)),
          tags$span(class="qcf-go", bs_icon("chevron-right"))))))
      else div(class="qc-flag qc-flag-ok", bs_icon("check-circle-fill"),
        div(class="qcf-body", div(class="qcf-title","No data-quality flags for this species"),
          div(class="qcf-detail","Distances, flock sizes, names, and point effort all look consistent, nothing to verify."))))
    body <- div(id="qcCardNode", class="qc-card", `data-short`=gsub("[^A-Za-z]","",substr(r$vernacular %||% r$scientificName,1,20)),
      div(class="qc-head", span(class="qc-emoji","\U0001F985"),
        div(div(class="qc-id", r$vernacular %||% r$scientificName), div(class="qc-sci", em(r$scientificName))),
        div(class="qc-head-badges", glow_badge(paste0(r$detections, " detections"), DDL$sky),
            glow_badge(r$method, method_col(r$method)))),
      div(class="qc-tiles",
        tile(if (is.finite(r$index)) r$index else "n/a", "birds/count"), tile(paste0(r$detection_frequency,"%"), "valid counts detected"),
        tile(r$n_points, "points"), tile(r$n_grids, "grids"),
        tile(dist_used, "finite distances used · 0–200 m"),
        tile(dist_outside, "finite distances outside 0–200 m"),
        tile(ifelse(r$observer_support_complete, r$n_observers, paste0(r$n_observers, "*")),
             if (identical(suppressWarnings(as.integer(r$n_observers)), 1L)) "observer represented" else "observers represented"),
        tile(paste0(r$distance_usable_pct, "%"), "usable distances")),
      if (!isTRUE(r$observer_support_complete))
        p(class="qc-cap-note", bs_icon("info-circle"),
          " * Observer support is incomplete for one or more valid visits; the count is a documented minimum."),
      div(class="qc-section-h", bs_icon("reception-4"), " Relative detection signature by distance"),
      plotlyOutput("decayPlot", height="210px"),
      p(class="qc-cap-note", bs_icon("info-circle"), sprintf(
        " The distance signature uses %s finite recorded distance%s within the fixed 0–200 m display window; %s finite distance%s fell outside that window and %s detection%s had unavailable distance. At least eight in-window distances are required to draw the bars.",
        fmt_int(dist_used), if (dist_used == 1) "" else "s",
        fmt_int(dist_outside), if (dist_outside == 1) "" else "s",
        fmt_int(dist_unavailable), if (dist_unavailable == 1) "" else "s")),
      div(class="qc-section-h", bs_icon("soundwave"), " Recorded detection methods"),
      if (!is.null(mm) && nrow(mm)) div(class="qc-cap-scroll", tags$table(class="inspect-tbl",
        tags$thead(tags$tr(tags$th("Raw method"), tags$th("Detections"), tags$th("Components"))),
        tags$tbody(lapply(seq_len(nrow(mm)), function(i) {
          components <- c("singing"[mm$method_singing[i]], "calling"[mm$method_calling[i]],
                          "visual"[mm$method_visual[i]], "drumming"[mm$method_drumming[i]])
          tags$tr(tags$td(ifelse(is.na(mm$detectionMethod[i]) || !nzchar(mm$detectionMethod[i]), "unknown", mm$detectionMethod[i])),
                  tags$td(mm$n[i]), tags$td(if (length(components)) paste(components, collapse=", ") else "other/unknown"))
        })))) else p(class="qc-cap-note", "No recorded method support."),
      div(class="qc-section-h", bs_icon("calendar3"), " Supported annual detections"),
      p(class="qc-cap-note", "Birds per count divides the species' birds by every valid six-minute count that year, including counts with no detection. ",
        actionLink("howSampledSpecies", "How this site was sampled")),
      if (!is.null(my) && nrow(my)) {
        ey <- rv$effort_years
        thin_yr <- if (!is.null(ey)) ey$year[ey$thin] else integer()
        med <- if (!is.null(ey)) attr(ey, "median_valid_counts") else NA
        div(class="qc-cap-scroll", tags$table(class="inspect-tbl",
        tags$thead(tags$tr(tags$th("Year"), tags$th("Birds"), tags$th("Birds/count"), tags$th("Valid counts"), tags$th("Supported point-years"))),
        tags$tbody(lapply(seq_len(nrow(my)), function(i) {
          thin <- my$year[i] %in% thin_yr
          tags$tr(
          style = if (thin) "color:var(--muted)" else NULL,
          title = if (thin) sprintf("Thin year: %s valid counts, under half this site's median of %s",
                                    fmt_int(my$n_valid_visits[i]), format(med, trim = TRUE)) else NULL,
          tags$td(my$year[i], if (thin) " (thin)"), tags$td(if (is.na(my$birds[i])) "n/a" else my$birds[i]), tags$td(fmt_index(my$birds_per_count[i])),
          tags$td(my$n_valid_visits[i]), tags$td(my$n_supported_point_years[i])) })))) } else p(class="qc-cap-note","n/a"),
      qc_block,
      p(class="qc-cap-note", style="margin-top:8px", bs_icon("info-circle"),
        " Birds per count is a detection index, not a population. Distance bars divide detections by annulus area and all valid visits to show a relative observation signature. They are not density, a fitted detection function, or proof of a true detectability curve."))
    div(div(class="plot-profile-wrap", body), div(class="qc-toolbar",
      tags$button(class="smt-snap-btn", type="button", onclick="smtSaveQcCard()", bsicons::bs_icon("download"), " Save species card (PNG)"),
      downloadButton("spCsv", "Download detections (CSV)", class="smt-clear-btn"),
      if (length(qf)) downloadButton("qcReportCsv", "Download QC report (CSV)", class="smt-clear-btn"),
      downloadButton("codebookCsv", "Download column codebook (CSV)", class="smt-clear-btn")),
      uiOutput("birdQcInspector"))
  })

  # clickable QC inspector: lists the exact offending detections for the tapped flag
  output$birdQcInspector <- renderUI({
    key <- input$birdQcInspect; q <- qc(); req(!is.null(key), key %in% names(q$sets))
    st <- q$sets[[key]]; req(!is.null(st), nrow(st))
    f <- Filter(function(x) x$key == key, q$flags)[[1]]
    show <- intersect(c("vernacularName","plotID","pointkey","year","bout","pointCountMinute",
                        "point_count_minute_state","observerDistance","detectionMethod","clusterSize"), names(st))
    head_n <- min(nrow(st), 200L); sv <- st[seq_len(head_n), show, drop=FALSE]
    div(class="qc-inspector",
      div(class="qci-head", bs_icon(qc_icon(f$level)), tags$b(sprintf(" %s · %d detection%s", f$title, f$n, if (f$n==1) "" else "s")),
        downloadButton("qcSubsetCsv", "Download these", class="btn-outline-dark btn-sm qci-dl")),
      div(class="qc-cap-scroll", tags$table(class="inspect-tbl",
        tags$thead(tags$tr(lapply(show, tags$th))),
        tags$tbody(lapply(seq_len(nrow(sv)), function(i)
          tags$tr(lapply(show, function(cc) tags$td(format(sv[[cc]][i]))))) ))),
      if (nrow(st) > head_n) p(class="qc-cap-note", sprintf("Showing first %d of %d. Download for the full list.", head_n, nrow(st))))
  })
  output$qcSubsetCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_QC-%s_%s_%s.csv", input$birdQcInspect %||% "flag",
      gsub("[^A-Za-z]","",substr(rv$sp %||% "species",1,20)), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ q <- qc(); st <- q$sets[[input$birdQcInspect]]; req(!is.null(st))
      utils::write.csv(st, file, row.names=FALSE, na="") }, contentType="text/csv")
  output$qcReportCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_QC-report_%s_%s.csv", gsub("[^A-Za-z]","",substr(rv$sp %||% "species",1,20)), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ rep <- bird_qc_report(rv$obs, rv$sp, rv$points, rv$point_effort)
      if (is.null(rep)) rep <- data.frame(note="No data-quality flags for this species.")
      utils::write.csv(rep, file, row.names=FALSE, na="") }, contentType="text/csv")
  output$spCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_%s_%s.csv", gsub("[^A-Za-z]","",substr(rv$sp %||% "species",1,24)), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ sci <- rv$sp; req(sci)
      d <- species_detection_export(rv$obs, rv$held, sci); req(!is.null(d), nrow(d))
      # Eligibility is computed once by bird_prepare_obs(). Never overwrite it here:
      # the predicate also requires a valid joined visit, species-level identity,
      # a formal minute 1-6, and a positive finite integer cluster in addition to the
      # flyover quarantine.
      utils::write.csv(d[, SPCSV_KEEP, drop=FALSE], file, row.names=FALSE, na="") },
    contentType="text/csv")
  # machine-readable column dictionary for every CSV export (FAIR codebook)
  output$codebookCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_codebook_%s.csv", format(Sys.Date(),"%Y%m%d")),
    content = function(file) utils::write.csv(bird_codebook(), file, row.names=FALSE, na=""),
    contentType="text/csv")

  # ---- Map (grids) ----
  # Colour defaults to birds per valid count; richness is rarefied to the grid
  # with the fewest valid counts (bird_grid_summary()), so a grid counted fewer
  # years is not read as poorer. Retired grids, last counted before 2018, get a
  # dashed outline and their years (wren's effort audit, 2026-12-04).
  output$map <- leaflet::renderLeaflet({
    g <- rv$grids; pts <- rv$points; req(rv$obs, pts, g)
    gv <- pts %>% dplyr::group_by(.data$plotID) %>% dplyr::summarise(lat=stats::median(.data$lat, na.rm=TRUE), lng=stats::median(.data$lng, na.rm=TRUE), .groups="drop")
    g <- dplyr::inner_join(g, gv, by = "plotID")
    g$per_visit <- round(g$birds_per_count, 1)
    t_rare <- g$t_rarefied[1]
    cut_site <- isTRUE(rv$site %in% BIRD_GRID_CUT_2018$site)
    metric <- input$mapMetric %||% "per_visit"
    val <- if (identical(metric, "richness")) g$species_rarefied else g$per_visit
    vr <- if (any(is.finite(val))) range(val, na.rm = TRUE) else c(0, 1)
    dom <- if (diff(vr) > 0) vr else c(vr[1] - 1, vr[1] + 1)
    # warm field-guide ramp (parchment -> goldfinch -> rust -> deep) = "more birds, warmer"
    pal <- leaflet::colorNumeric(c("#f3e9d2","#e8a317","#c1502e","#7a2e16"), domain=dom, na.color="#9e9e9e")
    has_val <- any(is.finite(val))
    g$fill <- if (has_val) pal(val) else "#9e9e9e"
    rr <- range(g$species_rarefied, na.rm=TRUE)
    g$radius <- if (all(is.finite(rr)) && diff(rr) > 0) 7 + 13*(g$species_rarefied-rr[1])/diff(rr) else 11
    g$span <- mapply(bird_year_span, g$year_min, g$year_max)
    g$retired_line <- ifelse(!g$retired, "",
      sprintf("<br><i>%s; counted %s only</i>",
              if (cut_site) "Retired in NEON's 2018 grid cut" else "Not counted since 2018", g$span))
    g$tip <- sprintf(paste0("<b>%s</b>%s<br>%s birds per count<br>%s species expected in %d counts",
                            " (%d seen in %s)<br>%s valid counts, %s<br>",
                            "<span style='color:#c1502e'>\U0001F446 click for the bird list</span>"),
      esc_html(short_point(g$plotID)), g$retired_line,
      ifelse(is.na(g$per_visit), "n/a", sprintf("%.1f", g$per_visit)),
      ifelse(is.na(g$species_rarefied), "n/a", sprintf("%.1f", g$species_rarefied)), t_rare,
      g$species_observed, fmt_int(g$valid_counts), fmt_int(g$valid_counts), g$span)
    cur <- g[!g$retired, , drop = FALSE]; old <- g[g$retired, , drop = FALSE]
    m <- leaflet::leaflet(g) %>% add_suite_basemap(input$view %||% "Esri.WorldTopoMap")
    if (nrow(cur)) m <- m %>% leaflet::addCircleMarkers(data = cur, lng=~lng, lat=~lat, radius=~radius,
        fillColor=~fill, color="#fff", weight=1, fillOpacity=0.85, layerId=~plotID,
        label=~lapply(tip, htmltools::HTML))
    if (nrow(old)) m <- m %>%
      leaflet::addCircleMarkers(data = old, lng=~lng, lat=~lat, radius=~radius,
        fillColor=~fill, color="#3b3b3b", weight=2.5, dashArray="4 3", fillOpacity=0.6, layerId=~plotID,
        label=~lapply(tip, htmltools::HTML)) %>%
      leaflet::addLabelOnlyMarkers(data = old, lng=~lng, lat=~lat, label=~sprintf("counted %s", span),
        labelOptions = leaflet::labelOptions(noHide = TRUE, direction = "right", textOnly = TRUE,
          offset = c(14, 0), style = list("font-size" = "11px", "font-weight" = "700", "color" = "#3b3b3b",
            "background" = "rgba(255,255,255,0.8)", "padding" = "0 4px", "border-radius" = "3px"))) %>%
      leaflet::addControl(html = sprintf(paste0(
        "<div style='font-size:12px;line-height:1.3;max-width:210px'>",
        "<span style='display:inline-block;width:12px;height:12px;border:2px dashed #3b3b3b;",
        "border-radius:50%%;vertical-align:-2px;margin-right:4px'></span>%s</div>"),
        if (cut_site) "Retired in NEON's 2018 grid cut" else "Not counted since 2018"), position = "bottomleft")
    # With no recorded cluster sizes anywhere there is no birds-per-count scale
    # to draw; the grey markers and their "n/a" labels say so instead.
    if (has_val) m <- m %>% leaflet::addLegend("bottomright", pal=pal, values=val,
      title=if (identical(metric, "richness")) sprintf("species in %d counts<br>(rarefied)", t_rare) else "birds per count",
      na.label="n/a")
    m
  })
  observeEvent(input$map_marker_click, { id <- input$map_marker_click$id; if (!is.null(id)) rv$grid <- id })
  output$gridPanel <- renderUI({
    if (is.null(rv$obs)) return(NULL)
    if (is.null(rv$grid)) return(div(class="grid-empty", bs_icon("hand-index-thumb"),
      span(" Tap a grid marker above to list every bird species detected there, then download it.")))
    gs <- grid_species(rv$obs, rv$grid, rv$visits)
    if (is.null(gs) || !nrow(gs)) return(div(class="grid-empty", bs_icon("info-circle"), span(sprintf(" No species records at grid %s.", short_point(rv$grid)))))
    ge <- if (!is.null(rv$grids)) rv$grids[rv$grids$plotID == rv$grid, , drop = FALSE] else NULL
    effort_txt <- if (!is.null(ge) && nrow(ge) == 1L)
      sprintf(" · %s valid counts, %s", fmt_int(ge$valid_counts), bird_year_span(ge$year_min, ge$year_max)) else ""
    rows <- lapply(seq_len(nrow(gs)), function(i) {
      lbl <- gs$vernacular[i]; if (is.na(lbl)) lbl <- gs$scientificName[i]
      m <- gs$method[i]; if (is.na(m)) m <- "n/a"
      tags$tr(
        tags$td(tags$b(lbl), tags$br(), tags$em(class="grid-sci", gs$scientificName[i])),
        tags$td(class="grid-num", if (is.na(gs$birds[i])) "n/a" else gs$birds[i]), tags$td(class="grid-num", gs$detections[i]),
        tags$td(span(class="grid-method", style=sprintf("color:%s", method_col(m)), m)))
    })
    div(class="grid-card",
      div(class="grid-head",
        div(tags$b(sprintf("Grid %s", short_point(rv$grid))), span(class="grid-sub", sprintf(" · %d species detected here%s", nrow(gs), effort_txt))),
        downloadButton("gridSpeciesCsv", "Download species list (CSV)", class="smt-clear-btn")),
      div(class="grid-scroll", tags$table(class="inspect-tbl grid-tbl",
        tags$thead(tags$tr(tags$th("Species"), tags$th(class="grid-num","Birds"), tags$th(class="grid-num","Detections"), tags$th("Mostly"))),
        tags$tbody(rows))))
  })
  output$gridSpeciesCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_%s_grid-%s_%s.csv", rv$site %||% "site", gsub("[^A-Za-z0-9]","",short_point(rv$grid %||% "grid")), format(Sys.Date(),"%Y%m%d")),
    content = function(file){ req(rv$grid); gs <- grid_species(rv$obs, rv$grid, rv$visits); req(!is.null(gs))
      out <- gs[, c("scientificName","vernacular","birds","detections","method",
                    "grid_valid_counts","grid_birds_per_count","grid_detection_frequency")]
      names(out) <- GRIDCSV_KEEP
      utils::write.csv(out, file, row.names=FALSE, na="") },
    contentType="text/csv")

  # ---- Bird Board table export (the per-species board for THIS site) --------
  # The flagship Bird Board only saved a PNG; export the underlying frame too so a
  # reader can re-derive the dots: the detection index AND its parts (total/index/
  # flyover birds), ubiquity, effort (points/grids), and primary method. Columns
  # are BOARD_KEEP, which is also what bird_codebook() documents (no drift).
  output$boardCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_board_%s_%s.csv", rv$site %||% "site", format(Sys.Date(),"%Y%m%d")),
    content = function(file){ brd <- rv$board; req(!is.null(brd), nrow(brd))
      out <- brd[order(-brd$index), intersect(BOARD_KEEP, names(brd)), drop=FALSE]
      utils::write.csv(out, file, row.names=FALSE, na="") },
    contentType="text/csv")

  # ---- Cross-site gradient table export (the full 47-row frame) -------------
  # The "Across the continent" scatter only saved a PNG; export every site's row so
  # the gradient is reproducible: climate (x), the community metrics (y options),
  # effort, biome, and the rarefaction target t_used. Columns = GRADIENT_KEEP, also
  # the codebook source. Temperature is exported in °C (storage unit), unit-free.
  output$gradientCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_cross-site-gradient_%s.csv", format(Sys.Date(),"%Y%m%d")),
    content = function(file){ g <- GRADIENT
      if (is.null(g) || !nrow(g)) g <- data.frame(note="Cross-site gradient unavailable (run scripts/build_cross_site.R).")
      else g <- g[order(g$breeding_temp_c, g$site, na.last = TRUE, method = "radix"),
                  intersect(GRADIENT_KEEP, names(g)), drop=FALSE]
      utils::write.csv(g, file, row.names=FALSE, na="") },
    contentType="text/csv")

  # ---- Splash: national site picker (the continental story, pre-site) -------
  output$nationalPicker <- leaflet::renderLeaflet({
    d <- SEARCH_SITES
    if (is.null(d) || !nrow(d)) return(leaflet::leaflet() %>% add_suite_basemap("CartoDB.Positron") %>% leaflet::setView(-96, 40, 3))
    meta <- neon_sites[match(d$site, neon_sites$site), , drop = FALSE]
    d$lat <- meta$lat; d$lng <- meta$lng
    d$biome <- biome_of(d$site); d$bcol <- biome_col(d$biome); d$blab <- unname(BIOME_LAB[d$biome])
    if (sum(is.finite(d$S_rare)) == nrow(d) && diff(range(d$S_rare)) > 0) {
      rr <- range(d$S_rare); d$rad <- 7 + 9 * (d$S_rare - rr[1]) / diff(rr)
    } else d$rad <- 10
    pop <- sprintf("<div style='font-family:system-ui,sans-serif;min-width:210px'><b>%s · %s</b><br><span style='color:#7a6f5d'>%s · %s · 2017–2024</span><br><b>%s</b> rarefied species · <b>%d</b> observed<br><b>%s</b> valid counts at <b>%s</b> points · <b>%s</b> birds/count<br><span style='color:#7a6f5d'>estimated coverage %s</span><a href='#' role='button' class='pm-pop-btn pm-pop-explore' onclick=\"smtLoadStart('%s · loading…');Shiny.setInputValue('pickSite','%s',{priority:'event'});return false;\">\U0001F426 Explore this site &rarr;</a><a href='#' role='button' class='pm-pop-btn pm-pop-about' onclick=\"Shiny.setInputValue('siteInfo','%s',{priority:'event'});return false;\">About this site</a></div>",
                   esc_html(d$site), esc_html(d$name), esc_html(d$blab), esc_html(d$state), d$S_rare, d$S_obs,
                   fmt_int(d$T_counts), fmt_int(d$n_points_window), fmt_index(d$birds_per_count_window),
                   ifelse(is.finite(d$coverage), paste0(round(100 * d$coverage), "%"), "unavailable"),
                   js_attr_text(d$name), d$site, d$site)
    # Name a read-as-one window index beside its birds per count (wren's ruling).
    note <- ifelse(read_as_one_window(d$site) > 0L,
                   " <span style='color:#7a6f5d'>(blank sizes read as one bird)</span>", "")
    pop <- mapply(function(x, n) sub("birds/count<br>", paste0("birds/count", n, "<br>"), x, fixed = TRUE),
                  pop, note, USE.NAMES = FALSE)
    ok <- grepl("^[A-Z]{4}$", d$site); d <- d[ok, , drop = FALSE]; pop <- pop[ok]
    leaflet::leaflet(d) %>% add_suite_basemap("CartoDB.Positron") %>% leaflet::setView(-96, 41, 3) %>%
      leaflet::addCircleMarkers(lng = ~lng, lat = ~lat, radius = ~rad, fillColor = ~bcol, color = "#fff", weight = 1, fillOpacity = 0.85,
        label = ~lapply(sprintf("<b>%s</b> · %s<br>%s · %s rarefied species · 2017–2024", esc_html(site), esc_html(name), esc_html(blab), S_rare), htmltools::HTML), popup = pop,
        popupOptions = leaflet::popupOptions(keepInView = FALSE)) %>%
      leaflet::addLegend("bottomright", colors = unname(BIOME_COL), labels = unname(BIOME_LAB), title = "Biome", opacity = 0.9)
  })

  # ---- "About this site" instant info card (popup parity with the flagship) -
  # The picker popup offers two buttons: "Explore this site" (loads the record,
  # via input$pickSite -> the sync cascade) and "About this site" (this modal, an
  # info card that reads the site's visits but does not load the site). The
  # modal's footer button reuses the same pickSite channel so a load from here
  # also keeps the sidebar in sync.
  # It is also the app's one "How this site was sampled" view (effort audit,
  # 2026-12-04): valid counts per year and the site's dated sampling notes from
  # R/sampling_notes.R, reached from the links under the map, the species annual
  # table and the hero band. A site that is not loaded is read from its bundle.
  site_visits_for <- function(code) {
    if (identical(rv$site, code) && !is.null(rv$visits)) return(rv$visits)
    b <- tryCatch(load_site_bundle(code), error = function(e) NULL)
    if (is.null(b)) NULL else b$visits
  }
  sampling_section <- function(code, visits) {
    ey <- bird_effort_by_year(visits)
    notes <- sampling_notes_for(code, visits)
    med <- attr(ey, "median_valid_counts")
    cell <- function(x) if (is.na(x)) "not recorded" else fmt_int(x)
    div(class = "si-sec",
      div(class = "si-h", "How this site was sampled"),
      if (nrow(ey)) div(class = "qc-cap-scroll", tags$table(class = "inspect-tbl si-effort",
        tags$thead(tags$tr(tags$th("Year"), tags$th("Points counted"), tags$th("Valid counts"),
                           tags$th("Marked impractical"))),
        tags$tbody(lapply(seq_len(nrow(ey)), function(i) tags$tr(
          style = if (ey$thin[i]) "color:var(--muted)" else NULL,
          title = if (ey$thin[i]) sprintf("Thin year: %s valid counts, under half this site's median of %s",
                                          fmt_int(ey$valid_counts[i]), format(med, trim = TRUE)) else NULL,
          tags$td(ey$year[i], if (ey$thin[i]) " (thin)"), tags$td(fmt_int(ey$points[i])),
          tags$td(fmt_int(ey$valid_counts[i])), tags$td(cell(ey$marked_impractical[i])))))))
      else p(class = "qc-cap-note", "No counts are recorded for this site."),
      if (any(ey$thin)) p(class = "qc-cap-note", sprintf(
        "A thin year has under half this site's median of %s valid counts a year; the Atlas leaves thin years out of trends.",
        format(med, trim = TRUE))),
      tags$ul(class = "si-notes", lapply(seq_len(nrow(notes)), function(i) tags$li(
        notes$text[i], " ",
        tags$a(href = notes$source_url[i], target = "_blank", rel = "noopener",
               class = "si-note-src", notes$source_label[i])))))
  }
  site_info_modal <- function(code, sampling_first = FALSE) {
    if (!is_release_site_code(code)) code <- ""
    m <- neon_sites[neon_sites$site == code, ]
    row <- if (!is.null(SEARCH_SITES)) SEARCH_SITES[SEARCH_SITES$site == code, ] else NULL
    if (!nrow(m))
      return(modalDialog(title = "Site info", easyClose = TRUE, footer = modalButton("Close"),
                         p("No details are available for this site.")))
    coords <- if (!is.na(m$lat[1]) && !is.na(m$lng[1])) sprintf("%.3f, %.3f", m$lat[1], m$lng[1]) else "n/a"
    stat <- function(v, lab) div(class = "si-stat",
      div(class = "si-stat-n", if (is.null(v) || is.na(v)) "n/a" else format(v, big.mark = ",")),
      div(class = "si-stat-l", lab))
    loaded <- identical(rv$site, code)
    where <- div(class = "si-sec",
      div(class = "si-h", "Where"),
      div(class = "si-row", m$state[1], HTML(sprintf(" · NEON %s", m$domain[1]))),
      if (!is.na(m$bio[1])) div(class = "si-row si-bio", m$bio[1]),
      div(class = "si-coords", "\U0001F4CD ", coords))
    record <- if (!is.null(row) && nrow(row))
      div(class = "si-sec",
        div(class = "si-h", "2017–2024 comparison record"),
        div(class = "si-stats",
          stat(row$S_rare[1], "rarefied species"),
          stat(row$n_points_window[1], "count points"),
          stat(row$T_counts[1], "valid counts")))
    sampled <- sampling_section(code, site_visits_for(code))
    modalDialog(
      title = HTML(sprintf("\U0001F426 %s <span class='si-code'>(%s)</span>", esc_html(m$name[1]), code)),
      easyClose = TRUE, size = "m",
      footer = if (loaded) modalButton("Close") else tagList(
        modalButton("Close"),
        tags$button(type = "button", class = "btn btn-primary",
          onclick = sprintf("smtLoadStart('%s · loading…');Shiny.setInputValue('pickSite','%s',{priority:'event'});", js_str_text(m$name[1]), code),
          HTML("Explore this site &rarr;"))),
      if (sampling_first) div(class = "site-info", sampled, where, record)
      else div(class = "site-info", where, record, sampled))
  }
  observeEvent(input$siteInfo, showModal(site_info_modal(input$siteInfo)))
  for (link in c("howSampledMap", "howSampledSpecies", "howSampledHero")) local({
    id <- link
    observeEvent(input[[id]], { req(rv$site); showModal(site_info_modal(rv$site, sampling_first = TRUE)) })
  })

  # ---- Across the continent: cross-site climate gradient (flagship) ---------
  output$climateGradient <- renderPlotly({
    g <- GRADIENT; if (is.null(g) || !nrow(g)) return(note_plot("Climate gradient unavailable. Run scripts/build_cross_site.R", "\U0001F30D"))
    unit <- input$tempUnit %||% "F"
    xvar <- input$gradX %||% "temp"
    if (identical(xvar, "precip")) {
      precip_ok <- is.finite(g$precip_annual_mm)
      if ("n_complete_precip_years" %in% names(g))
        precip_ok <- precip_ok & is.finite(g$n_complete_precip_years) & g$n_complete_precip_years > 0
      g <- g[precip_ok, , drop = FALSE]
      if (!nrow(g)) return(note_plot("Precipitation unavailable / no complete year", "\U0001F327"))
      xcol <- "precip_annual_mm"; xlab <- "Mean annual precipitation (mm · complete years)"; xsuf <- " mm"
    }
    else { xcol <- "breeding_temp_c"; xlab <- sprintf("Breeding-season air temperature (%s · NEON record)", temp_unit_lab(unit)); xsuf <- temp_unit_lab(unit) }
    tcom <- if ("t_used" %in% names(g)) g$t_used[1] else NA
    metric <- input$gradMetric %||% "rarefied"
    yc <- switch(metric,
      rarefied = list(col = "S_rare",        lab = sprintf("Species richness (rarefied to %s valid counts)", ifelse(is.na(tcom), "equal count support", tcom))),
      observed = list(col = "S_obs",         lab = "Species richness (observed, count effort differs)"),
      hill1    = list(col = "hill_q1",       lab = "Unstandardized sample-incidence Hill q1"),
      detfreq  = list(col = "mean_detection_frequency", lab = "Mean per-count detection frequency (%)"),
      singing  = list(col = "pct_singing",  lab = "Singing share (% of detections, habitat/detectability signature)"),
      index    = list(col = "birds_per_count_window", lab = "Birds per count (2017-2024 detection index; large flocks inflate it)"),
      list(col = "S_rare", lab = "Species richness (rarefied)"))
    if (!yc$col %in% names(g)) yc <- list(col = "S_obs", lab = "Species richness (observed)")
    g$xx <- suppressWarnings(as.numeric(g[[xcol]])); g$yy <- suppressWarnings(as.numeric(g[[yc$col]]))
    if (identical(xvar, "temp")) g$xx <- temp_val(g$xx, unit)
    n_context_supported <- sum(is.finite(g$xx))
    g <- g[is.finite(g$xx) & is.finite(g$yy), ]; if (!nrow(g)) return(note_plot("No sites with this combination", "\U0001F30D"))
    g$precip_lab <- ifelse(is.finite(g$precip_annual_mm),
      paste0(round(g$precip_annual_mm), " mm/yr"), "precipitation unavailable / no complete year")
    if ("n_complete_precip_years" %in% names(g))
      g$precip_lab <- ifelse(is.finite(g$n_complete_precip_years) & g$n_complete_precip_years > 0,
        paste0(g$precip_lab, " · ", g$n_complete_precip_years, " complete year", ifelse(g$n_complete_precip_years == 1, "", "s")),
        "precipitation unavailable / no complete year")
    g$coverage_lab <- ifelse(is.finite(g$coverage), paste0(round(100 * g$coverage), "% estimated coverage"), "coverage unavailable")
    g$bird_year_lab <- ifelse(g$bird_year_min == g$bird_year_max, as.character(g$bird_year_min),
      paste0(g$bird_year_min, "–", g$bird_year_max))
    g$tip <- paste0("<span class='smt-pin-emoji'>\U0001F985</span> <b>", esc_html(g$site), " · ", esc_html(g$name), "</b><br/>",
      "<em>", esc_html(g$biome_lab), " · ", esc_html(g$state), "</em><br/>",
      "<span class='smt-pin-stats'>", temp_disp(g$breeding_temp_c, unit), " breeding · ",
      g$precip_lab, "<br/>",
      g$S_obs, " species detected · ", g$S_rare, " rarefied · ", g$coverage_lab, "<br/>",
      g$n_points_window, " points · ", g$T_counts, " valid counts · comparison window ",
      g$analysis_year_min, "–", g$analysis_year_max, " (bird support ", g$bird_year_lab, ")<br/>",
      ifelse(read_as_one_window(g$site) > 0L, "birds/count reads blank cluster sizes as one bird<br/>", ""),
      "top: <em>", ifelse(is.na(g$top_species_window), "unavailable (cluster sizes missing)", esc_html(g$top_species_window)), "</em></span>",
      "<br/><span class='smt-open' role='button' tabindex='0' data-action='site' data-tag='", htmltools::htmlEscape(g$site, attribute = TRUE), "'>\U0001F426 Open this site &rarr;</span>",
      "<br/><em class='smt-pin-hint'>Tap the dot to pin this card</em>")
    sref <- 2 * max(g$n_points_window, na.rm = TRUE) / (26^2)
    muted <- if (is_dark()) "#b3a692" else "#7a6f5d"
    p <- plot_ly()
    for (bm in unique(g$biome)) { sub <- g[g$biome == bm, ]
      p <- p %>% add_trace(data = sub, x = ~xx, y = ~yy, type = "scatter", mode = "markers", name = unname(BIOME_LAB[bm]),
        customdata = ~tip, text = ~paste0(site, " · ", name),
        marker = list(color = sub$biome_col[1], symbol = unname(BIOME_SYM[bm]) %||% "circle",   # redundant shape channel for CVD
                      size = sub$n_points_window, sizemode = "area", sizeref = sref, sizemin = 5,
                      opacity = 0.82, line = list(color = "#fff", width = 0.6)),
        hovertemplate = paste0("%{text}<br>%{x:.1f}", xsuf, " · %{y:.1f}<extra></extra>")) }
    if (!is.null(rv$site)) { ir <- g[g$site == rv$site, ]
      if (nrow(ir) == 1) p <- p %>% add_trace(x = ir$xx, y = ir$yy, type = "scatter", mode = "markers", name = "★ viewing", customdata = ir$tip,
        marker = list(symbol = "diamond", size = 18, color = "#e8a317", line = list(color = "#fff", width = 1.6)),
        hovertemplate = paste0("viewing ", ir$site, "<extra></extra>")) }
    rho <- suppressWarnings(stats::cor(g$xx, g$yy, method = "spearman"))
    n_sites <- nrow(g)
    conf <- if (identical(metric, "observed"))
      "biome, latitude, valid-count effort, completeness, detectability, and spatiotemporal sampling" else
      "biome, latitude, residual completeness, detectability, and spatiotemporal sampling"
    # both caveats stacked at the TOP, so they never collide with the x-axis title
    # + legend at the bottom (the overlap fix).
    context_name <- if (identical(xvar, "precip"))
      "complete-year precipitation" else "complete realized-month temperature"
    nshown <- if (n_context_supported < 47)
      sprintf("<b>%d of 47 NEON sites have %s support</b>", n_context_supported, context_name) else
      sprintf("<b>47 of 47 NEON sites have %s support</b>", context_name)
    plotted <- if (nrow(g) < n_context_supported)
      sprintf(" · %d have the selected bird metric", nrow(g)) else ""
    # wren's rulings: no rho below 6 sites; an exact permutation p for 6 to 9;
    # a Bonett-Wright 95% interval from 10 sites.
    signed <- function(x) sub("^-", "\u2212", sprintf("%.2f", x))
    rho_text <- if (n_sites < 6L)
      sprintf("Spearman ρ not shown: only %d sites have %s (6 needed).", n_sites,
              if (identical(xvar, "precip")) "complete-year precipitation" else "this pairing") else
      if (!is.finite(rho)) sprintf("Descriptive Spearman ρ unavailable, n = %d", n_sites) else
      if (n_sites <= 9L) {
        p_exact <- bird_spearman_exact_p(g$xx, g$yy)
        sprintf("Descriptive Spearman ρ = %s, n = %d, exact permutation p %s (too few sites for an interval)",
          signed(rho), n_sites, if (is.finite(p_exact) && p_exact < 0.01) "< 0.01" else sprintf("= %.2f", p_exact))
      } else {
        ci <- bird_spearman_ci(rho, n_sites)
        sprintf("Descriptive Spearman ρ = %s (95%% CI %s to %s), n = %d · the interval assumes independent sites; nearby sites are alike, so it is likely too narrow",
          signed(rho), signed(ci[1]), signed(ci[2]), n_sites)
      }
    ann <- list(
      list(text = sprintf("%s%s · one dot per supported pair · 2017–2024 bird window · %s × %s · dot size = counted points", nshown, plotted, if (xvar == "precip") "precipitation" else "breeding-season temperature", tolower(yc$lab)),
           x = 0, y = 1.21, xref = "paper", yref = "paper", showarrow = FALSE, xanchor = "left", font = list(color = muted, size = 11)),
      list(text = rho_text,
           x = 0, y = 1.135, xref = "paper", yref = "paper", showarrow = FALSE, xanchor = "left", font = list(color = muted, size = 10.5)),
      list(text = sprintf("space-for-time, not one site warming · confounded by %s%s", conf,
             if (identical(yc$col, "birds_per_count_window") && any(read_as_one_window(g$site) > 0L))
               sprintf(" · at %s blank cluster sizes are read as one bird",
                       paste(g$site[read_as_one_window(g$site) > 0L], collapse = ", ")) else ""),
           x = 0, y = 1.07, xref = "paper", yref = "paper", showarrow = FALSE, xanchor = "left", font = list(color = muted, size = 10.5)))
    p %>% plotly_theme() %>% plotly::layout(xaxis = list(title = list(text = xlab, standoff = 10)),
      yaxis = list(title = yc$lab, rangemode = "tozero"),
      annotations = ann, hovermode = "closest", margin = list(l = 60, r = 30, t = 118, b = 52))
  })

  # ---- Within-site: breeding window against the seasonal climatology --------
  output$seasonStrip <- renderPlotly({
    req(rv$site); if (is.null(SITE_MONTH_CLIM)) return(note_plot("No environmental data bundled", "\U0001F326"))
    mc <- SITE_MONTH_CLIM[SITE_MONTH_CLIM$site == rv$site, , drop = FALSE]; if (!nrow(mc)) return(note_plot("No environmental data for this site", "\U0001F326"))
    mc <- mc[order(mc$mon), ]; cl <- if (!is.null(SITE_CLIMATE)) SITE_CLIMATE[SITE_CLIMATE$site == rv$site, , drop = FALSE] else NULL
    unit <- input$tempUnit %||% "F"; mc$temp_d <- temp_val(mc$temp_c, unit)
    thov <- if (identical(unit, "C")) "%{y:.1f} °C<extra></extra>" else "%{y:.0f} °F<extra></extra>"
    p <- plot_ly()
    if (any(!is.na(mc$greenup_pct)))
      p <- p %>% add_trace(x = ~mc$mon, y = ~mc$greenup_pct, type = "scatter", mode = "lines+markers", name = "Green-up %",
        line = list(color = "#1a7f37", width = 3), marker = list(color = "#1a7f37", size = 6), yaxis = "y",
        hovertemplate = "%{y:.0f}% leafing out<extra></extra>")
    p <- p %>% add_trace(x = ~mc$mon, y = ~mc$temp_d, type = "scatter", mode = "lines", name = paste0("Air temp ", temp_unit_lab(unit)),
        line = list(color = "#c1502e", width = 2, dash = "dot"), yaxis = "y2",
        hovertemplate = thov)
    count_months <- integer()
    if (!is.null(cl) && nrow(cl) && "count_months" %in% names(cl)) {
      month_tokens <- unlist(strsplit(as.character(cl$count_months[[1]]), ",", fixed = TRUE))
      count_months <- suppressWarnings(as.integer(trimws(month_tokens)))
      count_months <- sort(unique(count_months[is.finite(count_months) & count_months >= 1L & count_months <= 12L]))
    }
    shp <- lapply(count_months, function(mon) list(
      type = "rect", xref = "x", yref = "paper", x0 = mon - 0.5, x1 = mon + 0.5,
      y0 = 0, y1 = 1, fillcolor = "rgba(232,163,23,0.16)", line = list(width = 0), layer = "below"))
    muted <- if (is_dark()) "#b3a692" else "#7a6f5d"
    p %>% plotly_theme() %>% plotly::layout(
      xaxis = list(title = "", tickvals = 1:12, ticktext = c("J","F","M","A","M","J","J","A","S","O","N","D"), range = c(0.5, 12.5)),
      yaxis = list(title = "Green-up %", rangemode = "tozero"),
      yaxis2 = list(title = paste0("Temp ", temp_unit_lab(unit)), overlaying = "y", side = "right", showgrid = FALSE),
      shapes = shp, margin = list(l = 52, r = 52, t = 44, b = 30),
      annotations = list(list(text = sprintf("at <b>%s</b> · individually shaded months = exact count-month set", rv$site), x = 0, y = 1.14, xref = "paper", yref = "paper",
        showarrow = FALSE, xanchor = "left", font = list(color = muted, size = 11))))
  })
  output$seasonInsight <- renderUI({
    req(rv$site); cl <- if (!is.null(SITE_CLIMATE)) SITE_CLIMATE[SITE_CLIMATE$site == rv$site, , drop = FALSE] else NULL
    if (is.null(cl) || !nrow(cl)) return(NULL)
    win <- if (is.null(cl$count_months_lab) || is.na(cl$count_months_lab)) "the breeding season" else cl$count_months_lab
    n_realized <- suppressWarnings(as.integer(cl$n_realized_months[[1]]))
    n_supported <- suppressWarnings(as.integer(cl$n_supported_realized_months[[1]]))
    temp_support <- if (is.finite(n_realized) && is.finite(n_supported) &&
                        n_supported < n_realized) sprintf(
      paste0(
        " Coverage-qualified temperature is available for <b>%d of %d</b> realized ",
        "months, so the aggregate breeding-season temperature is unavailable and ",
        "this site is omitted only from the temperature gradient; no value is imputed."
      ), n_supported, n_realized) else ""
    gp <- if (!is.na(cl$peak_greenup_pct)) sprintf(
      " The separate RELEASE-2026 plant-phenology climatology peaks near <b>%d%%</b> green-up in %s; this is neutral seasonal context only.",
      cl$peak_greenup_pct, cl$greenup_peak_lab) else ""
    insight_banner("calendar-range", tone="pine", HTML(sprintf(
      "At <b>%s</b>, the exact distinct calendar months containing valid 2017–2024 point counts are <b>%s</b>. Each realized month is shaded separately; the curves are contextual monthly climatologies, not a measured bird response or a continuous breeding-season band.%s%s",
      rv$site, win, temp_support, gp)))
  })

  output$aboutPanel <- renderUI({
    div(class="about-wrap",
      div(class="about-card", h4("\U0001F426 What this is"),
        p("An (unofficial) explorer for NEON's ", tags$b("Breeding landbird point counts", .noWS = "outside"), " (", tags$code("DP1.10003.001", .noWS = "outside"), "). At each point, an observer records every bird detected by sight or sound in a ", tags$b("6-minute count", .noWS = "outside"), ", with the distance to each, once or twice each breeding season. Only records from minutes 1–6 enter the metrics; NEON minute 88 incidentals and missing or unknown minute values remain auditable but are excluded.")),
      div(class="about-card", h4(bs_icon("soundwave"), " Detection index, not population"),
        p("Raw point-count totals are ", tags$b("detection-confounded", .noWS = "outside"), ": a loud, conspicuous species and a quiet, skulking one at the same true density produce different counts. So the abundance axis here is a ", tags$b("detection index", .noWS = "outside"), " (birds per point-count), never a population."),
        p(tags$b("Cluster sizes."), sprintf(" Birds per count needs a count on every detection. At %s, NEON crews wrote a cluster size only for groups in %s and left single birds blank; the protocol counts a single bird as 1, so the index reads those blanks as one bird, and the site page, map and gradient cards, search captions and reports say so. A blank count anywhere else leaves birds per count unavailable, never zero, while the detection still counts toward species and detection frequency.",
          paste(unique(BIRD_CLUSTER_READ_AS_ONE$site), collapse = ", "),
          paste(BIRD_CLUSTER_READ_AS_ONE$year, collapse = ", "))),
        p(tags$b("Detection frequency"), " is the % of valid physical six-minute counts where a species was detected. Supported zero counts stay in that denominator; invalid or unavailable visits do not. Repeated bouts are repeated protocol samples, not independent places, and this remains a naïve detection summary, not detection-corrected occupancy. The distance panel is truncated to 0–200 m and is a relative area- and effort-standardized observation signature, not density or a fitted detection function.")),
      div(class="about-card", h4(bs_icon("calculator"), " How many species?"),
        p(tags$b("Bias-corrected Chao2"), " extrapolates richness from incidence across the complete valid physical-count ledger. Two valid bouts at one point-year remain two samples, while duplicate detections of a species within one count collapse to one incidence. Supported zero counts remain explicit. The estimator does not make repeated counts independent places or estimate occupancy. The point estimate does not lead when fewer than three species were found on exactly two counts, when it adds more than half the observed richness, or when its 95% upper bound is more than 1.7 times the estimate."),
        p(BIRD_PROTECTED_CAVEAT)),
      div(class="about-card", h4(bs_icon("globe-americas"), " Across the continent (climate gradient)"),
        p("NEON runs this same protocol at ", tags$b("47 sites"), " from arctic tundra to Hawai'i and Caribbean forests. The ", tags$b("Across the continent"), " tab places sites with complete realized-month support by their ", tags$b("breeding-season temperature"), " against their bird community; unsupported site temperatures stay explicit and are never imputed."),
        p("The public comparison uses bird counts from ", tags$b("2017–2024 only", .noWS = "outside"), ". Richness is ", tags$b("rarefied to a common number of valid six-minute counts", .noWS = "outside"), " (incidence rarefaction; Colwell et al. 2012), which standardizes count-sample size only. Completeness, detectability, repeated-place structure, biome, latitude, and spatiotemporal sampling can still differ. It is a descriptive ", tags$b("space-for-time", .noWS = "outside"), " comparison, not one site warming. Precipitation is shown only where at least one complete calendar year exists; missing values are never imputed."),
        p("The per-site ", tags$b("season", .noWS = "outside"), " panel places the breeding-count window on the site's green-up and temperature year, context for ", tags$em("when", .noWS = "outside"), " counts happen, not a bird-vs-environment driver model (counts run only once or twice a year). Environment data: air temperature ", tags$code("DP1.00002.001", .noWS = "outside"), ", precipitation ", tags$code("DP1.00044.001", .noWS = "outside"), ", plant phenology ", tags$code("DP1.10055.001", .noWS = "outside"), ".")),
      div(class="about-card", h4(bs_icon("table"), " Data dictionary & downloads"),
        p("Every CSV download carries a documented column. The ", tags$b("site-wide detection audit"), " includes every privacy-safe detection row: eligible records, flyover-only and coarse-identification-only records, unsafe taxonomy, and all held minute/visit rows. Canonical biological-species units sit beside the exact reported taxonomy. The ", tags$b("codebook"), " defines every column and its missing-value meaning."),
        if (!is.null(rv$site))
          downloadButton("siteAuditCsv", "Download this site's full detection audit (CSV)",
                         class="smt-clear-btn"),
        downloadButton("codebookCsvGlobal", "Download the full column codebook (CSV)", class="smt-clear-btn")),
      div(class="about-card", h4(bs_icon("award"), " Data attribution & license"),
        p(class="caveat",
          "Built with data from the National Ecological Observatory Network (NEON), a U.S. National Science Foundation program operated by Battelle. NEON data are provided under a Creative Commons Attribution 4.0 International (CC BY 4.0) license (",
          tags$a(href="https://creativecommons.org/licenses/by/4.0/", target="_blank", "creativecommons.org/licenses/by/4.0", .noWS = "outside"),
          "). This app aggregates and derives summary metrics from the raw NEON data products; the underlying measurements are unaltered. It is an independent, unofficial tool and is not endorsed by NEON, Battelle, or the NSF.")),
      div(class="about-card about-suite-card",
        h4(bs_icon("stars"), " Explore the NEON Explorer Suite"),
        p(sprintf("Breeding Birds is one of %d apps in the NEON Explorer Suite. ", nrow(SUITE_APPS)),
          "Open a companion cover page to follow the cascade from environmental conditions through plants and animal communities."),
        # one registry (SUITE_APPS, global.R) feeds this grid and the footer
        div(class="suite-app-grid",
          lapply(which(!SUITE_APPS$is_self), function(k)
            tags$a(class="suite-app-link", href=SUITE_APPS$cover_url[k], target="_blank",
                   rel="noopener", SUITE_APPS$name[k])))),
      div(class="about-card", h4(bs_icon("envelope"), " Desert Data Labs"),
        p(bs_icon("envelope"), " ", tags$a(href="mailto:desertdatalabs@gmail.com","desertdatalabs@gmail.com"), " · ",
          tags$a(href="https://data.neonscience.org/data-products/DP1.10003.001", target="_blank", "NEON data product"))))
  })
  # global codebook (mirror of output$codebookCsv, reachable from About without a species)
  output$codebookCsvGlobal <- downloadHandler(
    filename = function() sprintf("NEON-Birds_codebook_%s.csv", format(Sys.Date(),"%Y%m%d")),
    content = function(file) utils::write.csv(bird_codebook(), file, row.names=FALSE, na=""),
    contentType="text/csv")
  output$siteAuditCsv <- downloadHandler(
    filename = function() sprintf("NEON-Birds_detection-audit_%s_%s.csv",
      gsub("[^A-Za-z0-9]+", "-", rv$site %||% "site"), format(Sys.Date(), "%Y%m%d")),
    content = function(file) {
      req(rv$site, rv$obs)
      audit <- site_detection_audit_export(rv$obs, rv$held)
      req(!is.null(audit), nrow(audit))
      utils::write.csv(audit, file, row.names=FALSE, na="")
    },
    contentType="text/csv")
  observeEvent(input$help, showModal(modalDialog(easyClose=TRUE, title=tagList(bs_icon("question-circle"), " How it works"),
    tags$ul(
      tags$li(HTML("<b>Pick a site</b>: tap a dot on the map, or choose one by name in the panel below it.")),
      tags$li(HTML("Use <b>change site</b> in the site banner to come back here and pick a different one.")),
      tags$li(HTML("<b>Community</b> · observed richness, opportunity-complete accumulation, and a support-qualified Chao2 extrapolation.")),
      tags$li(HTML("<b>Bird Board</b> · every species by valid-count detection frequency × detection index; <b>tap one</b> to pin its card, then “Open species profile”.")),
      tags$li(HTML("<b>Species Profile</b> · relative distance signature, supported annual detections, QC, and downloads.")),
      tags$li(HTML("Counts are a <b>detection index</b>, not a population. Detectability differs by species."))),
    footer=modalButton("Got it"))))
}
