#!/bin/bash
# CI only. Usage: publish-media.sh <media folder> <PR number> <commit SHA>
# Adds media to the ci-media branch, drops anything older than 30 days, and
# prints the PR comment. The branch is always one commit, so it can't bloat the repo.
set -euo pipefail
media="$(cd "$1" && pwd)"; pr="$2"; sha="$3"
repo="${GITHUB_REPOSITORY:?}"
remote="$(git remote get-url origin)"
auth="$(git config --get http.https://github.com/.extraheader || true)"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT

git_media() { git -C "$work" ${auth:+-c "http.https://github.com/.extraheader=$auth"} "$@"; }
git init -q -b ci-media "$work"
git_media remote add origin "$remote"
if git_media ls-remote --exit-code origin refs/heads/ci-media >/dev/null; then
  git_media fetch -q --depth 1 origin ci-media
  git_media archive FETCH_HEAD | tar -x -C "$work"
fi

cutoff="$(python3 -c 'import datetime as d; print((d.datetime.now(d.timezone.utc) - d.timedelta(days=30)).strftime("%Y%m%d"))')"
for folder in "$work"/pr-*/*/; do
  [[ -d "$folder" ]] || continue
  day="$(basename "$folder")"; day="${day%%-*}"
  if [[ "$day" < "$cutoff" ]]; then rm -rf "$folder"; fi
done

target="pr-$pr/$(date -u +%Y%m%d)-${sha:0:12}"
mkdir -p "$work/$target"
cp "$media"/*.png "$media"/*.mp4 "$work/$target/" 2>/dev/null || true
git_media add -A
git_media -c user.name=github-actions -c user.email=github-actions@users.noreply.github.com \
  commit -q -m "CI media"
git_media push -q --force origin ci-media

base="https://raw.githubusercontent.com/$repo/ci-media/$target"
echo "<!-- ci-media -->"
echo "### Screenshots for ${sha:0:7}"
echo
for image in "$work/$target"/*.png; do
  [[ -f "$image" ]] && echo "<img src=\"$base/$(basename "$image")\" width=\"200\" alt=\"$(basename "$image" .png)\">"
done
if [[ -f "$work/$target/flow.mp4" ]]; then
  echo
  echo "[Screen recording](https://github.com/$repo/blob/ci-media/$target/flow.mp4)"
fi
