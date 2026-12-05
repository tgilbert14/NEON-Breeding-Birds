#!/usr/bin/env bash
# Rewrite data/release_stamp.json and docs/release.json for the files as they
# are now. `node ci/manifest.mjs fix` runs this first (PRE_FIX in ci/app.conf),
# because the stamp hashes every published file and the cover, and is itself
# published, so it has to be current before the manifest checksums are fixed.
#
# The stamp writer refuses a manifest that already lists the stamp (it expects
# the refresh's prestamp manifest). The stamp never hashes the manifest's file
# list, only its runtime and package records, so this hands the writer a copy
# of manifest.json without the stamp entry and puts the original back after.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

backup=$(mktemp)
cp manifest.json "$backup"
trap 'cp "$backup" manifest.json; rm -f "$backup"' EXIT

node -e '
  const fs = require("node:fs");
  const m = JSON.parse(fs.readFileSync("manifest.json", "utf8"));
  delete m.files["data/release_stamp.json"];
  fs.writeFileSync("manifest.json", JSON.stringify(m, null, 2) + "\n");
'
BIRD_RELEASE_STAMP_MODE=write BIRD_WRITE_PAGES_RELEASE=1 \
  Rscript --vanilla scripts/write_release_stamp.R
