#!/usr/bin/env bash
# Build the site locally and deploy it to docker-host.
#
#   ./publish.sh            build + deploy
#   ./publish.sh --dry-run  build + show what would change on the server, deploy nothing
#
# docker-host has no rsync, so the build is streamed over ssh as a tarball,
# unpacked into a staging dir next to the live dir, copied over the live files
# and then stale files are pruned. The live dir is a bind mount of the nginx
# container, so it is updated in place (never renamed or replaced).
set -euo pipefail

SITE_DIR="$(cd "$(dirname "$0")" && pwd)"
REMOTE_HOST="docker-host"   # SSH alias from ~/.ssh/config
REMOTE_PATH="/docker/volumes/roelvanderven.com/public"
REMOTE_STAGE="/docker/volumes/roelvanderven.com/.publish-staging"
LOCAL_URL="http://localhost:8095/"
PUBLIC_URL="https://roelvanderven.com/"

DRY_RUN=0
[[ "${1:-}" == "--dry-run" ]] && DRY_RUN=1

export PATH="$HOME/.local/bin:$PATH"
cd "$SITE_DIR"

if [[ -n "$(git status --porcelain -- content layouts themes static assets hugo.toml 2>/dev/null)" ]]; then
  echo "⚠️  Uncommitted changes in site sources; deploying the working tree as-is."
fi

echo "🔨 Building site with Hugo..."
hugo --minify --cleanDestinationDir
[[ -f public/index.html ]] || { echo "❌ Build produced no public/index.html, aborting"; exit 1; }

manifest() { find . -type f -print0 | sort -z | xargs -0 md5sum; }

if (( DRY_RUN )); then
  echo ""
  echo "🔍 Comparing with $REMOTE_HOST:$REMOTE_PATH ..."
  local_m="$(cd public && manifest)"
  remote_m="$(ssh "$REMOTE_HOST" "cd '$REMOTE_PATH' && find . -type f -print0 | sort -z | xargs -0 md5sum")"
  diff <(echo "$remote_m") <(echo "$local_m") | awk '
    /^</ {r[$3]=$2} /^>/ {l[$3]=$2}
    END {
      for (f in l) if (f in r) { print "  changed  " f; c++ } else { print "  new      " f; n++ }
      for (f in r) if (!(f in l)) { print "  removed  " f; d++ }
      printf "%d new, %d changed, %d removed\n", n, c, d > "/dev/stderr"
    }' 2>&1 | sort -k1,1r -k2
  echo "(dry run, nothing deployed)"
  exit 0
fi

echo ""
echo "📦 Uploading to $REMOTE_HOST..."
tar -C public -czf - . | ssh "$REMOTE_HOST" "
  set -euo pipefail
  rm -rf '$REMOTE_STAGE' && mkdir -p '$REMOTE_STAGE'
  tar -xzf - -C '$REMOTE_STAGE'
  test -f '$REMOTE_STAGE/index.html'
  cp -a '$REMOTE_STAGE/.' '$REMOTE_PATH/'
  removed=0
  while IFS= read -r -d '' f; do
    if [ ! -e '$REMOTE_STAGE/'\"\$f\" ]; then rm -f '$REMOTE_PATH/'\"\$f\"; removed=\$((removed+1)); fi
  done < <(cd '$REMOTE_PATH' && find . -type f -print0)
  find '$REMOTE_PATH' -mindepth 1 -type d -empty -delete
  rm -rf '$REMOTE_STAGE'
  echo \"   pruned \$removed stale file(s)\"
"

echo ""
echo "🔎 Verifying..."
local_md5="$(md5sum public/index.html | cut -d' ' -f1)"
remote_md5="$(ssh "$REMOTE_HOST" "curl -fsS '$LOCAL_URL' | md5sum | cut -d' ' -f1")"
if [[ "$local_md5" != "$remote_md5" ]]; then
  echo "❌ index.html served by the container does not match the local build"; exit 1
fi
code="$(curl -s -o /dev/null -w '%{http_code}' "$PUBLIC_URL" || true)"
echo "   container serves the new build; $PUBLIC_URL -> HTTP $code"

echo ""
echo "✅ Published to $PUBLIC_URL"
