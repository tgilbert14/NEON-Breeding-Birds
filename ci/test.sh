#!/usr/bin/env bash
# This app's own tests. check.yml runs this after the packages are installed;
# run it yourself with `bash ci/test.sh` before you push.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# Static release contract: message handlers take one payload, both surfaces
# carry their release markers and the 47-site scope, and neither loads a
# remote asset at startup. Then the cover page's agreed content.
node - <<'NODE'
const fs = require("node:fs");
const files = ["www/app.js", "www/pincards.js", "www/dialog-focus.js"];
const pattern = /Shiny\.addCustomMessageHandler\(\s*["'][^"']+["']\s*,\s*function\s*\(([^)]*)\)/g;
let seen = 0;
const invalid = [];
for (const file of files) {
  const source = fs.readFileSync(file, "utf8");
  for (const match of source.matchAll(pattern)) {
    seen += 1;
    const params = match[1].split(",").map((value) => value.trim()).filter(Boolean);
    if (params.length !== 1) invalid.push(file + ": " + match[0]);
  }
}
if (!seen) throw new Error("no Shiny custom message handlers found");
if (invalid.length) throw new Error("handlers must accept exactly one payload argument:\n" + invalid.join("\n"));
const cover = fs.readFileSync("docs/index.html", "utf8");
const ui = fs.readFileSync("ui.R", "utf8");
if (!cover.includes('data-release-marker="breeding-birds-poster-v1"')) {
  throw new Error("Pages semantic marker is missing");
}
if (!ui.includes("breeding-birds-release-2026-v1")) {
  throw new Error("Connect semantic marker is missing");
}
const combined = cover + "\n" + ui;
if (/\b46\b.{0,35}\bsites?\b/i.test(combined) || /\b19\b.{0,35}\bsites?\b/i.test(combined)) {
  throw new Error("stale pre-release 46-site or 19-site scope remains");
}
if (!/\b47\b.{0,35}\bsites?\b/i.test(cover) || !/\b47\b.{0,35}\bsites?\b/i.test(ui)) {
  throw new Error("Pages and app must both state the 47-site release scope");
}
if (/<script[^>]+src=["']https?:|<img[^>]+src=["']https?:|<link[^>]+rel=["']stylesheet["'][^>]+href=["']https?:/i.test(cover)) {
  throw new Error("Pages has a remote runtime asset");
}
if (/tags\$(?:script|link|img)\([^\n]*https?:/i.test(ui)) {
  throw new Error("app has a remote startup asset");
}
console.log("OK: " + seen + " message handlers and both static release markers passed.");
NODE
node scripts/check_cover.mjs
# Every Shiny custom-message handler in www/ takes exactly one argument (a
# handler with none stops the page's JavaScript when the server calls it).
node scripts/check_custom_message_handlers.mjs
# A load says "ready" only after the flush that switches tabs
# (scripts/check_tab_after_load.mjs is the browser check).
Rscript --vanilla scripts/test_ui_contracts.R

# The numbers: helper maths, evidence privacy, the environment batch
# producer and its oracle, and the release stamp contract.
Rscript --vanilla scripts/test_helpers.R
# The shared climate method: settings, seasons, the stated driver table.
Rscript --vanilla scripts/test_climate.R
# The climate files are this release's, and manifest.json publishes them.
Rscript --vanilla -e 'source("R/climate.R"); climate_ci_check("data", "terrestrial", "bird_index")'
Rscript --vanilla scripts/test_bird_evidence_privacy.R
Rscript --vanilla scripts/test_env_helpers.R
Rscript --vanilla scripts/test_env_batching.R
Rscript --vanilla scripts/test_env_batch_producer_parity.R
Rscript --vanilla scripts/test_verify_env_candidate.R
Rscript --vanilla scripts/test_release_stamp.R

# The committed release stamp must still describe the committed files: it is
# a SHA-256 over the published files, the cover, both source receipts and the
# committed manifest's runtime and package records. All of that is content in
# the repo, so the result does not depend on the platform. If this fails after
# you changed a published file, run `node ci/manifest.mjs fix`.
BIRD_RELEASE_STAMP_MODE=verify BIRD_WRITE_PAGES_RELEASE=1 \
  Rscript --vanilla scripts/write_release_stamp.R

# Every bundle against its independent oracle.
Rscript --vanilla scripts/verify_bundle.R

# The Atlas feed: data/annual_signals.rds against the Atlas's contract
# neon-annual-signals-v1, then a rebuild from the committed bundles into a
# temporary file that must be identical to it. If this fails, run
# `Rscript --vanilla scripts/build_annual_signals.R` and commit the result.
Rscript --vanilla scripts/test_annual_signals.R

# The committed manifest: file checksums, pinned R, package provenance and the
# geospatial pins, and the stamp's hash of its package records.
Rscript --vanilla scripts/verify_manifest.R

# A bundled site rendered through the Shiny server, and the PDF site report.
Rscript --vanilla scripts/test_server_runtime.R
Rscript --vanilla scripts/test_report_pdf.R

# The synthetic 47-site release chain, in a temporary copy of the tree:
# producer, evidence sanitizer, raw oracle, derived builders, scratch stamp and
# bundle oracle, on fixtures with missing, invalid and text clusterSize tokens.
bash scripts/test_pipeline_fixture.sh character
bash scripts/test_pipeline_fixture.sh double
