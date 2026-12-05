# The driver-card inputs this app shares with the rest of the NEON suite: the
# complete climate record (data/climate.rds) and the drivers stated before any
# test (data/driver_priors.csv). They are committed inputs, not refresh output.
# The refresh never builds them; its validator carries them byte for byte from
# the revision it builds. Every release script (write_manifest.R,
# write_release_stamp.R, verify_manifest.R, verify_bundle.R) stops when either
# one is missing or differs from the copy committed at HEAD.
#
# `root` is the tree being released (BIRD_OUTPUT_ROOT). The committed copy comes
# from the git work tree `repo`: the current directory, or BIRD_SHARED_INPUTS_REPO
# when the tree is a copy without .git (scripts/test_pipeline_fixture.sh).

BIRD_SHARED_INPUTS <- c("data/climate.rds", "data/driver_priors.csv")

bird_shared_input_problems <- function(root = ".",
                                       repo = Sys.getenv("BIRD_SHARED_INPUTS_REPO", ".")) {
  git_line <- function(args) {
    out <- tryCatch(
      suppressWarnings(system2("git", c("-C", shQuote(repo), args),
                               stdout = TRUE, stderr = FALSE)),
      error = function(e) structure(character(), status = 127L)
    )
    status <- attr(out, "status")
    if ((!is.null(status) && status != 0L) || length(out) != 1L) NA_character_ else out
  }
  problems <- character()
  for (relative in BIRD_SHARED_INPUTS) {
    path <- file.path(root, relative)
    if (!file.exists(path) || dir.exists(path) || nzchar(Sys.readlink(path))) {
      problems <- c(problems, sprintf("%s is missing (it must be the committed file)", relative))
      next
    }
    committed <- git_line(c("rev-parse", "--verify", "--quiet",
                            shQuote(paste0("HEAD:", relative))))
    if (is.na(committed)) {
      problems <- c(problems, sprintf("%s has no committed copy at HEAD in %s", relative,
                                      normalizePath(repo, mustWork = FALSE)))
      next
    }
    actual <- git_line(c("hash-object", "--no-filters", "--",
                         shQuote(normalizePath(path, mustWork = TRUE))))
    if (!identical(actual, committed)) {
      problems <- c(problems, sprintf(
        "%s differs from the copy committed at HEAD (to change it on purpose, commit it first)",
        relative))
    }
  }
  problems
}
