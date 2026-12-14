#!/usr/bin/env bash
# Tests for play-watch.sh with fake Play track responses. Run: bash .github/scripts/test-play-watch.sh
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
pw="${here}/play-watch.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail=0

# check NAME EXPECTED_OUTPUT EXPECTED_EXIT -- CMD...
check() {
  local name="$1" want="$2" want_rc="$3"; shift 4
  local got rc
  got=$("$@" 2>/dev/null); rc=$?
  if [[ "$got" == "$want" && "$rc" == "$want_rc" ]]; then
    echo "ok   - ${name}"
  else
    echo "FAIL - ${name}: got '${got}' (exit ${rc}), want '${want}' (exit ${want_rc})"
    fail=1
  fi
}

track() { printf '%s' "$2" > "${tmp}/$1.json"; echo "${tmp}/$1.json"; }

# --- max-live-version-code ---
f=$(track completed '{"track":"production","releases":[{"status":"completed","versionCodes":["302"]}]}')
check "completed release" 302 0 -- bash "$pw" max-live-version-code "$f"

f=$(track inprogress '{"track":"production","releases":[{"status":"inProgress","userFraction":0.1,"versionCodes":["305"]}]}')
check "inProgress (staged rollout) release" 305 0 -- bash "$pw" max-live-version-code "$f"

f=$(track halted '{"track":"production","releases":[{"status":"halted","versionCodes":["306"]}]}')
check "halted only -> none" "" 0 -- bash "$pw" max-live-version-code "$f"

f=$(track draft '{"track":"production","releases":[{"status":"draft","versionCodes":["307"]}]}')
check "draft only -> none" "" 0 -- bash "$pw" max-live-version-code "$f"

f=$(track multi '{"track":"production","releases":[
  {"status":"completed","versionCodes":["302"]},
  {"status":"inProgress","userFraction":0.2,"versionCodes":["310","304"]},
  {"status":"halted","versionCodes":["320"]},
  {"status":"draft","versionCodes":["330"]}]}')
check "multiple releases -> max of inProgress/completed" 310 0 -- bash "$pw" max-live-version-code "$f"

f=$(track numeric '{"releases":[{"status":"completed","versionCodes":[99, "1000"]}]}')
check "numeric compare, not string compare" 1000 0 -- bash "$pw" max-live-version-code "$f"

f=$(track noreleases '{"track":"production"}')
check "no releases field -> none" "" 0 -- bash "$pw" max-live-version-code "$f"

f=$(track emptyreleases '{"track":"production","releases":[]}')
check "empty releases -> none" "" 0 -- bash "$pw" max-live-version-code "$f"

f=$(track nocodes '{"releases":[{"status":"completed"}]}')
check "completed release without versionCodes -> none" "" 0 -- bash "$pw" max-live-version-code "$f"

f=$(track bad 'not json')
check "invalid JSON fails" "" 5 -- bash "$pw" max-live-version-code "$f"

# --- latest-version-code ---
check "latest tag parsed" 302 0 -- bash "$pw" latest-version-code "v1.4.0-302"
check "no latest release -> 0" 0 0 -- bash "$pw" latest-version-code ""
check "unparseable latest tag fails" "" 1 -- bash "$pw" latest-version-code "v1.4.0"

# --- decide ---
check "newer than latest -> publish" publish 0 -- bash "$pw" decide 305 302
check "same as latest -> skip" skip 0 -- bash "$pw" decide 302 302
check "older than latest -> skip" skip 0 -- bash "$pw" decide 301 302
check "no latest release -> publish" publish 0 -- bash "$pw" decide 302 0
check "no live Play release -> skip" skip 0 -- bash "$pw" decide "" 302
check "numeric compare 1000 > 999" publish 0 -- bash "$pw" decide 1000 999
check "garbage Play code fails" "" 1 -- bash "$pw" decide "abc" 302

if (( fail )); then echo "FAILED"; exit 1; fi
echo "all passed"
