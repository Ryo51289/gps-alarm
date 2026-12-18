#!/usr/bin/env bash
# Picks the mode of ios-testflight.yml from the event, the branch and the dispatch inputs (docs/specs/T40.1.md §3.8).
#
# usage: tf-plan.sh <event_name> <ref_name> [dispatch_mode] [dispatch_internal_only]
# stdout: two lines "mode=upload|dry" and "internal_only=true|false" (the plan job appends them to $GITHUB_OUTPUT)
# exit 2 with a message on stderr for an unknown branch, input or event; stdout stays empty then.
#
# push release/testflight -> upload; push ci/tf-dry-<id>, <id> = [A-Za-z0-9._-]+ -> dry; both internal_only=true.
# workflow_dispatch: mode upload|dry and internal_only true|false ('' -> true) from the inputs, any ref (the Environment
# `testflight` only admits main and release/testflight, and the job checks the commit is on main).
# No network, bash only.
set -euo pipefail

fail() {
  echo "::error::$*" >&2
  exit 2
}

event="${1:-}"
ref="${2:-}"
mode_in="${3:-}"
internal_in="${4:-}"

case "$event" in
  push)
    internal=true
    case "$ref" in
      release/testflight) mode=upload ;;
      ci/tf-dry-*)
        id="${ref#ci/tf-dry-}"
        [[ "$id" =~ ^[A-Za-z0-9._-]+$ ]] || fail "branch '$ref' needs an id after ci/tf-dry- made of [A-Za-z0-9._-]"
        mode=dry
        ;;
      *) fail "branch '$ref' does not start a TestFlight run; use release/testflight (upload) or ci/tf-dry-<id> (dry)" ;;
    esac
    ;;
  workflow_dispatch)
    case "$mode_in" in
      upload | dry) mode="$mode_in" ;;
      *) fail "dispatch input mode must be upload or dry, got '$mode_in'" ;;
    esac
    case "$internal_in" in
      '' | true) internal=true ;;
      false) internal=false ;;
      *) fail "dispatch input internal_only must be true or false, got '$internal_in'" ;;
    esac
    ;;
  *)
    fail "unsupported event '$event' (push to release/testflight or ci/tf-dry-<id>, or workflow_dispatch)"
    ;;
esac

printf 'mode=%s\ninternal_only=%s\n' "$mode" "$internal"
