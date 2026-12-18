#!/usr/bin/env bash
# Table test for tf-plan.sh (docs/specs/T40.1.md §3.8, TA06). Run: bash .github/scripts/tf-plan.test.sh
set -euo pipefail
script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/tf-plan.sh"

pass=0
failed=0

# check <expected exit> <expected "mode internal_only" or "-"> <args...>
check() {
  local want_rc="$1" want="$2" out rc got
  shift 2
  set +e
  out="$(bash "$script" "$@" 2>/dev/null)"
  rc=$?
  set -e
  if [ "$want" = "-" ]; then
    got="-"
    [ -z "$out" ] || got="unexpected stdout: $out"
  else
    got="$(printf '%s\n' "$out" | sed -n 's/^\(mode\|internal_only\)=//p' | paste -sd ' ' -)"
    if [ "$(printf '%s\n' "$out" | cut -d= -f1 | paste -sd ' ' -)" != "mode internal_only" ]; then
      got="bad keys: $out"
    fi
  fi
  if [ "$rc" = "$want_rc" ] && [ "$got" = "$want" ]; then
    pass=$((pass + 1))
  else
    failed=$((failed + 1))
    echo "FAIL: $* -> rc=$rc '$got' (want rc=$want_rc '$want')"
  fi
}

#     rc  mode internal      event / ref / mode / internal_only
check 0 "upload true" push release/testflight
check 0 "dry true" push ci/tf-dry-t401
check 0 "dry true" push ci/tf-dry-a.b_c-1
check 2 - push ci/tf-dry-
check 2 - push ci/tf-dry-a/b
check 2 - push release/testflight2
check 2 - push release/x
check 2 - push ci/ios-all-x
check 2 - push main
check 2 - push ''
check 0 "upload true" workflow_dispatch main upload true
check 0 "upload false" workflow_dispatch main upload false
check 0 "upload true" workflow_dispatch main upload ''
check 0 "dry true" workflow_dispatch main dry
check 0 "dry false" workflow_dispatch feature/x dry false
check 0 "upload true" workflow_dispatch release/testflight upload true
check 2 - workflow_dispatch main nope true
check 2 - workflow_dispatch main '' true
check 2 - workflow_dispatch main upload maybe
check 2 - schedule main
check 2 - pull_request ci/tf-dry-x
check 2 - '' ''

# The error names the problem and never reaches stdout.
err="$(bash "$script" push ci/tf-dry- 2>&1 >/dev/null || true)"
case "$err" in
  *"::error::"*"ci/tf-dry-"*) pass=$((pass + 1)) ;;
  *) failed=$((failed + 1)); echo "FAIL: error message: $err" ;;
esac

echo "tf-plan.test: $pass passed, $failed failed"
[ "$failed" -eq 0 ]
