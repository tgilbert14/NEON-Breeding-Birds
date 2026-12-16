# Breeding Birds build and test handoff

## 2026-12-15 · [Claude] Climate layer 2026-12-15; card statistics checked at 320, 375 and 390 px (America/Phoenix)

- **Scope:** branch `fix/stat-line-breaks` from `master` `b415f28`, for a draft
  pull request. `R/climate.R` (md5 `846fe21e1f6d1747f0d8a24e6c3075b3`) and
  `scripts/test_climate.R` (md5 `7d518b0a49ecb30d2ce8183a36164d7d`) are copied
  unedited from the 2026-12-15 layer. `node ci/manifest.mjs fix` restamped
  `data/release_stamp.json` and `docs/release.json` (release instance
  `sha256:57d019dd` to `sha256:d89e6e6c`) and moved two manifest checksums.
  `climate_nbsp()` now also binds <, >, ≤ and ≥ and their HTML names beside r
  and p. The driver table stays 2026-12-4; no number or card line changes. The
  climate test passes 91 checks with 6 skipped. `server.R` is unchanged: every
  line on the page that holds an r or p statistic already passes through
  `climate_nbsp()` (the five calls from 2026-12-06).
- **Measured:** this Mac, R 4.5.2, Playwright 1.62.1 Chromium, 2026-12-15, a
  `git archive` of `master` against this branch, `BRD_LIVE=0`, no NEON token,
  outside HTTP refused. Each site opened from `?site=` with phone emulation;
  every tab shown in turn, then the How it works, how this site was sampled
  and driver dialogs opened. A statistic is r or p, a sign and a value; it splits when the
  DOM Range from its letter to the end of its value has client rects on more
  than one line.

  | | `master` | branch |
  | --- | --- | --- |
  | r and p statistics at 320, 375 and 390 px (SRER, SJER, TEAK) | 27, 0 split | 27, 0 split |
  | the Community tab at every width from 320 to 440 px, step 2 | 549 statistic-widths, 0 split | 549, 0 split |
  | statistics in a dialog, another tab or a note | none | none |
  | console errors | 0 | 0 |

  Every statistic on screen is on the driver card. The app's own Spearman line
  is a plotly annotation, which does not wrap.
- **Local:** `BOOT_PORT=8510 bash ci/local.sh` passes with Playwright (6 min
  17 s; "phone ok: ?site=SRER, then HARV through the picker, at 390 px ...
  focus went back to #help, #howSampledHero, #climDetail after Escape and Close
  at 1440 px and to #help at 390 px; no update refused").
- **Left:** the `check` run on the pull request, the lead's review and merge,
  and `live` after the merge. The publisher refuses a producer commit that does
  not contain current `master`, so do not merge this while a refresh runs.
  Not verified: WebKit, Firefox, a real phone, the deployed app.

## 2026-12-09 · [Claude] Focus goes back to the control that opened a dialog (America/Phoenix)

- `www/dialog-focus.js` is the suite's shared dialog focus block, version 4, copied unedited (md5 `8f62d373fa194fc91c31a124a2ef33ed`), loaded on every page from `ui.R` `tags$head` right after `pincards.js` through `asset_url()`; `scripts/check_cover.mjs` pins its SHA-256 and the `ui.R` line. `ci/phone.mjs` (template version 2, md5 `e36cabf38645d40ddc859727a9320336`) and `ci/README.md` (md5 `c436f91815cd881c7283105026b12142`) are the suite template's, and `DIALOG_OPENERS` in `ci/app.conf` names `#help`, `#howSampledHero` and `community@#climDetail` for its dialog focus check.

## 2026-12-06 · [Claude] Climate layer 2026-12-4, card statistics on one line, CI template sync (America/Phoenix)

- **Scope:** branch `layer/2026-12-4` from `master` `ad89e5c`, for a draft
  pull request. Changed: `R/climate.R`, `data/driver_priors.csv` and
  `scripts/test_climate.R` (copied from the 2026-12-4 release), `server.R`
  (five `climate_nbsp()` calls), `scripts/test_ui_contracts.R` (two checks),
  the suite CI template files, `ci/app.conf` (the phone lines), and the
  release stamp and manifest from `node ci/manifest.mjs fix`. No bundle, feed,
  index or package record changed. Nothing is merged.
- **Layer:** `R/climate.R` `e30e92d5...`, `data/driver_priors.csv`
  `97cccfda...` and `scripts/test_climate.R` `14b198e3...` match the release
  md5s; `data/climate.rds` is unchanged (`7996ccc3...`). Wording only: no Birds
  card line changes. The climate test passes 90 checks with 6 skipped, and
  `climate_ci_check()` passes. This app pins no version.
- **One line per statistic:** `server.R` passes the card's setting, driver and
  caveat lines (160 to 162), the "in context" line (218) and the modal's
  setting line (237) through `climate_nbsp()`, never the "Why this driver"
  line (238). The app's own Spearman sentence is a plotly annotation and stays
  as it was. Two new checks in `scripts/test_ui_contracts.R` (6, was 4) fail
  on `master` (the new script beside `master`'s `server.R` and `www/app.js`),
  and each fails alone on a one-line mutation of this branch (the "in context"
  line unwrapped; the modal's setting line unwrapped).
- **Measured:** this Mac, R 4.5.2, Playwright 1.62.1 Chromium, 2026-12-06, a
  `git archive` of `master` against this branch, `BRD_LIVE=0`, no NEON token,
  outside HTTP refused. Each statistic's text, from its letter to the end of
  its value, as a DOM Range; `getClientRects()` tops more than 2 px apart are
  separate lines.

  | | `master` | branch |
  | --- | --- | --- |
  | statistics split at 375 and 1440 px (SRER and TEAK, r and p on the caveat; DSNY, 16 °C; card and modal; 16 measured) | 0 | 0 |
  | the same cards at every width from 320 to 440 px, step 2 (427 statistic-widths) | 64 split, at 32 widths, 390 px among them | 0 |
  | console errors | 0 | 0 |

- **CI template:** synced from TG-Data-Apps `990deec` with
  `neon-ci-sync.mjs --write`; the 15 shared files equal the template byte for
  byte. `ci/setter-priority.allow` holds no entry; the scan reads "setters ok:
  21 observers in 10 R files". `ci/app.conf` gains `PHONE_SITES="SRER HARV"` and
  `PHONE_PICKER="map #nationalPicker"`.
- **Local:** `BOOT_PORT=8861 bash ci/local.sh` passes with Playwright (341 s;
  "phone ok: ?site=SRER, then HARV through the picker, at 390 px ... no update
  refused"), and `NODE_PATH=/nonexistent BOOT_PORT=8881 bash ci/local.sh`
  passes with one skip line (319 s). `node ci/manifest.mjs fix` moved the
  release instance from `sha256:0ec11814` to `sha256:f7d85f04`.
- **Merge order:** no refresh run was in progress when this was pushed. The
  publisher refuses a producer commit that does not contain current `master`,
  so do not merge this while a refresh runs (`gh run list --workflow
  refresh-data.yml -L 1`).
- **Left:** the `check` run on the pull request, the lead's review and merge,
  and the `live` workflow after the merge.

## 2026-12-06 · [Claude] The overlay's 5 s lift is stored in smtSafetyTimer (America/Phoenix)

- **Scope:** branch `fix/overlay-timer` from `master` `cf78113`, for a draft
  pull request. Changed: `www/app.js` (`smtLoadStart()`),
  `scripts/test_ui_contracts.R`, `scripts/check_tab_after_load.mjs`, and the
  release stamp and manifest from `node ci/manifest.mjs fix`. No bundle, feed,
  index or package record changed. Nothing is merged.
- **Defect:** the 5 s lift inside the 90 s safety net was a bare
  `setTimeout(smtLoadDone, 5000)`, not stored in `smtSafetyTimer`, so neither
  `smtLoadDone()` nor the next `smtLoadStart()` could clear it: a load started
  inside those 5 s had its overlay closed by the earlier load's lift. It is now
  `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, as in Small Mammal (PR
  115). The note was already reset at each start (`smtDefaultLoadNote`), so it
  is unchanged.
- **Checks:** `scripts/test_ui_contracts.R` has one new check (4, was 3): both
  safety-net steps in `smtLoadStart()` are stored in `smtSafetyTimer`, the one
  timed lift is `smtSafetyTimer = setTimeout(smtLoadDone, 5000)`, and
  `smtLoadDone()` and `smtLoadStart()` clear the timer first. The 0 ms focus
  timer in `smtLoadStart()` lifts nothing and is not counted. It fails on
  `master` (the new script run in a `git archive` of `cf78113`).
  `scripts/check_tab_after_load.mjs` now also runs the safety net on
  Playwright's clock, at 1440 and 390 px: up at 89 s with the page's note and
  at 91 s with the 90 s note, down by 96 s; then a second start 92 s into a
  first one, right after a `loadDone` and with none between, must open with
  the page's note and still be up 10 s later.
- **Evidence:** run on this Mac, R 4.5.2, headless Chromium 151, 2026-12-06,
  `git archive` of `master` and of this branch, each run with `BRD_LIVE=0`, no
  NEON token.

  | | `master` | branch |
  | --- | --- | --- |
  | sites that keep the chosen tab (SRER, HARV, KONZ, JORN, TOOL) | 5 of 5 | 5 of 5 |
  | safety-net checks passed (1440 and 390 px) | 12 of 16 | 16 of 16 |
  | a second start 92 s into a first (with or without a `loadDone` between), 10 s later | down (the first load's lift closed it) | up, note "Building the species board..." |
  | cold `?site=SRER`, console errors at 1440 and 390 px | 0 | 0 |

  `node ci/manifest.mjs fix` moved the release instance from
  `sha256:dbe16a60` (at `cf78113`) to `sha256:0ec11814`.
- **Local:** `BOOT_PORT=7722 bash ci/local.sh` passes, including the new check
  and the release stamp in verify mode.
- **Merge order:** no refresh run was in progress when this was pushed. The
  publisher refuses a producer commit that does not contain current `master`,
  so do not merge this while a refresh runs (`gh run list --workflow
  refresh-data.yml -L 1`).
- **Left:** the `check` run on the pull request, the lead's review and merge,
  and the `live` workflow after the merge.

## 2026-12-05 · [Claude] A tab chosen at ready stays chosen (America/Phoenix)

- **Scope:** branch `fix/ready-after-flush` from `master` `a80ffff`, for a
  draft pull request. Changed: `server.R` (the end of `ingest()`),
  `www/app.js` (`animateCount()`), `ci/test.sh`, two new scripts, and the
  release stamp and manifest from `node ci/manifest.mjs fix`. No bundle, feed,
  index or package record changed. Nothing is merged.
- **Defect:** `ingest()` sent `countUp` and `loadDone` at once, while
  `nav_select("tabs", "overview")` waits for the end of the flush, so a tab
  chosen when the overlay lifted was switched back when the flush landed. The
  hero count-up also ran `smtLoadDone()` itself, partway through that flush.
  Both messages now go from `session$onFlushed(..., once = TRUE)` and
  `animateCount()` only counts (the Plant Diversity pull request 39 fix).
  Refused loads still send `loadDone` at once; they switch no tab. The old
  comment said the count-up path existed because the custom message "doesn't
  always register in time"; the `loadDone` handler ran in every one of 36
  measured loads on `master` and on this branch, and the 90 s safety timer in
  `smtLoadStart()` still clears the overlay if no answer comes.
- **Picker:** unchanged. After a `?site=` load and "change site" it drew on
  both trees (51 layers, 10 tiles at SRER, HARV and KONZ).
- **Checks:** `scripts/test_ui_contracts.R` (3 checks, run by `ci/test.sh`)
  fails when a block that calls `nav_select("tabs", ...)` sends `countUp` or
  `loadDone` outside `session$onFlushed()`, when `countUp` is sent at once
  anywhere, and when anything but the `loadDone` handler calls
  `smtLoadDone()`; all three fail on `master`. `scripts/test_server_runtime.R`
  still drives `ingest()` through `testServer()`.
  `scripts/check_tab_after_load.mjs` is the browser check (exit 0 kept, 1
  switched back, 2 could not run): on `master` 5 of 5 sites switched back
  (exit 1), on this branch 5 of 5 kept (exit 0).
- **Evidence:** run on this Mac, R 4.5.2, headless Chromium 151, 2026-12-05,
  `git archive` of `master` and of this branch, NEON requests blocked (none
  made). Cold: SRER, HARV and KONZ, 3 runs each, a tab clicked the moment the
  ready message ran and checked 2 s later. In session: change site, then the
  next site's popup Explore, 3 times.

  | | `master` | branch |
  | --- | --- | --- |
  | cold, tab kept at ready (1440 px) | 0 of 9 | 9 of 9 |
  | in session, tab kept at ready (1440 px) | 0 of 3 | 3 of 3 |
  | the same at 390 px, cold and in session | not run | 9 of 9, 3 of 3 |
  | ready before the hero named the site | 12 of 12 | 0 of 12 |

  Focus moved to `#appMain` at ready in every run on both trees. Count-ups
  reached their targets, the address kept `?site=`, the overlay was hidden and
  both `ddl-*` meta markers were set in every run; no console error at 1440 or
  390 px. `node ci/manifest.mjs fix` moved the release instance from
  `sha256:dbfcda2c` (at `a80ffff`) to `sha256:dbe16a60`; on the final tree the
  first page's `ddl-release-instance` equals it and the browser check exits 0.
- **Local:** `BOOT_PORT=7435 bash ci/local.sh` passes, including the three
  new checks and the release stamp in verify mode.
- **Merge order:** no refresh run was in progress when this was pushed. The
  publisher refuses a producer commit that does not contain current `master`,
  so do not merge this while a refresh runs (`gh run list --workflow
  refresh-data.yml -L 1`).
- **Left:** the `check` run on the pull request, the lead's review and merge,
  and the `live` workflow after the merge.

## 2026-12-05 · [Claude] Climate layer 2026-12-3 and steadied chart widths (America/Phoenix)

- **Scope:** branch `drivers/2026-12-3` from `master` `6819347`. No bundle, feed
  or index byte changes.
- **Layer:** `R/climate.R` (md5 `bb8fc3a7`), `data/driver_priors.csv`
  (`1d82047d`, version 2026-12-3, 163 rows) and `scripts/test_climate.R`
  (`bd4ad47a`) are byte copies of the release; `data/climate.rds` was already
  the release file (`7996ccc3`). The copies were committed before `node
  ci/manifest.mjs fix`, because the stamp writer refuses a shared input that
  differs from HEAD. `ci/test.sh` runs `climate_ci_check("data",
  "terrestrial", "bird_index")` after the climate test.
- **Widths:** the most-detected species bars and the species card's distance
  chart take a steadied width (`chart_widths`, `chart_width()`; the Small
  Mammal Tracker pattern, its pull request 111): a width is replaced only when
  it moves by 24 px or more, and a hidden chart keeps its last width. The
  one-click scatter under a short record says "N of 6 years so far.", as the
  card does.
- **Cards against the live app (2026-12-1),** from the committed feed with the
  app's own call: no tier moves. 42 no-driver cards now say what they wait for
  (18 "weather on the wintering grounds, and a count corrected for
  detectability", 14 "a count corrected for detectability, from the distances
  NEON records at each point", 9 "a regional count for each year, to follow
  birds that move between regions", PUUM "a dated list of droughts and
  storms"); the 5 no-clear-link cards (JORN, SJER, SOAP, SRER, TEAK) say "yet"
  and the r the record needs; PUUM's reason is reworded.
- **Evidence:** run on this Mac, R 4.5.2, 2026-12-05. `BOOT_PORT=7416 bash
  ci/local.sh` passes, including all 86 climate checks (5 skipped in an app
  copy) and the release check. Browser check at 1440 and 390 px for HARV, SRER,
  GUAN, PUUM and KONZ: the card lines match the computed ones, nothing past the
  card's edge at 390 px, no sideways scroll, no console error. Each steadied
  chart drew once on first load. Six 17 px width changes after load redrew
  each chart six times on `master` and not at all on this branch (SRER and
  HARV, both widths).
- **Refresh:** PR #17's guard carries both climate files from the commit the
  refresh builds and compares them with HEAD, not with a pinned checksum, so
  the 2026-12-3 table rides through unchanged. Nothing to change.
- **Merge order:** refresh run 47586649982 was dispatched on `6819347`, and the
  publisher refuses a producer commit that does not contain current `master`.
  Merge this after that run has published and its candidate is merged or
  closed, then rebase and run `node ci/manifest.mjs fix`.

## 2026-12-05 · [Claude] Refresh: the validator keeps the shared climate files (America/Phoenix)

- **Failure:** refresh run
  [47555756163](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/47555756163),
  dispatched on `master` `a9928fb` at 11:47, built the candidate in 3 h 51 min
  and failed 27 min into `validate_candidate`, at "Generate and independently
  verify exact candidate", in `scripts/test_helpers.R`: `Error in if (nrow(s)
  != 1L) return(NULL) : argument is of length zero` (`clim_card ->
  climate_driver_test -> climate_setting`). The publisher was skipped, so the
  review branch did not move.
- **Cause:** "Materialize candidate in clean validator checkout" deletes
  everything under `data/` and `data-sample/` and unpacks the producer
  tarball (103 members). `data/climate.rds` and `data/driver_priors.csv`, the
  suite's shared driver-card inputs (`a2993ca`), are committed and no refresh
  script writes them. The candidate had neither, and `climate_load()`
  returned `NULL`. The manifest and stamp writers had already passed on that
  tree (125 manifest files instead of 127, 129 payload files instead of 131).
  The publisher wipes and unpacks the same way, so a published candidate would
  have deleted both files and the climate card with them. Every other
  committed file under `data/` and `data-sample/` is produced, rebuilt by the
  validator or written by the stamp writer (`bundle_schema.json` survives
  because `bundle_bird_data.R` writes it).
- **Reproduced:** the run's own `produced` artifact unpacked over `a9928fb` on
  the Mac gives the same error.
- **Change (`3b6ca52`, PR #17):** the validator refuses a producer tarball that
  holds either file, restores both from the producer revision (`git restore
  --source=HEAD --worktree`) and checks each against its committed blob. The
  publisher refuses, with a run-summary line, a validated candidate in which
  either file is missing or differs. `scripts/lib/shared_inputs.R` lists the
  two files and holds one check (present, a regular file, git blob equal to
  HEAD's) that `write_manifest.R`, `write_release_stamp.R` (write and verify
  modes), `verify_manifest.R` and `verify_bundle.R` run; the two manifest
  scripts also require both files in the manifest. `test_helpers.R` names the
  missing climate record instead of failing inside the card,
  `test_release_stamp.R` proves write mode refuses a changed or missing file,
  and `test_pipeline_fixture.sh` points the check at the repository it copies
  from (`BIRD_SHARED_INPUTS_REPO`). No published file changed (release
  instance `sha256:52b80e47...`, 131 payload files).
- **Commands and outcomes** (macOS, R 4.5.2 aarch64, 2026-12-05; the run's
  three artifacts over `3b6ca52`, every command of the validator job except
  where noted below): the materialize step restored both files byte-identical
  to HEAD (SHA-256 `ef722321...` and `7c6b8111...`); `verify_raw_candidate.R`
  passed; the derived-index rebuild ran twice with identical hashes; the stamp
  wrote and verified `sha256:9730e9fd...` over 131 payload files;
  `test_helpers.R` (207 checks), the privacy, environment, batching, parity,
  oracle and stamp tests, `verify_bundle.R` (47 sites, 26,365 valid counts,
  24,509 point-years, the same as `master`), `verify_manifest.R` (127 runtime
  files), the boot one-liner (`CLIM` loaded for 47 sites),
  `test_server_runtime.R`, `node --check`, `bash -n`, `git diff --check` and
  `ci/boot.sh` passed. The release tarball holds both files (113 members). A
  publisher dry run (member check, wipe, unpack, guard, `git add`; no commit,
  no push) staged both at the blobs on `master`. `BOOT_PORT=7432 bash
  ci/local.sh` on the branch passed in 5 min 32 s. Negative controls: each
  guard and script failed by name on a deleted `climate.rds`, a one-byte
  change to `driver_priors.csv`, a producer tarball holding `climate.rds`, and
  a release tarball missing or altering either file.
- **Could not run here:** `write_manifest.R` passed its shared-input checks and
  stopped at its package gate (the Mac's geospatial packages are not the
  pinned set). The committed manifest's package records and `node
  ci/manifest.mjs fix` stood in for the prestamp and final manifests.
  `verify_env_candidate.R` failed its exact comparison on the Mac (67 columns
  over 47 sites differ by at most 1.1e-13 with the same NA pattern; this R
  build has no long double) and passed with a 1e-12 copy; the exact oracle
  passed in Actions on the same artifact. No NEON request, no token.
- **Siblings (read only):** Small Mammal, Ground Beetle and Plant Phenology
  build in the checkout and pack the whole `data/`; Mosquito's validator
  removes only named producer files; Plant Diversity promotes named paths and
  its publisher copies the whole validated `data/`. All five carry both files
  through. Small Mammal (run 47537336561) and Plant Diversity (run
  47556769286) passed after their climate files landed, with identical blobs
  on their review branches. The December Mosquito and Ground Beetle passes
  started before their climate commits and prove nothing about these files.
- **Residual risks:** a deliberate update to either shared file must be
  committed before `node ci/manifest.mjs fix`, because the restamp compares it
  with HEAD. A new committed input that the producer does not write must be
  added to `scripts/lib/shared_inputs.R` and to both workflow lists in the
  same PR. This run's candidate differs from `master` only in
  `meta$full_source_content_sha256` (all 47 site bundles and the demo) and the
  matching receipt field: the bird tables, evidence projections, row counts
  and verified totals are identical. The artifacts cannot say whether NEON's
  full download or the producer's package set moved, and the next refresh
  will publish such a provenance-only candidate unless it settles.
- **Next action:** merge PR #17. Then a person deletes
  `automation/breeding-birds-release-2026` (still `a94a31c`, superseded per
  the 2026-12-04 entry) or points it at the new `master`, because a bot push
  that changes workflow files there is refused (run 39691408336). Then
  dispatch `refresh-data.yml` from `master`.

## 2026-12-04 · [Claude] CI: the suite `check` and `live` workflows (America/Phoenix)

- **Change:** `ci.yml` and `post-deploy.yml` are replaced by the suite's
  `check.yml` and `live.yml` and the `ci/` folder (`ci/README.md`). This app's
  tests are in `ci/test.sh`, in the old order. `refresh-data.yml` is unchanged.
- **Manifest:** file checksums are compared with the files, and package records
  by name, version and source only, so a code change no longer fails its first
  run waiting for a CI-built manifest. `node ci/manifest.mjs fix` runs
  `scripts/restamp_release.sh` first (PRE_FIX), which rewrites
  `data/release_stamp.json` and `docs/release.json`; on an unchanged tree it
  leaves `git status` clean.
- **Release stamp:** `check` still verifies the committed stamp against the
  committed files and the committed manifest's package records. The second
  verify, against a manifest rebuilt in CI, is gone: it hashed install metadata.
- **Dropped:** the OpenBLAS probe, the R parse and `node --check` and `bash -n`
  lines (shared steps), the offline source of `global.R`, `ui.R` and `server.R`
  (`ci/boot.sh` starts the app), the manifest rebuild and byte comparison, the
  final `git diff`, and the weekly scheduled production check.
- **Local proof:** `bash ci/local.sh` passed on macOS in 3 min 40 s.

## 2026-12-04 · [Claude] Polish: refresh bootstrap, suite registry, phone charts, poster route, README (America/Phoenix)

- **Scope:** the December polish brief for Breeding Birds (prove it works, fix
  what is broken, the refresh loop, simplify, polish, em dashes) plus the
  repository addendum (README walkthrough with fresh screenshots, hygiene).
  Branch `polish/2026-12-cleanup`, stacked on PR #8's head `adb3553`, so it
  merges after #8. Source identity unchanged: `DP1.10003.001`, `RELEASE-2026`,
  DOI `10.48443/v6hs-mx57`. No statistic, estimator, QC rule, data schema or
  bundle changed.
- **Refresh loop:** scheduled run
  [46823937967](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/46823937967)
  (2026-12-02) failed in `produce_candidate` at "Bootstrap checksum-pinned pak":
  `scripts/install_pinned_pak.sh` downloaded a fixed pak filename from r-lib's
  rolling stable index, and pak 0.11.2 replaced 0.11.1 there on 2026-11-08, so
  the URL returned 404 and every CI and refresh run since stopped at install.
  `2858bde` first fetched the same 0.11.1 build from GHCR by digest (green in
  Actions, run 47456934351). The lead's suite ruling of 2026-12-04 replaced
  that: `2322159` lets `setup-r-dependencies` install pak (`pak-version:
  stable`), as every sibling does, and removes the script and its two reverify
  steps. The fix reaches the schedule only when it is on `master`.
- **Review branch:** `automation/breeding-birds-release-2026` holds `a94a31c`
  (2026-11-02, built by `master`'s pre-#8 producer from `67b3b39`; ahead 1,
  behind 0, 53 files, provenance-only against `master`). PR #8 already carries
  run 40349960545's validated candidate from the new producer, so this branch
  is superseded: close it, do not merge it.
- **App fixes:** Leaflet remove guard (`282618d`, the `_leaflet_pos` page error
  on change site); ten-app suite registry in the footer and About (`9b24d94`);
  Chao2, coverage and accumulation computed once per site (`7853594`, Community
  11.6 s to about 2.6 s at SRER); no space before punctuation after inline tags
  (`70ac724`); phone layouts for the top-species and distance charts
  (`d315a07`); the full font stack in plotly (`90c4943`); phone picker row,
  temperature toggle spacing and dark Overview doors (`b4e23fa`); the poster's
  Atlas route wraps inside the poster at every width (`eb6d4bb`); "1 observer
  represented" (`c6d7e08`).
- **Release identity:** `88294c3` restamps the code-only payload change:
  release instance `sha256:56d8a047...` becomes
  `sha256:4ec4d48f7e76cd170d245498325fc8c60ad9e0153b88090a0be7e00c4e591f16`
  over 126 payload files; receipts and the manifest's dependency contract are
  unchanged; manifest.json gains seven new MD5s only (terra 1.8-50,
  neonUtilities absent). `3d0a5ea` then promotes CI's regenerated manifest and
  restamps (see "CI and the pinned runtime"): release instance
  `sha256:3cb89bdd0e020f98e93837b2a3dce38279e6e8373e9abde071f05106a65e5598`,
  same payload hash and receipts.
- **Repo:** README rebuilt on the Small Mammal pattern with ten screenshots in
  `assets/` (outside the manifest and the payload); `.gitignore` adds
  `rsconnect/`, `.claude/settings.local.json`, `/scratch/`, `*.log`; the blank,
  unreferenced `docs/og-image.png` removed; `docs/data-bundling-pattern.md`
  points at this repo's real scripts and refresh flow.
- **Commands and outcomes (macOS, R 4.5.2, 2026-12-04):** every CI gate run locally passes: parse of all R sources,
  `node --check`, `bash -n`, `check_custom_message_handlers.mjs` (4 handlers),
  `check_cover.mjs`; `scripts/test_helpers.R` 167 checks; privacy, environment
  (helpers, batching, 47-site producer parity, oracle) and release-stamp tests;
  stamp verify (`sha256:4ec4d48f...`, 126 payload files); `verify_bundle.R`
  (47 sites, 26,365 valid counts with 66 supported zeros, 24,509 point-years);
  `verify_manifest.R` (122 runtime files); offline source;
  `test_server_runtime.R`; `test_report_pdf.R`; `test_pipeline_fixture.sh
  character|double`; `git diff --exit-code` on generated paths. actionlint 1.7.12
  reports only four shellcheck info/style notes on unchanged workflow lines.
  Suite lint: 0 yellow, 1 red (L16, the playbook stub that PR #9 replaces). The
  manifest was not regenerated locally (local packages differ from the pinned
  runtime); CI regenerates it and requires the committed bytes. After
  `3d0a5ea`: stamp verify (`sha256:3cb89bdd...`), `verify_manifest.R`,
  `test_release_stamp.R`, `verify_bundle.R`, `test_server_runtime.R` and the
  offline source check pass again.
- **Browser walk (Playwright, Chromium):** SRER by map, PUUM by the browse list, HARV by the
  State and Site menus, at 1440x900 and 375x812: every tab, zero page or console
  errors, no horizontal overflow, the menus name the loaded site each time, all 11
  downloads produce files (site audit 5.98 MB), the QC flag opens by keyboard and
  its CSV holds 24 rows. Page title and `lang` present; release instance
  `sha256:4ec4d48f...` in the head. Local cold load of SRER 12.0 s (6.3 s once
  its preparation is cached); Community insights settle in about 2.8 s. The live
  Connect app (still `master` `67b3b39`, release `sha256:243036a9...`) loaded SRER
  in 25.8 s on desktop; its page has no title or `lang` yet (fixed by #8).
- **CI and the pinned runtime:** run 47456934351 (`44d5c95`, cold cache)
  failed at "Reverify release identity against generated manifest contract":
  setup-r listed live CRAN beside the 2026-07-15 snapshot, and pak took the
  newest version of the versionless direct packages (shiny 1.15.0 from
  2026-11-20 plus its new import watcher 0.2.0; rsconnect 1.12.0 as the
  manifest writer). `d5177bc` pinned `shiny@1.14.0`; the lead's ruling rejects
  reactive pins, so `d942099` reverts it, and `2322159` sets `cran:` to the
  workflow's dated snapshot on all three setup-r steps (CI, refresh producer,
  refresh validator) and rolls the three cache namespaces. The July snapshot
  predates neonUtilities 4.0.2, the version the committed receipts record, so
  the producer takes that tarball from CRAN's archive, as terra already comes;
  a pak lockfile check on an empty library resolved all 45 producer and 99
  validator packages from the snapshot, those pinned URLs, or R's own
  recommended packages. Run 47462878916
  (`2322159`) then installed cleanly and failed only at the identity check:
  its manifest differed from the committed one in glue's `Built` (Posit
  rebuilt the 1.8.1 binary on 2026-12-01) and in plotly 4.12.0's pak install
  metadata, with no package added, removed or re-versioned. Under the ruling,
  `3d0a5ea` promotes that manifest byte for byte and restamps; the only manifest
  line the restamp changes is the checksum of `data/release_stamp.json`.
  Connect installs from the committed manifest, so the deploy itself never
  depended on CI's runtime.
- **Residual risks:** the refresh producer's new install path (stable pak,
  snapshot-only repos, neonUtilities 4.0.2 from the archive URL) has not run in
  Actions yet; the local walk ran on bslib 0.12.0 and plotly 4.12.1, while the
  deploy pins 0.11.0 and 4.12.0; the poster label now wraps to two lines at
  1440 px by design.
- **Next action:** Tim merges PR #8 and this PR once this PR's exact-head CI is
  green (this branch carries #8's commits; #8 alone would turn `master` CI red
  at the old pak bootstrap). The production smoke must then show release
  instance `sha256:3cb89bdd...` on Pages and Connect. Close issue #10 and
  delete `automation/breeding-birds-release-2026`, then dispatch
  `refresh-data.yml` once to prove the producer install end to end (next
  scheduled refresh 2027-01-02).

## 2026-10-26 · Audit wave 2 finish: incidence/index split, PUUM read-as-one rule, wren's rulings, PDF report (America/Phoenix)

- **Scope:** the finish ledger's Breeding Birds row (Tim, 2026-10-22): finish PR #8;
  the real PUUM fix as a parser rule with wren's sign-off that restores the common
  target of 90; the L12 path; the PDF report; every appendix finding in this repo;
  the cross-cutting list. Source identity unchanged: `DP1.10003.001`,
  `RELEASE-2026`, DOI `10.48443/v6hs-mx57`. Work runs on Opus 5.5 at max (Fable
  capped), workers on Opus 5.5 at medium.
- **Revisions:** base `master` `67b3b39`; PR #8 branch `fix/birds-wave2-audit-2026-10`
  advanced by fast-forward from `452998c` to `00eed7c` (split `1582f16`, shell and
  pipeline merges, helpers `1541141`, parser rule `a822497`, PDF `71a3045`, display
  `9fa295b`, review fixes `00eed7c`).
- **Science:** incidence no longer needs a count; the index needs
  `cluster_size_state` `recorded` or `blank_read_as_one`. wren's rule reads a blank
  count on a bird record as one bird only in listed site-years (PUUM 2018, 2021,
  2024) that keep the signature (blank on at least half of bird records, recorded 1
  on fewer than half of sizes); the producer stops if a listed year loses it and
  reports unlisted blanks for review. Producer, raw oracle, bundle oracle and
  runtime derive the state independently. Site index and cross-site tables gain
  read-as-one counts; cross-site `mean_ubiquity` uses points counted since 2018.
  Also wren's accumulation verdict, Chao2 gate, Bonett-Wright interval and exact
  permutation p, protected-species caveat and issue-log notes, all on the page and
  in the new two-page PDF report.
- **Commands and outcomes (macOS, R 4.5.2):** `scripts/test_helpers.R` 166 checks
  pass; `scripts/test_server_runtime.R`, `scripts/test_report_pdf.R` (7 renders,
  two pages each, no literal NA), privacy, environment and stamp tests pass;
  `bash scripts/test_pipeline_fixture.sh character|integer|double` pass, including
  the producer refusing PUUM 2018 once its recorded sizes are all 1; suite lint 0
  red, 0 yellow.
- **Real-data rehearsal:** NEON-shaped raw tables rebuilt from the committed
  bundles for all 47 sites, then the branch producer, raw oracle, derived rebuild
  (byte-identical twice), scratch stamp, bundle oracle, runtime, helpers and PDF.
  All pass. PUUM 2018 blank on 268 of 355 bird records with recorded 1 on 5 of 87
  sizes; 2021 369 of 380 and 2 of 11; 2024 360 of 377 and 2 of 17; no unlisted
  blank anywhere. PUUM: 90 valid counts, 0 supported zeros, 45 point-years,
  9 species, Chao2 9 (Q1 1, Q2 0; gated by Q2 < 3), birds per count 12.63 with 881
  of 1,137 birds read as one. Network: 26,365 valid counts (66 supported zeros),
  24,509 point-years (60 zeros), common target 90, rarefied richness equal to
  master at 46 of 47 sites. Temperature against rarefied richness rho 0.351 (95%
  CI 0.05 to 0.59), against the index 0.48 (0.20 to 0.69), n = 45. Accumulation:
  15 still rising, 29 levelling off, 3 nearly flat. Chao2 gated at 7 of 47 sites.
- **Final review (Opus 5.5 at max, one round):** no disagreement among producer,
  oracles and runtime; four tampers fail closed. Fixed in `00eed7c`: two sentences
  of wren's text missing from the released schema string (now asserted), an NA in
  the caveat when other detections lack a count, an overclaim in About, codebook
  wording, a slow exact p at n = 9, `p = 0.00` at n = 6, a per-0-counts text, an
  NA state guard, the PDF's coarse share, integer site-index types. Recorded for
  wren: cross-site `mean_ubiquity` averages over species seen at points counted
  since 2018 (wren's own computation), while the site board keeps a species seen
  only at retired points at 0%.
- **Refresh:** run [40349960545](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/40349960545)
  on `00eed7c1a135185a2e34ec9558f5a7984374faf7` (UTC): `probe_token` and
  `release_watch` passed (one change-log warning, entry 110504: DELA operations
  ended in fall 2025, already in the design notes); `produce_candidate` 15:30:30
  to 19:42:47 printed PUUM's three signature lines (268/355 with 5/87, 369/380
  with 2/11, 360/377 with 2/17) and no unlisted blank; `validate_candidate`
  19:42:50 to 21:08:26: raw oracle reconciled all 47 bundles, derived rebuilds
  byte-identical, common target 90, 166 helper checks, bundle oracle 26,365 valid
  counts (66 supported zeros) and 24,509 point-years (60 zeros), release instance
  `sha256:56d8a047bd148b64335862f9482a8b54afa2ca7a33e57fbece5a0e0ff6d831ed` over
  126 payload files, content key changed; `publish_candidate` 21:08:29 to
  21:08:40 passed this time (110 artifact members inside the four publishable
  paths) and pushed `automation/breeding-birds-release-2026` to the bot's commit
  `33b6db8` (parent `00eed7c`, 55 files), and opened issue #10.
- **Adoption:** `33b6db8` is merged into PR #8 (`4d6f592`) instead of copying
  bytes, so the bot's provenance stays in history. Local gates on the merged
  tree: stamp verifies to `sha256:56d8a047...`, exact manifest (122 runtime
  files), bundle oracle, app source, Shiny lifecycles, 167 helper checks (with
  wren's 47-bundle band sweep) and the PDF test with PUUM all pass. The adopted
  bundles give exactly the rehearsal's numbers above.
- **Residual risks:** the read-as-one listing is a reviewed judgment that a later
  release could invalidate (the signature gate stops the refresh if so); the
  monthly five-hour re-fetch stays until the doctrine owner rules on
  `skip_download`.
- **Next action:** Tim merges PR #8 once its exact-head CI is green; the
  production smoke must then show release instance `sha256:56d8a047...` on Pages
  and Connect. Then close issue #10 and delete
  `automation/breeding-birds-release-2026` (fully merged by #8).

## 2026-10-21 · Audit wave 2: PUUM cluster withdrawal, QC keyboard, title, SRER default, QC floors, registry, producer pin, release watch (America/Phoenix)

- **Scope:** NEON suite audit 2026-10-18 items 16 (PUUM false zeros), 21 (page
  title and lang), 23 (QC flags unreachable by keyboard) and the Wave 2 Breeding
  Birds line (SRER default, MAD floors on the two dead QC flags, neonUtilities pin,
  RELEASE-2027 watch, in-app suite registry, keepInView). Source identity is
  unchanged: `DP1.10003.001`, `RELEASE-2026`, DOI `10.48443/v6hs-mx57`.
- **Revisions:** base `master` `67b3b3989a004c9a4b59444657bd8e261d6d8093`
  (after PR #7); branch `fix/birds-wave2-audit-2026-10`.
- **Item 16 stopgap (science):** a protocol-OK count with no eligible detection
  but at least one otherwise-eligible species detection lacking a positive integer
  `clusterSize` is withdrawn: `valid_count = FALSE`, new visit column
  `count_hold_reason = "detections_without_cluster_size"`, outcome `unavailable`,
  out of every denominator. Implemented independently in
  `scripts/bundle_bird_data.R`, `scripts/verify_raw_candidate.R` (raw oracle) and
  `scripts/verify_bundle.R` (public-ledger oracle), plus a runtime fail-closed
  check in `bird_validate_visits()`. Schema stays v4 with two additive columns
  (`visits.count_hold_reason`, detection `clusterSizeRaw`) and a new
  `valid_visit_rule` string. `fetch_bird_all.R` writes an aggregate per-site
  clusterSize line (rows, class, NA, blank, non-numeric) to the step summary.
- **UI and QC:** `title = "NEON Breeding Bird Explorer"` and `lang = "en"` replace
  the ignored `window_title`/`fillable` arguments; one delegated Enter/Space
  handler on `.qc-flag-click` (preventDefault, ignores key repeat, synthetic
  click); the picker opens on AZ / SRER; the under-effort flag floors its scale at
  `max(MAD, IQR/1.349, 0.5)` visits and the flock flag at
  `max(MAD, IQR/1.349, log(2)/2)` on the log scale with a cap of
  `log1p(max(10 x median, p99.5))`; a ten-app "NEON Explorer Suite" card in About
  (links match Small Mammal's registry). No map in this app sets `keepInView`, so
  that line needs no change here.
- **Producer:** `neonUtilities@4.0.2` pinned in the producer install (cache key
  rolled to `...-neonutilities-4.0.2-v3`), a `>= 4.0.1` floor in the fetch, and a
  separate `release_watch` job that reads NEON's anonymous product metadata and
  raises a named warning plus a step-summary line when a release newer than
  `BIRD_RELEASE` is listed. It never changes the pinned build. Checked live today:
  newest listed release is `RELEASE-2026`.
- **Local commands (macOS, R 4.5.2) and outcomes:**
  `scripts/test_helpers.R` 137 checks passed (128 before; new fixtures cover the
  flock and under-effort reachability, equal-effort silence, and the withdrawn
  count validator; the QC fixtures fail against the old helpers);
  `test_bird_evidence_privacy.R`, `test_release_stamp.R`, `test_env_helpers.R`,
  `test_env_batching.R`, `test_verify_env_candidate.R` passed; the CI static
  block, `check_custom_message_handlers.mjs`, `check_cover.mjs`, `git diff
  --check` passed; `test_server_runtime.R` passed with a new guard that renders
  the page for `<title>` and checks the page object's `lang` attribute (it is
  `NULL` on the old UI, so the guard fails there); `actionlint` reports only the
  four pre-existing shellcheck notes. Expected failure, observed: the branch
  `verify_bundle.R` rejects the committed bundles at the schema valid-visit rule
  until the refresh rebuilds them, and the committed manifest and stamp do not
  cover the changed runtime files. CI on the code PR head is therefore red by
  design; the automation candidate from the refresh is the mergeable head.
- **Rehearsal:** a scratch copy of the committed bundles was transformed with the
  new rule (raw token approximated from the parsed value), derived indexes were
  rebuilt, the scratch stamp rewritten, and the branch `verify_bundle.R` passed:
  26,314 valid counts (66 supported zeros) and 24,490 supported point-years (60
  supported-zero point-years), against 26,365 / 117 / 24,509 / 79 on master. Only
  PUUM changed (51 counts withdrawn). Tampering one withdrawn PUUM count back to
  valid was rejected. The Shiny lifecycle passed on the rehearsal.
- **PUUM before / after (rehearsal; confirm on the refresh candidate):** valid
  counts 90 / 39; supported-zero counts 51 / 0; richness 6 / 6; Chao2 7.5 / 7.5
  (Q1 3, Q2 1); birds per count 2.84 / 6.56. Richness and Chao2 do not move
  because the held detections still cannot enter incidence; that is the next step.
- **Network side effect:** PUUM was the 47-site minimum, so the common
  rarefaction target falls from 90 to 39 valid counts. Every site's rarefied
  richness drops (median 10.7 species, max 18.2; SRER 67.0 to 54.3); rank
  agreement 0.988; the temperature Spearman stays 0.351 (n = 45). Raised to the
  lead before dispatch.
- **Browser check (local Shiny, 1440 and 375 px):** tab title and `lang` correct,
  no `window_title` body attribute; picker on AZ / SRER; Cactus Wren at SRER now
  shows the under-effort flag on 24 detections; Space and Enter on the focused
  flag open the inspector with the default prevented, key repeat ignored; the
  registry renders nine 44 px links and one column at 375 px with no horizontal
  overflow.
- **Independent review (Opus 5.5 at max; the Fable reviewer hit the account's
  Fable limit):** a synthetic 47-site raw fixture through the real producer,
  sanitizer, raw oracle and per-site bundle oracle found no disagreement and no
  validator failure, across clusterSize stored as double, integer and character,
  with all tamper cases caught. Fixed after review, all outside the release
  payload: the fetch summary now reports NA, blank or non-numeric clusterSize
  (not only NA); the release watch degrades to a warning on an unparsable or
  empty release list instead of failing the run; the `lang` guard checks the
  page attribute, because `save_html()` always writes `lang="en"`. Deferred: the
  flock-floor comment in `R/bird_helpers.R` calls `log(2)/2` half the 1-to-2-bird
  step (on the log1p scale it is half a doubling of 1 + flock size); it is a
  payload file, so it waits for the next refresh. Calibration notes for wren: the
  flock flag now fires in 91 of 238 species-site units (up to 15% of a unit's
  detections; for singleton-counted species it means more than about 10 birds),
  and the under-effort flag at 19 of 47 sites, including borderline points
  (LENO 11 visits against a median of 13, WOOD 6 against 9). Both follow the
  audit's specified formulas. `neonUtilities@4.0.2` is version-pinned but still
  comes from live CRAN (published after the dated snapshot); a dated Posit
  Package Manager URL pin would match the geospatial pins.
- **Residual risks:** the raw oracle path was not executed locally (no token);
  the rehearsal approximated `clusterSizeRaw`; richness, Chao2 and the index at
  PUUM still come from the 39 clean counts; the in-app registry duplicates Small
  Mammal's list by hand.
- **Refresh run [39691408336](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/39691408336)
  on `d81e99fb7093d2c31bacf060c81395f67d65ec2e` (UTC):** `probe_token` and
  `release_watch` passed; `produce_candidate` passed 2026-10-21 23:08:26 to
  2026-10-22 03:13:48 (pinned `neonUtilities@4.0.2` installed); `validate_candidate`
  passed 03:13:51 to 03:53:30: the raw oracle reconciled every visit and detection
  in all 47 bundles, both derived-index rebuilds were byte-identical, the full
  bundle oracle reported 26,314 valid counts (66 supported zeros) and 24,490
  supported point-years (60 supported-zero point-years), the common target is 39
  counts, 137 helper checks and the Shiny lifecycles passed, and the release
  instance is `sha256:8167a297d2594bcd88b39162b4ebae0470267e330a8bd212e9067f404d10a6ae`
  (121 runtime files, 91 pinned packages). The producer log reports PUUM at 39
  valid counts, 0 supported zeros, 26 point-years, 0 zero point-years and 6
  eligible species, exactly the rehearsal values. Validated artifact
  `breeding-birds-release-2026-d81e99fb...`: 57,322,420 bytes, digest
  `sha256:86155d9d8d48ecafc90ad3c4a1dd6dc8e8fb1231fd3a820cdbac632350fbcda7`,
  expires 2026-10-29 03:53 UTC.
- **Publish failure:** `publish_candidate` built candidate `238571e` (57 files)
  but GitHub rejected the push: the `GITHUB_TOKEN` cannot create or update a
  workflow file without the `workflows` permission, and the candidate's history
  carries this branch's `refresh-data.yml` change while the remote review branch
  still held `e97e56c` (the audit's byte-identical October no-op). No branch or
  production byte changed. The fix that keeps the bot's provenance path is to
  point the review branch at `d81e99f` first (a lease-protected force push over
  `e97e56c`), then re-run only the failed publish job, so the bot's push adds the
  data commit alone. That force push needs Tim's approval and was not made.
- **clusterSize evidence (producer log, aggregate only):** neonUtilities returns
  `clusterSize` as an integer column at every site, with NA and never blank or
  text. PUUM has 1,038 NA in 1,153 rows (90%). Other sites carry NA too (for
  example BONA 2,103 of 5,848), but there those rows do not withdraw counts. So
  the app's own parsing loses nothing.
- **Why PUUM's counts are blank (bundle and protocol evidence, 2026-10-22):** at
  SRER, BONA and HARV every NA `clusterSize` row is an empty-minute line with no
  taxon and no method. At PUUM 895 NA rows are species-rank detections with a
  known method (ʻApapane 494, ʻŌmaʻo 132, Hawaiʻi ʻAmakihi 122), spread over 2018
  (280), 2021 (382) and 2024 (376), while the recorded PUUM values are almost
  never 1 (1: 9, 2: 32, 3: 39, 4: 23, 5 or more: 12). NEON protocol
  NEON.DOC.014041 Rev L (2024-04-17, change ECO-07079) says the cluster size of a
  non-clustered bird is always 1 (SOP B) and records a clarification to enter
  the number of individuals for every observation, even when it is not a
  cluster; its field steps still say to record cluster information if
  available. The NEON user guide (Rev G) and the product change log say nothing
  about PUUM. Reading: PUUM crews entered a cluster size only for groups and left
  single birds blank at source; this is not a parsing loss.
- **Exploratory PUUM numbers for the next step (not shipped):** with incidence
  no longer requiring a count, all 90 counts are positive (0 supported zeros),
  richness is 9 (adds Cardinalis cardinalis, Cettia diphone, Lophura
  leucomelanos), Chao2 9 (Q1 1, Q2 0), and the network rarefaction target
  returns to 90. Birds per count would be 12.63 if a blank PUUM count is read as
  one bird, against 6.56 under this stopgap (recorded clusters over the 39
  remaining counts) and 2.84 before it; so the stopgap's PUUM index still
  undercounts. Reading a blank as one bird is imputation, which the contract
  forbids today, so it needs wren's rule text and the lead's approval.
- **Candidate adopted onto PR #8:** commit `5dd7324` copies the validated
  artifact's 106 files byte-for-byte (57 change: all 47 site bundles, the site,
  cross-site and search indexes, both receipts, the schema, the demo bundle, the
  stamp pair and the manifest; the same change the bot's rejected commit had).
  Tarball sha256 `f640bf7c2470f4046ab2fc2323eba7df18f611217e61fdbf5a6fae9731ab97fe`.
  Local gates on those bytes: the stamp re-verifies to release instance
  `sha256:8167a297...` over all 125 payload files (so the download is intact and
  the later non-payload commits change no payload byte), the exact manifest
  (121 files), the bundle oracle (26,314 / 66 / 24,490 / 60), the Shiny
  lifecycles and 137 helper checks pass. PUUM from the candidate bundles: valid
  counts 39, supported zeros 0, richness 6, Chao2 7.5 (Q1 3, Q2 1, T 39), birds
  per count 6.56, coverage 0.936; 51 counts carry `detections_without_cluster_size`
  and 8 otherwise clean rows on them sit in held as `detection_on_unusable_visit`.
  Rarefied richness at all 47 sites equals the rehearsal; common target 39;
  temperature Spearman 0.351 (n = 45). The automation review branch was not
  touched (still `e97e56c`); seeding it is optional now.
- **Next action:** Tim reviews and merges PR #8 once its exact-head CI is green;
  Connect then republishes from `master`, and the production smoke must show
  Pages and Connect serving release instance `sha256:8167a297...`. Then the next
  step is the enters_incidence / enters_index split (restores PUUM richness 9 and
  the target of 90), with an explicit wren/lead decision on PUUM's index: NA with
  a stated reason, or blank read as one bird under a documented PUUM recording
  rule. Until then, PUUM's birds-per-count headline is an undercount.

## 2026-08-05 · bslib manifest-producer drift hardening (America/Phoenix)

- **Trigger/evidence:** the reviewed Birds manifest records exact `bslib`
  `0.11.0` from the dated 2026-07-15 RSPM lane. Confirmed Small Mammal and
  Vegetation Structure runs proved that a versionless `bslib` request now
  resolves `0.12.0` from moving `https://cran.rstudio.com`; that same drift would
  make Birds' exact manifest/release-stamp gate fail closed.
- **Repair:** pinned `bslib@0.11.0` in both manifest-producing installs:
  `Validate Breeding Birds` in `.github/workflows/ci.yml` and the independent
  validator in `Propose immutable NEON breeding-bird refresh`. Rolled only their
  dependency-cache namespaces to
  `breeding-birds-geo-closure-pak-0.11.1-bslib-0.11.0-v3` and
  `breeding-birds-validator-geo-pak-0.11.1-bslib-0.11.0-v3`; the fetch-only
  producer cache and every post-deploy lane remain unchanged.
- **Withheld pre-fix run:** refresh run `31066272814` started from pre-fix source
  `7356483cf8c96e232d68e38dae27249ac9fb290f`. It is diagnostic evidence only and
  must not publish the final release candidate even if every job finishes.
- **Validation/scope:** Ruby safe-loaded both workflow files; static assertions
  proved an exact `bslib@0.11.0` pin and fresh cache in each manifest producer,
  no remaining versionless manifest lane, and the retained manifest's exact
  `bslib` `0.11.0`. `scripts/write_manifest.R` parsed and `git diff --check`
  passed. No gate, science, data, runtime, manifest, Pages, Connect, or Driver
  artifact byte changed. Decision: **SUITE-PLATFORM / NONE / NO DRIVER BYTE
  CHANGE**.
- **Next action:** rerun the immutable refresh from the corrected exact head,
  review only its `breeding-birds-release-2026-<corrected-source-sha>` artifact
  and `automation/breeding-birds-release-2026` candidate, and keep every artifact
  from `31066272814` superseded.

## 2026-08-05 · Cover badge removal source handoff (America/Phoenix)

### Scope and authority

- Clean source baseline: `origin/master` at
  `07c852c2ed56357b39fb0315ecca1f12ebff962b`; local source branch:
  `codex/birds-remove-visible-art-badge`.
- Removed only the visible editorial-illustration caption from the Pages Living
  Poster and its in-app counterpart. The descriptive image alt text, local
  responsive artwork, `docs/ART-PROVENANCE.md`, release scope, detection-index
  limitation, and all scientific/data bytes remain unchanged.
- Removed the now-dead caption CSS. `scripts/check_cover.mjs` now requires the
  Pages/app badges and caption CSS to remain absent while continuing to verify
  the accessible descriptions, byte-identified provenance, and scientific
  limits. `AGENTS.md` now records that the illustration/data boundary is durable
  provenance, not a required visible cover badge.

### Local evidence and release boundary

- Passed: `node scripts/check_cover.mjs`, `node --check www/app.js`,
  `bash -n scripts/post_deploy_smoke.sh`, and `git diff --check`.
- Diagnostic R 4.5.3 checks passed all 128 bird-helper assertions, the schema-v3
  privacy/evidence contract, environmental helpers and batching, full 47-site
  direct/sharded producer parity, the independent environmental candidate oracle,
  and the adversarial deterministic release-stamp fixtures.
- The authoritative `manifest.json`, `data/release_stamp.json`, and
  `docs/release.json` were deliberately not rewritten on the macOS R 4.5.3 host.
  Repository policy requires their prestamp/write/final/verify sequence in the
  pinned R 4.5.2 / Ubuntu 22.04 validator, so this source handoff is not yet a
  deploy candidate and production remains unchanged.
- Next action: push the exact source commit, manually run **Propose immutable NEON
  breeding-bird refresh** on that ref, review the generated
  `automation/breeding-birds-release-2026` candidate, and merge only its green
  exact head. The merge makes Connect republish watched `master`; the
  `Verify Breeding Birds production` workflow must then prove Pages marker
  `breeding-birds-poster-v1`, Connect marker
  `breeding-birds-release-2026-v1`, and the exact schema-v3 release ID. No push,
  merge, deployment, or live-production claim was made in this local pass.

## 2026-08-03 · Production closeout (UTC)

### Final status

Pass 7 is released. The exact validated candidate, recovery pull request, merge,
pinned CI, Pages deployment, and Pages/Connect semantic production smoke all
completed successfully. The merged production revision is
`97c3e4c25b69068c7d8b3d56bc3da3bc019e5097`; its tree is byte-identical to the
validated automation candidate. The final disposition is `CONTEXT / HOLD DRIVER
INGESTION / NO DRIVER BYTE CHANGE`.

## 2026-07-28 · Pass 7 foundation (America/Phoenix)

### Scope

Release/manifest and scientific-contract audit; opportunity-complete point-count
effort and supported-zero handling; static Living Poster on Pages and in the app;
responsive/accessibility QA; review-only data refresh; deploy and production gates.

### Baseline

- Repository default branch: `master`.
- Review branch: `codex/birds-pass-7`.
- Baseline revision: `76437b8a6c5d9a7cb5b2832888044b179165a91c`.
- Official primary source: Breeding landbird point counts `DP1.10003.001`,
  `RELEASE-2026`, DOI `10.48443/v6hs-mx57`, generated 2026-01-23.
- Canonical release roster: 47 sites including PUUM; the starting committed bundle
  and interface exposed 46 sites and omitted PUUM.
- Starting bundles derived effort from distinct detection-adjacent rows and did not
  retain a complete raw visit ledger plus supported/held point-year opportunities.
- Starting fetch used a moving date window rather than an immutable release and the
  workflow could accept a partial roster, tolerate environmental refresh failure,
  and push generated bytes directly to `master`.
- Starting manifest had eight tracked checksum mismatches and moving dependency
  repositories. There was no independent exact-manifest verifier, pinned CI, or
  semantic post-deploy health check.
- Context products for the release: air temperature `DP1.00002.001` at 47/47 bird
  sites, precipitation `DP1.00044.001` at 20/47, and plant phenology
  `DP1.10055.001` at 47/47. These are contextual joins, not bird measurements.

### Review-branch implementation

- Added repository governance and line-ending/binary-asset rules.
- Added pinned R 4.5.2 / Ubuntu 22.04 CI with dated 2026-07-15 package sources,
  deterministic OpenBLAS settings, static handler/asset gates, science fixtures,
  independent bundle verification, exact manifest verification, offline app source,
  and generated-byte equality.
- Added a fail-closed manifest verifier for the exact runtime file set, checksums,
  runtime roots, build-only package leaks, plotly version, and geospatial provenance.
- Added semantic production smoke checks for Pages marker
  `breeding-birds-poster-v1` and Connect marker
  `breeding-birds-release-2026-v1`.
- Replaced the unsafe refresh with a `BIRD_OUTPUT_ROOT` producer -> clean independent
  validator -> restricted publisher workflow. It verifies a complete staged artifact,
  rebuilds derived indexes twice for deterministic equality, and can update only the
  `automation/breeding-birds-release-2026` review branch, never `master`.
- Added `scripts/verify_bundle.R` as a mandatory release/opportunity/index oracle in
  both CI and the clean refresh validator. The workflow fails closed if it is absent.
- Rebuilt the public contract around schema-v4 physical-count visits, separate
  point-year audit opportunities, supported zeros, canonical parent/subspecies
  collapse, explicit method/minute/distance states, privacy-minimized raw evidence,
  and a fixed 2017–2024 cross-site/search window.
- Replaced lifetime comparative values in Search and the national picker with
  window-specific count-incidence fields. The independent bundle verifier now
  reconstructs every search taxon/site field and rejects pre-window taxa.
- Added the static generated Living Poster and local runtime assets used by Pages
  and the app, together with explicit illustration/data provenance and responsive,
  accessibility, semantic-marker, and local-asset gates.

### Verification status

All commands below were run from the repository root on the uncommitted review
worktree based at `76437b8a6c5d9a7cb5b2832888044b179165a91c`.

- `git diff --check` passed.
- `bash -n scripts/post_deploy_smoke.sh`, `node --check www/app.js`, and
  `node --check www/pincards.js` passed.
- `node scripts/check_custom_message_handlers.mjs` passed: all four registered Shiny
  handlers accept exactly one payload argument.
- `node scripts/check_cover.mjs` initially failed while the concurrent Pages copy
  still stated 46 sites. After reconciliation it passed the Pages/app structure,
  local-asset parity and dimensions, responsive order, accessibility hooks, and
  47-site scope gates.
- Ruby `YAML.parse_file` passed for all three workflows. Every workflow `run:` block
  was also extracted and passed `bash -n`.
- `git check-attr text eol diff -- AGENTS.md .github/workflows/ci.yml
  scripts/post_deploy_smoke.sh docs/index.html
  www/assets/birds-living-poster-v1.webp data/site_index.rds docs/og-image-v2.png`
  confirmed LF text policy and binary treatment for WebP, RDS, and PNG artifacts.
- Local R checks used
  `/Users/vgs/miniforge3/envs/msc-r/bin/Rscript` (R 4.5.3). The 128 helper
  contracts, bird-evidence privacy suite, environmental helper/oracle fixtures,
  release-stamp tamper suite, and parsing of all 30 R files passed. GitHub's pinned
  Ubuntu 22.04 / R 4.5.2 job remains authoritative for the final manifest and
  package identities.
- `actionlint` passed all workflows. Ruby parsed all three YAML files and every 32
  combined workflow `run:` blocks passed `bash -n`; JavaScript, cover, handler,
  shell, attribute, and `git diff --check` gates also passed.
- A fresh synthetic exact-roster rehearsal at
  `/private/tmp/birds-final-oracle.YskYFb` built and sanitized 47 schema-v4 site
  bundles, then independently reconciled every raw visit and detection. It produced
  188 valid physical counts (94 supported-zero counts) and 141 supported
  point-years (47 supported-zero point-years).
- The rehearsal rebuilt site, climate, cross-site, and Search artifacts twice with
  byte-identical SHA-256 results. The fixed-window Search contained 47 taxon-site
  rows for one 2017–2024 taxon and excluded the injected pre-2017-only American
  Robin. The full independent bundle oracle passed, including exact window fields,
  supported-zero conservation, a literal-unknown coarse taxon held fail-closed,
  and observed distances inside and outside the 0–200 m display limit.
- The synthetic app sourced offline and passed both the positive-site lifecycle and
  an opportunity-complete all-zero lifecycle. Its report retained an explicit
  `site_summary` row. Tampering with `n_bouts_recorded` or a Search `year_min`
  caused the independent oracle to reject the candidate as expected.
- That rehearsal exposed and fixed one release-blocking verifier mismatch:
  schema-v4 opportunities emit `n_bouts_recorded`, but the exact verifier allowlist
  omitted it. The verifier now includes the field and independently requires
  `n_bouts_recorded == n_valid_bouts + n_held_bouts`.
- Browser QA passed at 1440 x 900, 390 x 844, and 320 x 568 with no horizontal
  overflow; the artwork, hook, single CTA, illustration boundary, and source/footer
  remained visible and keyboard-addressable.
- The synthetic stamp used the existing pinned manifest's non-file dependency
  contract only. It is not evidence of final generated-manifest equality. The
  committed 46-site data and stale manifest still fail the new exact release gate
  at the roster check, as expected, until the official clean refresh lands.

### 2026-07-28 official refresh checkpoint · Run 8

- Review implementation commit `f3c8447f969126dbebbd1d69edc50ea0cd310a0b`
  was pushed to `codex/birds-pass-7`. Manually dispatched workflow run
  `30410928683` on that exact branch/head.
- The producer passed pinned R setup, checksum-pinned package bootstrap,
  dependency installation, 128 science fixtures, the privacy gate, and token
  presence. It then failed closed on the first site before bundling with
  `ABBY brd_perpoint lacks required RELEASE-2026 field(s): endDate`.
- No source/candidate artifact was packaged, no review branch was updated, and the
  validator and publisher jobs skipped. Committed and production data remained
  unchanged.
- Cause: the cross-job evidence allowlist incorrectly required `endDate`, but the
  current official RELEASE-2026 `brd_perpoint` schema publishes `startDate` and no
  `endDate`. Evidence schema v2 removes the nonexistent field. The public
  `visits.endDate` compatibility column is retained as typed `NA`; both the
  producer and independent raw oracle construct that null explicitly so candidate
  bytes cannot depend on undeclared producer-local input.
- The sanitizer now uses its v2 staging identity. A regression proves a true
  no-`endDate` source succeeds and that an injected undeclared `endDate` changes
  only the full producer-local digest, never the privacy-safe evidence projection.
  The bundle verifier additionally requires every released `visits.endDate` value
  to be `NA`.
- Local R 4.5.3 reruns passed the schema-v3 receipt/schema-v2 evidence privacy
  suite, all 128 science helper checks, and parsing of all 27 R files; `git diff
  --check` passed. The next authoritative evidence is a fresh pinned R 4.5.2
  workflow run on the corrected exact head.

### 2026-07-28 official roster checkpoint · Run 9

- Schema correction commit `3f9340963fd930a67069d39b5461f73cd6c16ffd`
  was pushed to `codex/birds-pass-7`. Manually dispatched workflow run
  `30411979380` on that exact branch/head.
- The producer again passed pinned setup, checksum-pinned bootstrap and
  dependencies, 128 science fixtures, schema-v2 privacy fixtures, and token
  presence. It then fetched and stacked the required bird tables for all 47 sites,
  including PUUM, before failing closed at the final roster identity check.
- No candidate or evidence artifact was packaged, the validator and publisher
  skipped, and neither the review branch nor production changed.
- Cause: the producer records list is deliberately named by site. Base R `vapply()`
  preserved those list names on the extracted site vector, while the canonical
  expected roster was unnamed; `identical()` therefore rejected equal values solely
  because of the names attribute.
- The shared receipt helper now extracts record sites with `USE.NAMES = FALSE`,
  trims each scalar code, and radix-sorts the unnamed result. The producer also
  reports explicit missing and unexpected codes if a real value mismatch occurs.
  A regression constructs named producer slots unrelated to site order and requires
  the canonical result to be both value-identical and unnamed.
- The schema-v2 47-site end-to-end rehearsal at
  `/private/tmp/birds-schema-v2-e2e.HzKx17` passed producer projection, bundling,
  sanitization, the PII scanner, the independent raw oracle, two-build derived-byte
  determinism, release-stamp write/verify, and the full bundle oracle. It retained
  typed-`NA` public `visits.endDate` fields. The named-record regression, all 128
  science helpers, affected-file parsing, and `git diff --check` passed locally.
  An independent attribute audit found no analogous producer-side roster trap.

### 2026-07-28 official evidence-order checkpoint · Run 10

- Roster correction commit `d8b92a290a86b74d2b24af301acef45385941e05`
  was pushed to `codex/birds-pass-7`. Manually dispatched workflow run
  `30412711867` on that exact branch/head.
- The producer passed all pre-fetch gates, wrote 47 immutable full-source files,
  passed the corrected exact-roster check, and built all 47 opportunity-complete
  site bundles. It then failed closed before evidence replacement with
  `ABBY staged bird evidence is not in deterministic canonical row/column order`.
- No artifact crossed jobs, the validator and publisher skipped, and neither the
  review branch nor production changed. The incomplete producer output is not
  reusable because its receipt bound the rejected projection digests.
- Cause: evidence projection canonicalized the complete source table before
  selecting allowed public fields. Excluded producer-local columns could therefore
  choose the order of otherwise safe rows; changing only `measuredBy` changed the
  evidence bytes and digest, and re-projecting the result was not idempotent. No
  private value was serialized, but this row-order coupling violated the declared
  privacy and determinism boundary.
- Evidence schema v2 now selects the exact allowlist first and canonicalizes only
  that safe projection. Duplicate source field names fail closed before ambiguous
  name-based selection. An adversarial regression makes `pointID` the only allowed
  differentiator, reverses private `measuredBy`, and requires identical canonical
  projections/digests plus idempotent re-projection. The full producer-local digest
  still intentionally binds complete private source content.
- The repaired privacy/sanitizer suite, all 128 science helpers, the release-stamp
  tamper suite, parsing of all 27 R files, and `git diff --check` passed under local
  R 4.5.3. Independent review reproduced the old coupling and confirmed the repair;
  a fresh pinned R 4.5.2 official producer remains authoritative.

### 2026-07-28/29 capacity and climate checkpoints · Runs 11–13

- [Run 11](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30413616743)
  (`24041e05e6c17ce7ae68b0b23e20921a3e3a6839`) completed the 47-site bird
  stage and privacy-safe evidence replacement. Producer job `90455149138` was
  then intentionally cancelled after 17 environmental sites because the observed
  site-local path could not credibly fit the 300-minute cap. Validator and
  publisher were cancelled without starting and GitHub records no artifacts.
- [Run 12](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30419237413)
  (`ef9ae6103b150ab0a1c376b1c408f821717ea556`) exercised deterministic
  four-site environmental batches. Producer job `90472357337` was intentionally
  cancelled during the fourth batch so the timeout-only correction could be used;
  validator and publisher were cancelled without starting and no artifacts exist.
- [Run 13](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30424003027)
  (`7bd89bea6d14146e8b3320df40123a9be40029d0`) completed producer job
  `90486375883`. Validator job `90538428552` independently accepted the 47 bird
  and environmental evidence bundles, then failed the old derived rule because
  BARR had coverage-qualified temperature support for only one of its two realized
  count months. Publisher job `90543288734` skipped. Its three producer/evidence
  artifacts are checkpoint evidence only, never a validated candidate.
- Commit `2da56ee499c10064b47b468bd23330fba6b35892` finalized the observed
  scientific boundary: BARR and TOOL remain in all 47-site bird/Search/export
  surfaces, receive `breeding_temp_c = NA`, and are omitted only from the finite-
  temperature gradient. No temperature is imputed and the gradient reports 45 of
  47 sites.

### 2026-07-29 official validated release · Run 14

- [Run 14](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30454799557)
  ran on exact reviewed head `2da56ee499c10064b47b468bd23330fba6b35892`.
  Producer job `90585528840` succeeded from 13:10:35 through 17:54:57 UTC;
  validator job `90662811450` succeeded from 17:55:05 through 18:33:05 UTC; and
  publisher job `90672878106` succeeded from 18:33:17 through 18:33:31 UTC.
  Every substantive step in all three jobs passed.
- The source receipt contains the exact 47-site roster, 27,076 `brd_perpoint`
  rows, and 373,518 `brd_countdata` rows. The bird and environmental receipt
  SHA-256 values are respectively
  `55f30d251428cb932ce4fb474bd394ed5a14f3f7c0d077bfb6b7fa9193db88bc`
  and `03f4bc77a8cea49cc5160e250aff50ffb717093fe1b5dd02b73006e9da85662e`.
  Environmental source support is temperature 47/47, precipitation 20/47, and
  phenology 47/47.
- The clean validator independently reconciled every raw visit and detection,
  independently reconstructed all environmental context, rebuilt every derived
  index twice, and passed byte equality. The final oracle covers 47 sites, 26,365
  valid physical counts including 117 supported-zero counts, and 24,509 supported
  point-years including 79 supported-zero point-years. It retained all 47 sites,
  reported complete realized-month temperature at 45 sites, used common
  rarefaction target 90 for 2017–2024, and wrote 3,632 Search taxon-site rows for
  530 taxa across 47 sites.
- Exact candidate/master SHA-256 values are `0107aff6ef0f2ce1514c71b1ddd0b1a91eb7831dd239e9fc725fd4c86a1d8cbf`
  for `site_index.rds`, `9ef599a692b53e2901cf93026baa44e9bb427ce8fd2ed594cc34b8348c87ffd0`
  for `site_climate.rds`, `c2546d0a8b377dafca4789937e6385d2daa7b0eeabe638141908d6d5c278e2f4`
  for `site_month_clim.rds`, `ea4c5672957a7e877e291cd311d16f9489b5d1d88fe36ea175519a4db17053aa`
  for `cross_site.rds`, and `43096b61f594f9948c31b4c3713a9d28aa9de56905511a41891aaae89fa94a67`
  for `search_index.rds`.
- The schema-v3 release stamp binds payload SHA-256
  `82bbbcd2ea4e478d4e1cae60823363d6fb49f9cb72498569393ff146dcc3b252`,
  manifest-contract SHA-256
  `80ac001287046d72983a2e1ee4fd6c5354d75b19b4f1c451d913d7c8d210b9cf`,
  and release ID
  `sha256:28cf09453f25d5d8fc509d414c7549fbefec45f6f89dc611946360944976a3ac`.
  `data/release_stamp.json` and `docs/release.json` are byte-identical with
  SHA-256 `bec9fa507403d9cbbb34798cd39caea3463a41d43756193e9479191b8b2b0341`;
  `manifest.json` has SHA-256
  `14f7425c3134ee217af4ab4331a5805c72dbc23e56724207c190877df5a767d2`
  and covers 121 runtime files plus 91 pinned packages.

Run 14 uploaded four GitHub artifacts. The GitHub archive digest is the exact
`digest` returned by the Actions artifact API; raw and environmental evidence are
now expired by their intended three-day retention policy.

- Produced candidate: `breeding-birds-produced-2026-2da56ee499c10064b47b468bd23330fba6b35892`,
  ID `8734205246`, 57,185,399 bytes, SHA-256
  `006d2946cfdd1ff6e7dd4f14efbd159c6ab64ac31b939400524a1d31d2c8ac24`,
  expires 2026-08-05 17:54:48 UTC.
- Raw evidence: `breeding-birds-raw-evidence-2026-2da56ee499c10064b47b468bd23330fba6b35892`,
  ID `8734206153`, 2,930,241 bytes, SHA-256
  `2b21c7af42ec0b887e8dd245c5a87973ccb5ec77b4a2e4316651ef320754b4c7`,
  expired 2026-08-01 17:54:51 UTC.
- Environmental evidence: `breeding-birds-env-evidence-2026-2da56ee499c10064b47b468bd23330fba6b35892`,
  ID `8734207725`, 52,736,381 bytes, SHA-256
  `366b988388db648baffba1dc110c4deae68d1cd21bbf89bf4e4bb81e218c59f8`,
  expired 2026-08-01 17:54:53 UTC.
- Validated candidate: `breeding-birds-release-2026-2da56ee499c10064b47b468bd23330fba6b35892`,
  ID `8735378174`, 57,317,410 bytes, SHA-256
  `bbb6802037ef8c6b558e64af9d8bb935dff4f94f5f1bd138cf66f801d81fde4b`,
  expires 2026-08-05 18:32:53 UTC.

Publisher job `90672878106` committed only the reviewed 106-file candidate scope
(seven additions, 99 modifications) to
`automation/breeding-birds-release-2026` as
`e3ec1cd35cc75891ac6eebd87da307d8266f8ca5`. It did not write `master`.

### 2026-08-03 recovery, merge, and production receipts

- The legacy scheduled refresh had advanced `master` independently to
  `945c1292a8bd0c1f6178036518aa0141708a63c3`. Recovery head
  `ffd0f05d13a716118d1efc63a0abbbfaca7f054a` records the validated candidate
  and legacy refresh as parents while retaining exact candidate tree
  `61cd60092c87e2e127e0baeef9ae3a1f0447b8f3`; a direct comparison from
  `e3ec1cd35cc75891ac6eebd87da307d8266f8ca5` has no changed files.
- [Recovery PR #3](https://github.com/tgilbert14/NEON-Breeding-Birds/pull/3)
  used exact head `ffd0f05d13a716118d1efc63a0abbbfaca7f054a`. Exact-head pinned
  [CI run 30817207865](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30817207865),
  job `91697774641`, checked out that SHA and passed static contracts, 128
  scientific fixtures, privacy/environmental oracles, release-stamp verification,
  the full 47-site opportunity oracle, the 121-file manifest, offline source,
  positive-site/distance/all-zero server lifecycles, and committed generated-byte
  equality.
- PR #3 merged as `97c3e4c25b69068c7d8b3d56bc3da3bc019e5097`. The merge tree is the same
  `61cd60092c87e2e127e0baeef9ae3a1f0447b8f3`, byte-identical to both the
  validated candidate and recovery head.
- Exact-master [validation run 30818593951](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30818593951),
  job `91702470321`, checked out `97c3e4c25b69068c7d8b3d56bc3da3bc019e5097`
  and completed successfully. Its generated manifest and release stamp matched
  the committed bytes, and the full scientific, privacy, environmental, offline,
  and positive/all-zero runtime gates passed again.
- [Pages run 30818592101](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30818592101)
  built and deployed exact master `97c3e4c25b69068c7d8b3d56bc3da3bc019e5097`.
  Build job `91702473537`, deploy job `91702525670`, and report job `91702525713`
  all succeeded; GitHub reported the environment URL as
  <https://tgilbert14.github.io/NEON-Breeding-Birds/>. Pages artifact `8857818179`
  is 6,015,168 bytes with SHA-256
  `90ac4122e333dda8322ddebcfd023cea3719ba9042ca715d2ff4583ed46db713`.
- [Production smoke run 30818593688](https://github.com/tgilbert14/NEON-Breeding-Birds/actions/runs/30818593688),
  job `91702467072`, checked out exact master and succeeded. At 13:35:14 UTC it
  verified that Pages and
  <https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/>
  both served release instance
  `sha256:28cf09453f25d5d8fc509d414c7549fbefec45f6f89dc611946360944976a3ac`,
  including the Pages poster marker, byte-exact Pages release stamp, Connect app
  marker, product ID, and absence of startup-failure text.
- Exact-head and exact-master CI both passed the static responsive-order,
  accessibility-hook, local-asset, 47-site-scope, and Living Poster gates. The
  earlier manual 1440/390/320 viewport and keyboard QA remains recorded above.
  No separate post-merge manual live-browser viewport recording was available, so
  the production claim is limited to the automated semantic/release-instance smoke.

### Closeout disposition

The app-local release is closed with no pending build, CI, Pages, or production
smoke field. The Driver disposition remains `CONTEXT / HOLD DRIVER INGESTION / NO
DRIVER BYTE CHANGE`: this release verifies the source context and reusable
opportunity contract, but does not promote a causal bird-driver result or mutate a
Driver artifact. Suite-level register/implication reconciliation belongs in the
Driver Cascade repository and is intentionally outside this app-local docs-only
commit. The next concrete action is for the Driver owner to record this exact
`CONTEXT / HOLD DRIVER INGESTION / NO DRIVER BYTE CHANGE` disposition, release ID,
and production receipts in the suite register and implication backlog without
rebuilding a Driver artifact.
