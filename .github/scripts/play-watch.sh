#!/usr/bin/env bash
# Pure helpers for watch-play-production.yml (no network access), kept in one
# file so .github/scripts/test-play-watch.sh tests the same code the workflow runs.
#
#   play-watch.sh max-live-version-code TRACK_JSON_FILE
#       Prints the largest versionCode among production releases whose status is
#       "inProgress" (staged rollout) or "completed". "halted" and "draft" are
#       ignored. Prints nothing if there is no such release.
#
#   play-watch.sh latest-version-code LATEST_TAG
#       Prints the versionCode from a release tag "v{versionName}-{versionCode}",
#       or 0 when LATEST_TAG is empty (no latest release yet). Exits 1 if the tag
#       does not end in "-{versionCode}".
#
#   play-watch.sh decide PLAY_VERSION_CODE LATEST_VERSION_CODE
#       Prints "publish" when PLAY_VERSION_CODE is larger, otherwise "skip".
#       An empty PLAY_VERSION_CODE (no live release) prints "skip".
set -euo pipefail

is_code() { [[ "$1" =~ ^(0|[1-9][0-9]{0,18})$ ]]; }

cmd="${1:-}"
case "$cmd" in
  max-live-version-code)
    file="${2:?usage: play-watch.sh max-live-version-code TRACK_JSON_FILE}"
    jq -r '
      [ (.releases // [])[]
        | select(.status == "inProgress" or .status == "completed")
        | (.versionCodes // [])[]
        | tostring | tonumber ]
      | max // empty
    ' "$file"
    ;;
  latest-version-code)
    tag="${2-}"
    if [[ -z "$tag" ]]; then
      echo 0
    elif [[ "$tag" =~ -([1-9][0-9]{0,18})$ ]]; then
      echo "${BASH_REMATCH[1]}"
    else
      echo "cannot read a versionCode from tag '${tag}'" >&2
      exit 1
    fi
    ;;
  decide)
    play="${2-}"
    latest="${3:?usage: play-watch.sh decide PLAY_VERSION_CODE LATEST_VERSION_CODE}"
    if ! is_code "$latest"; then
      echo "invalid latest versionCode '${latest}'" >&2
      exit 1
    fi
    if [[ -z "$play" ]]; then
      echo skip
    elif ! is_code "$play"; then
      echo "invalid Play versionCode '${play}'" >&2
      exit 1
    elif (( play > latest )); then
      echo publish
    else
      echo skip
    fi
    ;;
  *)
    echo "usage: play-watch.sh {max-live-version-code|latest-version-code|decide} ..." >&2
    exit 2
    ;;
esac
