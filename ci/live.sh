#!/usr/bin/env bash
# After a push to the watched branch, wait until Connect and the cover page
# serve this commit. Both publish the release stamp (data/release_stamp.json):
# the app prints its release_id in a <meta name="ddl-release-instance"> tag and
# the cover serves the same file as release.json. scripts/post_deploy_smoke.sh
# polls for up to 15 minutes until both equal the committed stamp, then checks
# the page structure, so a pass means this commit is what is live.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
bash scripts/post_deploy_smoke.sh
