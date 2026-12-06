# NEON Breeding Bird Explorer

An R/Shiny app for NEON's breeding landbird point counts (`DP1.10003.001`). NEON
is the National Ecological Observatory Network, a U.S. National Science Foundation
program that runs the same field protocols at sites across the country. At each
point an observer records every bird detected by sight or sound in a six-minute
count, with the distance to each, once or twice each breeding season. Pick one of
the 47 sites and the app shows which species were detected, how often, how many
species the counts support, how the site compares with the rest of the network,
and the records behind every number. Desert Data Labs built it; it is not
affiliated with NEON, Battelle or the NSF.

[![Shiny](https://img.shields.io/badge/Shiny-R%20app-1f65cc?logo=rstudioide&logoColor=white)](https://shiny.posit.co/)
[![R 4.5.2](https://img.shields.io/badge/R-4.5.2-276DC3?logo=r&logoColor=white)](https://cran.r-project.org/)
[![NEON DP1.10003.001](https://img.shields.io/badge/NEON-DP1.10003.001-2b2722)](https://data.neonscience.org/data-products/DP1.10003.001)

- **App:** <https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/>
- **Cover page:** <https://tgilbert14.github.io/NEON-Breeding-Birds/>

![The app's first screen: the poster with the title "Who's singing where?", an illustration of a sparrow singing on a branch above a birder in a meadow, and the "Choose a field site" button above the national site picker](assets/hero-first-screen.jpg)

## Use it in a minute

1. **Pick a site.** Scroll to the national map, tap a dot and press
   **Explore this site**. You can also use the State and Site menus, which open on
   Arizona and SRER (the Santa Rita Experimental Range), or browse all 47 sites as
   a list.

   ![The national site picker with the SRER popup open: 67 rarefied species, 106 observed, 738 valid counts at 108 points, 20.56 birds per count and 100% estimated coverage, with the Explore this site and About this site buttons](assets/walkthrough-01-site-map.jpg)

2. **Read the four numbers.** The site header gives species detected, count
   points, birds per count and point-counts run; each ⓘ explains its number.
   Overview ranks the most-detected species, colored by how each was first
   detected, and places the count window on the site's green-up and temperature
   year.

   ![SRER Overview: 106 species, 108 count points, 20.6 birds per count and 738 point-counts run above the most-detected species chart, led by Cactus Wren at 2.35 birds per count](assets/walkthrough-02-overview.jpg)

3. **See how many species the counts support.** Community draws the species
   accumulation curve over the valid six-minute counts and gives the
   bias-corrected Chao2 incidence estimate with its 95% interval.

   ![SRER Community tab: the species accumulation curve reaching 106 species over 738 valid counts, and the Chao2 card estimating 134 species with a 95% interval of 116 to 184](assets/walkthrough-03-community.jpg)

4. **Compare every species on the Bird Board.** Each dot is a species, placed by
   detection frequency (the share of valid counts that detected it) and birds per
   count. Tap a dot to pin its card; the board downloads as a PNG with the pinned
   cards, or as a table.

   ![SRER Bird Board: every species plotted by detection frequency and detection index, with the Cactus Wren card pinned at the top right](assets/walkthrough-04-bird-board.jpg)

5. **Open one species.** Pick a species in **Open a species profile** (Cactus
   Wren here). The profile shows data-quality review flags, a distance signature
   from 0 to 200 m, recorded detection methods and supported annual detections.
   Tap a flag to list the exact rows behind it and download them.

   ![The species picker set to Cactus Wren above its SRER profile: 1,725 detections, 2.355 birds per count, detected on 91.1% of valid counts at 101 points, and its distance signature peaking at 25 to 75 m](assets/walkthrough-05-species-profile.jpg)

6. **Place the site in the network.** Across the continent plots each site with
   complete temperature support (45 of the 47) by breeding-season temperature
   against richness rarefied to a common number of valid counts from 2017 to 2024.
   The gold diamond is the site you loaded.

   ![Across the continent: 45 NEON sites plotted by breeding-season temperature and rarefied richness, colored and shaped by biome, with SRER marked by a gold diamond and a descriptive Spearman correlation above the chart](assets/walkthrough-06-across-the-continent.jpg)

7. **Take the data with you.** The site header links a two-page PDF report and a
   site CSV. About holds the column codebook and the site-wide detection audit,
   which keeps the flyover-only, coarse-identification and held rows that the
   charts leave out.

   ![About tab: the data dictionary card with the site audit and codebook downloads, the NEON attribution and license card, and links to the other nine NEON Explorer Suite apps](assets/walkthrough-07-downloads.jpg)

On a phone the poster and every tab stack into one column:

<img src="assets/phone-first-screen.jpg" width="320" alt="The app's first screen on a 375 pixel wide phone: the illustration on top, then the title Who's singing where? and the full-width Choose a field site button">

## Highlights

- **Overview.** The most-detected species at the site and a seasonal panel that
  shows when in the year the counts happen. It is context for timing, not a model
  of birds responding to the environment.
- **Community.** Species accumulation and Chao2 from the complete record of
  valid counts, including counts that detected nothing. An unstable Chao2 point
  estimate does not lead.
- **Bird Board.** Every species on one chart, with pinnable cards and a table
  download.
- **Across the continent.** A descriptive space-for-time comparison of the
  sites; precipitation appears only where a complete calendar year exists.
- **Search.** Find which sites detected a species and on what share of their
  valid counts, or list the species detected
  at more than a chosen number of sites and the sites whose rarefied richness is
  above a chosen value (2017 to 2024 counts).
- **Species Profile.** QC flags you can open, the distance signature, detection
  methods and yearly support, with a species card you can save as a PNG.
- **Map.** Each point-count grid across the site, colored by birds per valid
  count unless you pick species, which are rarefied to the grid with the fewest
  valid counts. Grids last counted before 2018 get a dashed outline and their
  years. Tap a grid for its valid counts, its years and the full list of birds
  detected there.

  ![SRER Map tab: the point-count grids across the Santa Rita Experimental Range on a terrain basemap, colored by species richness](assets/highlight-map.jpg)

## How the numbers work

### This site's climate driver

The Community tab opens with three lines: the site's climate setting (set by rule from 30-year normals), the driver stated for that setting in `data/driver_priors.csv` before any test, and what this site's yearly birds per valid count shows against it, thin years left out. For most settings no weather driver is stated, because a count index cannot separate how many birds there were from how easy they were to detect, and the card says so and what it is waiting for (for example "Waiting for a count corrected for detectability, from the distances NEON records at each point."). Where one is stated (wet winters in the deserts and California woodland), it is shown with its years and its p. Weather is Daymet v4 R1, 1991 to 2025. Under 6 years no correlation is shown.

The definitions below are the app's own wording, from its info buttons, How it
works panel and codebook. The full contract is
[`docs/SCIENCE-CONTRACT.md`](docs/SCIENCE-CONTRACT.md).

| Number | What it is | Read it with |
| --- | --- | --- |
| Species | The number of different eligible bird species detected here across supported point counts; the tile names the years and valid counts behind it. | More years and counts find more species, so the total does not compare sites. A species can be present and still be missed, so observed richness is not a complete inventory. NEON publishes federally listed and sensitive species above species level at every site (state-listed too at HARV, BART and PUUM) and withholds some at GRSM, RMNP and YELL, so richness here is a minimum. |
| Count points | The fixed spots where an observer stands and records every bird detected by sight or sound in a 6-minute count. | NEON returns to the same points each breeding season. NEON cut the grids per site from 15 to 10 from 2018. |
| Birds per count | Average birds tallied in one 6-minute count: a detection index, not a population. | Loud, conspicuous species inflate it; quiet, skulking ones are undercounted, so it can't be compared between species as abundance. Flyovers are excluded. A missing cluster size is never read as zero birds; it leaves the index unavailable. At PUUM (2018, 2021 and 2024) NEON crews wrote a cluster size only for groups, so the index reads those blanks as one bird and says so. |
| Point-counts run | The total number of 6-minute counts performed here. | A point counted twice in one year counts as two. This is the effort behind the birds per count average. |
| Detection frequency | The % of valid physical six-minute counts where a species was detected. | Supported zero counts stay in that denominator; invalid or unavailable visits do not. Repeated bouts are repeated protocol samples, not independent places, and this remains a naïve detection summary, not detection-corrected occupancy. |
| Chao2 | Bias-corrected Chao2 extrapolates richness from incidence across the complete valid physical-count ledger, with an asymmetric log-normal 95% interval. | It is not a census. The point estimate does not lead when fewer than three species were found on exactly two counts, when it adds more than half the observed richness, or when its 95% upper bound is more than 1.7 times the estimate. |
| Species accumulation | As valid physical counts accumulate, including supported counts with zero eligible detections, how many species are observed. | It describes only the sampled curve; it is not a future prediction or proof that every resident species was found. |
| Rarefied richness | Richness rarefied to a common number of valid six-minute counts (incidence rarefaction; Colwell et al. 2012), from 2017 to 2024 counts only. | It standardizes count-sample size only. Completeness, detectability, repeated-place structure, biome, latitude and spatiotemporal sampling can still differ. It is a descriptive space-for-time comparison, not one site warming. |
| Distance signature | Detections in each band from 0 to 200 m, divided by the band's area in hectares and by all valid visits: a relative area- and effort-standardized observation signature. | Not density or a fitted detection function. At least eight in-window distances are required to draw the bars. |
| QC review flags | High, warn and info flags on a species' records. | Verify, not errors. Each flag opens the exact rows behind it and downloads them. A point is under-sampled only when it has fewer than half the counts its plot's years expect; a point counted only before 2018 gets an info note, since NEON cut the grids per site from 15 to 10 that year. |
| How this site was sampled | Valid counts per year at the site and its dated notes, each from NEON's issue log or measured in the bundle. | Opens from the map, the species annual table and the hero band. A thin year has under half the site's median valid counts. |

**Effort and zeros.** A physical visit is `siteID + eventID + plotID + pointID`,
and only a visit with `samplingImpractical == "OK"` enters a denominator. Each
valid six-minute bout is one sample. A supported zero (a valid count with no
eligible detection) stays in the denominator; an unavailable count is not survey
support and never becomes a biological zero. Community metrics use detections
from point-count minutes 1 to 6 with a known detection method; flyovers, minute 88
incidentals, unknown minutes and unsafe names stay in the site audit export.

**Atlas feed.** `data/annual_signals.rds` gives the Cross-Product Response Atlas
one row per site, sampled year and signal, under the Atlas contract
`neon-annual-signals-v1`: `bird_index` (eligible birds per valid six-minute
count that year, zero-detection counts included) and `bird_richness_rare`
(species expected in the site's smallest non-thin yearly number of valid
counts), with the valid counts as effort. A year with under half the site's
median valid counts is marked thin and keeps its value with a note; a year whose
counts were all marked impractical has no row. The monthly refresh rebuilds it,
`scripts/verify_bundle.R` re-derives it, and `ci/test.sh` fails if the committed
file is not what the bundles build (the fix is
`Rscript --vanilla scripts/build_annual_signals.R`).

**Context layers.** Temperature, precipitation and green-up are context, not
bird measurements. Breeding-season temperature has a usable value at 45 of 47
sites (not BARR or TOOL) and peak green-up at 45 of 47 (not DCFS or KONA).
Precipitation has a source stream at 20 sites and a complete calendar year at 6.
Nothing is imputed.

## Data

- **Product:** NEON Breeding landbird point counts, `DP1.10003.001`.
- **Release:** `RELEASE-2026`, DOI [10.48443/v6hs-mx57](https://doi.org/10.48443/v6hs-mx57),
  all 47 sites including PUUM in Hawai'i. Bird counts run from June 2013 to July 2024.
- **Context layers:** air temperature `DP1.00002.001`, precipitation
  `DP1.00044.001` and plant phenology `DP1.10055.001`, from the same release.
- **License:** NEON data are CC BY 4.0. The app aggregates them and derives
  summary metrics; the underlying measurements are unaltered.
- **Cite NEON:** NEON (National Ecological Observatory Network). Breeding landbird
  point counts (DP1.10003.001), RELEASE-2026. https://doi.org/10.48443/v6hs-mx57.
  Add the date you accessed the data.
- **Last refresh:** the bundles were rebuilt from RELEASE-2026 on 2026-10-26
  (refresh run 40349960545) with neonUtilities 4.0.2 on R 4.5.2.

Each `data/sites/<SITE>.rds` is a schema v4 bundle,
`list(obs, visits, opportunity, points, held, meta)`. Observer support is
published only as site and species totals inside `meta`; raw `measuredBy` values
and row-level identifiers never leave the producer job. The app reads only the
committed bundles and never calls the NEON API while someone is using it.

## Run it locally

You need R 4.5.2 and these packages. `manifest.json` pins the exact versions
Connect Cloud installs.

```r
install.packages(c(
  "shiny", "bslib", "bsicons", "dplyr", "tidyr", "stringr", "tibble",
  "plotly", "leaflet", "DT", "shinyjs", "shinycssloaders", "RColorBrewer",
  "htmltools", "jsonlite", "digest"
))
```

Then, from the repository root:

```sh
Rscript --vanilla -e "shiny::runApp('.', port = 7412, launch.browser = FALSE)"
```

and open <http://127.0.0.1:7412>. The app fails closed: it stops at startup when
`data/release_stamp.json` does not match the NEON product, release and DOI it was
built for, and it refuses a site bundle from any other release or schema version.
It never falls back to a live fetch or a partial roster.

Before you push, run the same checks CI runs:

```sh
bash ci/local.sh
```

If you changed a file the app publishes, or the cover, `node ci/manifest.mjs fix`
rewrites the release stamp and updates the checksums in `manifest.json`.
[`ci/README.md`](ci/README.md) explains each step.

## How it refreshes and deploys

- **Refresh.** [`refresh-data.yml`](.github/workflows/refresh-data.yml) runs at
  06:00 UTC on day 2 of each month and can be started by hand. A read-only
  producer fetches the release into empty staging with the `NEON_TOKEN` secret, a
  separate validator rebuilds and checks everything in a clean checkout, and only
  then a restricted publisher pushes the review branch
  `automation/breeding-birds-release-2026`. No workflow pushes to `master`.
- **Deploy.** Posit Connect Cloud watches `master`. A person reviews the
  candidate and merges it; that merge is the deploy.
  [`live.yml`](.github/workflows/live.yml) then waits until the app and the
  cover serve that commit's release stamp; a failure opens or updates a
  production-outage issue. [`DEPLOY.md`](DEPLOY.md) has the release procedure.
- **CI.** Every pull request has to pass one workflow,
  [`check`](.github/workflows/check.yml): the helper contracts, the bundle
  verifier, the release-stamp and manifest checks, a server render, the PDF
  report, the synthetic release chain, and a start of the app.
  [`ci/README.md`](ci/README.md) explains each step.

Build and release evidence lives in
[`docs/BUILD-TEST-HANDOFF.md`](docs/BUILD-TEST-HANDOFF.md).

## Repo layout

```text
global.R             packages, theme, bundle loading, suite registry
ui.R                 page layout: poster, site picker, tabs, footer
server.R             every output, chart and download
R/                   metrics and QC, the PDF report, site, environment and evidence helpers
www/                 CSS, JavaScript and the poster artwork
data/                47 site bundles, derived indexes, source receipts and the release stamp
data-sample/         the SRER demo bundle
docs/                cover page (GitHub Pages), science contract, build and test handoff
scripts/             fetch, build, verify and test scripts used by the workflows
ci/                  what the check and live workflows run (see ci/README.md)
assets/              README screenshots (not deployed)
manifest.json        the exact package list Connect Cloud installs
DEPLOY.md            release and deploy procedure
```

## The NEON Explorer Suite

This app is one of ten explorers built on NEON data:

| App | Cover | Live app |
| --- | --- | --- |
| Small Mammal Tracker | [cover](https://tgilbert14.github.io/NEON-Small-Mammal-Tracker-App/) | [app](https://019ec337-7100-317e-5052-c3bf32ffcb79.share.connect.posit.cloud/) |
| Plant Diversity Explorer | [cover](https://tgilbert14.github.io/NEON-Plant-Diversity/) | [app](https://019ee109-30ae-006e-cb3b-143afeac57e3.share.connect.posit.cloud/) |
| Breeding Bird Explorer (this app) | [cover](https://tgilbert14.github.io/NEON-Breeding-Birds/) | [app](https://019ee116-75d9-5940-8ccd-9b8c7afabce4.share.connect.posit.cloud/) |
| Plant Phenology Explorer | [cover](https://tgilbert14.github.io/NEON-Plant-Phenology-Explorer/) | [app](https://019ee118-bf17-1622-bd5d-e59cab3b36a7.share.connect.posit.cloud/) |
| Vegetation Structure Explorer | [cover](https://tgilbert14.github.io/NEON-Vegetation-Structure-Explorer/) | [app](https://019ee110-8fd3-abae-aee3-02ea8e4274c8.share.connect.posit.cloud/) |
| Ground Beetle Tracker | [cover](https://tgilbert14.github.io/NEON-Ground-Beetle-Tracker/) | [app](https://019ec8ff-2a4b-e0e9-871d-07a047a571d3.share.connect.posit.cloud/) |
| Water Chemistry Analyte Viewer | [cover](https://tgilbert14.github.io/NEON-WaterChemistry-Analyte-Viewer-App/) | [app](https://019ebf59-b2ff-a20a-cb35-6d227ca6261a.share.connect.posit.cloud/) |
| Mosquito Pulse | [cover](https://tgilbert14.github.io/NEON-Mosquito-Pulse/) | [app](https://019ef0b1-0099-c999-1edc-4d47826044cc.share.connect.posit.cloud/) |
| My Little Inverts | [cover](https://tgilbert14.github.io/NEON-My-Little-Inverts/) | [app](https://019ef4fb-c6c4-7ddf-2667-7e1021b2ef10.share.connect.posit.cloud/) |
| NEON Cross-Product Response Atlas | [cover](https://tgilbert14.github.io/NEON-Driver-Cascade/) | [app](https://019ee1cf-a484-44eb-a181-cd495df24b3b.share.connect.posit.cloud/) |

## License

The code in this repository is released under the [MIT License](LICENSE): use it, change it and share it, and keep the copyright and license notice with any copy. Copyright (c) 2026 Desert Data Labs LLC.

The NEON data shown here is not covered by that license. It belongs to the National Ecological Observatory Network and is used under [NEON's data policy](https://www.neonscience.org/data-samples/data-policies-citation), which asks that you cite the data product and release you use.

Built by Desert Data Labs, Tucson, Arizona. Questions or feedback:
desertdatalabs@gmail.com.
