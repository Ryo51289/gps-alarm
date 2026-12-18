#!/usr/bin/env bash
# Release checks of an iOS TestFlight build (docs/specs/T40.1.md §3.7, R1-R9), for .github/workflows/ios-testflight.yml.
# The checks and the self-test also run on Linux/WSL/Git Bash: no jq, no python. Plists are read as XML (on macOS
# `plutil -convert xml1` first, so binary plists work too) by a small awk reader (see `flat` below).
#
#   release-ci-check.sh check <Runner.app> --bundle <id> --version <x.y.z> --build <n>
#       [--settings <showBuildSettings.txt>] [--generated <Generated.xcconfig>] [--icon <Icon-App-1024x1024@1x.png>]
#       [--signed --team <TEAM>] [--ipa <file.ipa>]
#     R1 (--settings) Runner: SWIFT_ACTIVE_COMPILATION_CONDITIONS without NAPSTOP_DIAG, CODE_SIGN_ENTITLEMENTS =
#        Runner/Runner.entitlements, PRODUCT_BUNDLE_IDENTIFIER = <id>; NapStopLiveActivity: <id>.LiveActivity, no
#        CODE_SIGN_ENTITLEMENTS
#     R2 (--generated) no NAPSTOP_* name in DART_DEFINES (base64 entries)
#     R3 Info.plist: bundle id / version / build; usage strings; NSSupportsLiveActivities; UIBackgroundModes ==
#        [location]; ITSAppUsesNonExemptEncryption == false; none of the diag-only / Always / ATT keys
#     R4 no diag code: `strings -a Runner` has no Diag*Intent/Probe/Shortcuts (DiagShortcuts too) and no NAPSTOP_DIAG_FAKE_ALARMS; no
#        "Diag in Metadata.appintents
#     R5 no *.storekit, *.xcconfig, *.p8, *.p12, *.cer; *.mobileprovision only as embedded.mobileprovision of the
#        app/appex of a signed build
#     R6 (--icon) PNG 1024x1024, colour type 2 (RGB, no alpha)
#     R7 (--signed) signed entitlements of Runner and of the appex (allowed key set, Time Sensitive on Runner only,
#        no get-task-allow)
#     R8 (--signed) embedded.mobileprovision of app and appex: App Store profile of <TEAM>, not expired (< 30 days:
#        warning)
#     R9 (--ipa) the ipa holds Payload/Runner.app/ and its PlugIns/NapStopLiveActivity.appex/, no *.xcconfig
#     Report lines "- R<n> <label>: ok|FAILED|skipped (<detail>)" on stdout; exit 1 when one fails, 2 on bad usage.
#     Details hold key and file names only: never an entitlement value, a profile, the team id or a UUID.
#   release-ci-check.sh flat <plist>
#       Prints the plist as "<path>\t<type>\t<value>" lines (path parts joined by "/", array items by index; a dict or
#       array line comes after its children, value = number of children). Used by tf-build.sh.
#   release-ci-check.sh --self-test
#       Fake bundles (TA07): good unsigned and good signed must pass, 20 broken ones must fail with the right R code.
#
# Environment: NAPSTOP_STRINGS [strings], NAPSTOP_CODESIGN [codesign], NAPSTOP_SECURITY [security], NAPSTOP_UNZIP
#   [unzip], NAPSTOP_NO_PLUTIL=1 (read plists as XML even where plutil exists).
set -euo pipefail

die() {
  echo "::error::$*" >&2
  exit 2
}

# --- plist reader ------------------------------------------------------------------------------------------------

# XML of any plist on stdout (macOS: plutil converts binary plists); non-zero when unreadable.
plist_xml() {
  [ -f "$1" ] || return 1
  if [ "${NAPSTOP_NO_PLUTIL:-}" != 1 ] && command -v plutil >/dev/null 2>&1; then
    plutil -convert xml1 -o - "$1" 2>/dev/null
  else
    cat "$1"
  fi
}

# Flat form of an XML plist read on stdin. POSIX awk (BWK awk on macOS, gawk/mawk on Linux).
flat_xml() {
  tr -d '\r' | awk '
    function unesc(t) {
      gsub(/&lt;/, "<", t); gsub(/&gt;/, ">", t); gsub(/&quot;/, "\"", t); gsub(/&apos;/, "\047", t)
      gsub(/&amp;/, "\\&", t); gsub(/[\t\n]/, " ", t)
      return t
    }
    # Path of the next value of the container at depth (counts it).
    function next_path(   p) {
      if (depth == 0) return ""
      cnt[depth]++
      if (kind[depth] == "d") p = pk
      else p = cnt[depth] - 1
      return path[depth] == "" ? p "" : path[depth] "/" p
    }
    function emit(p, t, v) { if (p != "") print p "\t" t "\t" v }
    function text_until(endtag,   i, t) {
      i = index(s, endtag)
      if (i == 0) { bad = 1; return "" }
      t = substr(s, 1, i - 1); s = substr(s, i + length(endtag)); return t
    }
    { all = all $0 "\n" }
    END {
      s = all; depth = 0; bad = 0; seen = 0
      while (!bad && match(s, /<[^>]*>/)) {
        tag = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        if (tag ~ /^<[?!]/ || tag ~ /^<\/?plist/) continue
        seen = 1
        if (tag == "<dict>" || tag == "<array>") {
          p = next_path(); depth++; path[depth] = p; cnt[depth] = 0
          kind[depth] = (tag == "<dict>") ? "d" : "a"
        } else if (tag == "</dict>" || tag == "</array>") {
          if (depth == 0) { bad = 1; break }
          emit(path[depth], kind[depth] == "d" ? "dict" : "array", cnt[depth]); depth--
        } else if (tag == "<dict/>") { emit(next_path(), "dict", 0) }
        else if (tag == "<array/>") { emit(next_path(), "array", 0) }
        else if (tag == "<key>") { pk = unesc(text_until("</key>")) }
        else if (tag == "<string/>") { emit(next_path(), "string", "") }
        else if (tag == "<true/>" || tag == "<true>") { emit(next_path(), "true", "true") }
        else if (tag == "<false/>" || tag == "<false>") { emit(next_path(), "false", "false") }
        else if (tag == "</true>" || tag == "</false>") continue
        else if (tag == "<string>" || tag == "<date>" || tag == "<data>" || tag == "<integer>" || tag == "<real>") {
          t = substr(tag, 2, length(tag) - 2); p = next_path(); v = unesc(text_until("</" t ">"))
          if (t == "integer" || t == "real") gsub(/ /, "", v)
          emit(p, t, v)
        } else { bad = 1 }
      }
      if (bad || depth != 0 || !seen) exit 1
    }'
}

# flat <plist file> -> flat lines on stdout; non-zero when the file is missing or not a plist.
flat() {
  local xml
  xml="$(plist_xml "$1")" || return 1
  printf '%s\n' "$xml" | flat_xml
}

# On a flat file: fget <flat> <path> (value), ftype (type, empty when missing), farr (array items, one per line),
# ftop (top-level key names).
fget() { awk -F '\t' -v p="$2" '$1 == p { print $3; exit }' "$1"; }
ftype() { awk -F '\t' -v p="$2" '$1 == p { print $2; exit }' "$1"; }
farr() { awk -F '\t' -v p="$2/" 'index($1, p) == 1 && substr($1, length(p) + 1) ~ /^[0-9]+$/ { print $3 }' "$1"; }
ftop() { awk -F '\t' 'index($1, "/") == 0 { print $1 }' "$1"; }

# --- dates (GNU date on Linux, BSD date on macOS) ----------------------------------------------------------------

now_iso() { date -u +%Y-%m-%dT%H:%M:%SZ; }
iso_plus_days() {
  date -u -d "+$1 days" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v+"$1"d +%Y-%m-%dT%H:%M:%SZ
}

# --- check -------------------------------------------------------------------------------------------------------

failed=0
report() { # report <R> <label> <ok|FAILED|skipped> [detail]
  echo "- $1 $2: $3${4:+ ($4)}"
  [ "$3" != FAILED ] || failed=1
}

# showBuildSettings: value of <key> in the block of <target>; exit 1 when the key is missing.
setting() {
  awk -v t="$2" -v k="$3" '
    /^Build settings for action / { cur = $NF; sub(/:$/, "", cur); next }
    cur == t {
      line = $0; sub(/^[ \t]+/, "", line)
      if (index(line, k " = ") == 1) { print substr(line, length(k) + 4); found = 1; exit }
      if (line == k " =") { found = 1; exit }
    }
    END { exit found ? 0 : 1 }' "$1"
}
has_target() { grep -q "^Build settings for action [a-z]* and target $2:\$" "$1"; }

# decode_b64 <text>: base64 --decode (GNU and macOS 13+), -D for older macOS.
decode_b64() { printf '%s' "$1" | base64 --decode 2>/dev/null || printf '%s' "$1" | base64 -D 2>/dev/null; }

# NAPSTOP_* names among the DART_DEFINES of a Generated.xcconfig (one per line).
napstop_defines() {
  local line e name
  line="$(grep '^DART_DEFINES=' "$1" | head -n 1 | cut -d= -f2-)" || true
  local IFS=,
  for e in $line; do
    [ -n "$e" ] || continue
    name="$(decode_b64 "$e" | cut -d= -f1)" || name=""
    case "$name" in NAPSTOP_*) printf '%s\n' "$name" ;; esac
  done
}

# Entitlements of a signed bundle as flat lines in <out>; non-zero when unreadable.
entitlements_flat() {
  local bundle="$1" out="$2" cs="${NAPSTOP_CODESIGN:-codesign}" raw
  raw="$(mktemp)"
  if ! "$cs" -d --entitlements - --xml "$bundle" >"$raw" 2>/dev/null || ! flat_xml <"$raw" >"$out" 2>/dev/null; then
    "$cs" -d --entitlements :- "$bundle" >"$raw" 2>/dev/null || { rm -f "$raw"; return 1; }
    flat_xml <"$raw" >"$out" 2>/dev/null || { rm -f "$raw"; return 1; }
  fi
  rm -f "$raw"
}

# check_entitlements <bundle> <want application-identifier suffix> <time-sensitive yes|no> <team> -> problems, one per line
check_entitlements() {
  local bundle="$1" want_id="$2" ts="$3" team="$4" f k
  f="$(mktemp)"
  if ! entitlements_flat "$bundle" "$f"; then
    echo "entitlements unreadable"
    rm -f "$f"
    return 0
  fi
  [ "$(fget "$f" application-identifier)" = "$team.$want_id" ] || echo "application-identifier differs"
  [ "$(fget "$f" com.apple.developer.team-identifier)" = "$team" ] || echo "com.apple.developer.team-identifier differs"
  case "$(ftype "$f" get-task-allow)" in '' | false) ;; *) echo "get-task-allow is set" ;; esac
  if [ "$ts" = yes ]; then
    [ "$(ftype "$f" com.apple.developer.usernotifications.time-sensitive)" = true ] ||
      echo "com.apple.developer.usernotifications.time-sensitive missing"
  fi
  while IFS= read -r k; do
    case "$k" in
      application-identifier | com.apple.developer.team-identifier | get-task-allow | beta-reports-active | \
        keychain-access-groups) ;;
      com.apple.developer.usernotifications.time-sensitive) [ "$ts" = yes ] || echo "unexpected key $k" ;;
      *) echo "unexpected key $k" ;;
    esac
  done < <(ftop "$f")
  rm -f "$f"
}

# check_profile <embedded.mobileprovision> <team> -> problems, one per line; "warning: ..." lines are not failures.
check_profile() {
  local file="$1" team="$2" sec="${NAPSTOP_SECURITY:-security}" raw f exp
  [ -f "$file" ] || { echo "embedded.mobileprovision missing"; return 0; }
  raw="$(mktemp)"
  f="$(mktemp)"
  if ! "$sec" cms -D -i "$file" >"$raw" 2>/dev/null || ! flat_xml <"$raw" >"$f" 2>/dev/null; then
    echo "profile unreadable"
    rm -f "$raw" "$f"
    return 0
  fi
  [ -z "$(ftype "$f" ProvisionedDevices)" ] || echo "has ProvisionedDevices (not an App Store profile)"
  [ -z "$(ftype "$f" ProvisionsAllDevices)" ] || echo "has ProvisionsAllDevices (not an App Store profile)"
  [ "$(fget "$f" TeamIdentifier/0)" = "$team" ] || echo "TeamIdentifier differs"
  exp="$(fget "$f" ExpirationDate)"
  if [ -z "$exp" ] || [[ ! "$exp" > "$(now_iso)" ]]; then
    echo "expired"
  elif [[ "$exp" < "$(iso_plus_days 30)" ]]; then
    echo "warning: expires ${exp%%T*} (< 30 days)"
  fi
  rm -f "$raw" "$f"
}

# join_problems <label prefix> : stdin problem lines -> "a; b" (warnings excluded) on stdout
join_lines() { awk 'NF { printf "%s%s", (n++ ? "; " : ""), $0 }'; }

cmd_check() {
  local app="${1:-}"
  [ -n "$app" ] || die "usage: release-ci-check.sh check <Runner.app> --bundle <id> --version <x.y.z> --build <n> [...]"
  shift
  local bundle="" version="" build="" settings="" generated="" icon="" signed=false team="" ipa=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --bundle) bundle="${2:-}"; shift 2 ;;
      --version) version="${2:-}"; shift 2 ;;
      --build) build="${2:-}"; shift 2 ;;
      --settings) settings="${2:-}"; shift 2 ;;
      --generated) generated="${2:-}"; shift 2 ;;
      --icon) icon="${2:-}"; shift 2 ;;
      --signed) signed=true; shift ;;
      --team) team="${2:-}"; shift 2 ;;
      --ipa) ipa="${2:-}"; shift 2 ;;
      *) die "unknown argument '$1'" ;;
    esac
  done
  [ -d "$app" ] || die "$app is not a directory"
  [ -n "$bundle" ] && [ -n "$version" ] && [ -n "$build" ] || die "--bundle, --version and --build are required"
  if [ "$signed" = true ] && [ -z "$team" ]; then die "--signed needs --team"; fi
  local appex="$app/PlugIns/NapStopLiveActivity.appex"
  local tmp problems v
  tmp="$(mktemp -d)"
  # shellcheck disable=SC2064 # expand now: tmp is local
  trap "rm -rf '$tmp'" RETURN

  # R1
  if [ -z "$settings" ]; then
    report R1 "build settings" skipped "no --settings"
  elif [ ! -f "$settings" ]; then
    report R1 "build settings" FAILED "settings file missing"
  else
    problems=()
    if ! has_target "$settings" Runner; then
      problems+=("no Runner block")
    else
      v="$(setting "$settings" Runner SWIFT_ACTIVE_COMPILATION_CONDITIONS || true)"
      case " $v " in *" NAPSTOP_DIAG "*) problems+=("Runner SWIFT_ACTIVE_COMPILATION_CONDITIONS has NAPSTOP_DIAG") ;; esac
      [ "$(setting "$settings" Runner CODE_SIGN_ENTITLEMENTS || true)" = Runner/Runner.entitlements ] ||
        problems+=("Runner CODE_SIGN_ENTITLEMENTS is not Runner/Runner.entitlements")
      [ "$(setting "$settings" Runner PRODUCT_BUNDLE_IDENTIFIER || true)" = "$bundle" ] ||
        problems+=("Runner PRODUCT_BUNDLE_IDENTIFIER differs")
    fi
    if ! has_target "$settings" NapStopLiveActivity; then
      problems+=("no NapStopLiveActivity block")
    else
      [ "$(setting "$settings" NapStopLiveActivity PRODUCT_BUNDLE_IDENTIFIER || true)" = "$bundle.LiveActivity" ] ||
        problems+=("NapStopLiveActivity PRODUCT_BUNDLE_IDENTIFIER differs")
      [ -z "$(setting "$settings" NapStopLiveActivity CODE_SIGN_ENTITLEMENTS || true)" ] ||
        problems+=("NapStopLiveActivity has CODE_SIGN_ENTITLEMENTS")
    fi
    if [ "${#problems[@]}" -eq 0 ]; then
      report R1 "build settings (no NAPSTOP_DIAG, entitlements, bundle ids)" ok
    else
      report R1 "build settings" FAILED "$(printf '%s\n' "${problems[@]}" | join_lines)"
    fi
  fi

  # R2
  if [ -z "$generated" ]; then
    report R2 "dart-defines" skipped "no --generated"
  elif [ ! -f "$generated" ]; then
    report R2 "dart-defines" FAILED "Generated.xcconfig missing"
  else
    v="$(napstop_defines "$generated" | join_lines)"
    if [ -z "$v" ]; then report R2 "no NAPSTOP_* dart-define" ok; else report R2 "no NAPSTOP_* dart-define" FAILED "$v"; fi
  fi

  # R3
  local info="$tmp/info.flat"
  if ! flat "$app/Info.plist" >"$info" 2>/dev/null; then
    report R3 "Info.plist" FAILED "missing or unreadable"
  else
    problems=()
    [ "$(fget "$info" CFBundleIdentifier)" = "$bundle" ] || problems+=("CFBundleIdentifier differs")
    [ "$(fget "$info" CFBundleShortVersionString)" = "$version" ] || problems+=("CFBundleShortVersionString differs")
    [ "$(fget "$info" CFBundleVersion)" = "$build" ] || problems+=("CFBundleVersion differs")
    for v in NSLocationWhenInUseUsageDescription NSAlarmKitUsageDescription; do
      [ "$(ftype "$info" "$v")" = string ] && [ -n "$(fget "$info" "$v")" ] || problems+=("$v missing or empty")
    done
    [ "$(ftype "$info" NSSupportsLiveActivities)" = true ] || problems+=("NSSupportsLiveActivities is not true")
    [ "$(ftype "$info" UIBackgroundModes)" = array ] && [ "$(farr "$info" UIBackgroundModes | join_lines)" = location ] ||
      problems+=("UIBackgroundModes is not [location]")
    [ "$(ftype "$info" ITSAppUsesNonExemptEncryption)" = false ] || problems+=("ITSAppUsesNonExemptEncryption is not false")
    for v in NSLocationAlwaysAndWhenInUseUsageDescription NSLocationAlwaysUsageDescription UIFileSharingEnabled \
      LSSupportsOpeningDocumentsInPlace NSUserTrackingUsageDescription; do
      [ -z "$(ftype "$info" "$v")" ] || problems+=("has $v")
    done
    if [ "${#problems[@]}" -eq 0 ]; then
      report R3 "Info.plist (ids, version, usage strings, ITSAppUsesNonExemptEncryption, no diag keys)" ok
    else
      report R3 "Info.plist" FAILED "$(printf '%s\n' "${problems[@]}" | join_lines)"
    fi
  fi

  # R4 — awk reads the whole stream (`grep -q` would exit early and strings would die of SIGPIPE, T29.2 L1).
  problems=()
  if [ ! -f "$app/Runner" ]; then
    problems+=("Runner binary missing")
  else
    v="$("${NAPSTOP_STRINGS:-strings}" -a "$app/Runner" 2>/dev/null | awk '
      {
        if (match($0, /Diag[A-Za-z]*(Intent|Probe|Shortcuts)/)) { if (++c <= 3) print substr($0, RSTART, RLENGTH) }
        else if (index($0, "NAPSTOP_DIAG_FAKE_ALARMS")) { if (++c <= 3) print "NAPSTOP_DIAG_FAKE_ALARMS" }
      }' | join_lines || true)"
    [ -z "$v" ] || problems+=("Runner strings: $v")
  fi
  if [ -d "$app/Metadata.appintents" ]; then
    v="$(grep -rlF '"Diag' "$app/Metadata.appintents" 2>/dev/null | sed "s|^$app/||" | join_lines || true)"
    [ -z "$v" ] || problems+=("Diag action in $v")
  fi
  if [ "${#problems[@]}" -eq 0 ]; then
    report R4 "no diag code (Runner strings, App Intents metadata)" ok
  else
    report R4 "no diag code" FAILED "$(printf '%s\n' "${problems[@]}" | join_lines)"
  fi

  # R5
  v="$(cd "$app" && find . -type f \( -name '*.storekit' -o -name '*.xcconfig' -o -name '*.p8' -o -name '*.p12' \
    -o -name '*.cer' -o -name '*.mobileprovision' \) | sed 's|^\./||' | LC_ALL=C sort |
    while IFS= read -r f; do
      case "$f" in
        embedded.mobileprovision | PlugIns/*.appex/embedded.mobileprovision)
          case "$f" in PlugIns/*/*/*) echo "$f" ;; *) [ "$signed" = true ] || echo "$f" ;; esac ;;
        *) echo "$f" ;;
      esac
    done | head -n 5 | join_lines || true)"
  if [ -z "$v" ]; then report R5 "no storekit/xcconfig/key/certificate files" ok; else report R5 "bundle files" FAILED "$v"; fi

  # R6
  if [ -z "$icon" ]; then
    report R6 "icon 1024" skipped "no --icon"
  elif [ ! -f "$icon" ]; then
    report R6 "icon 1024" FAILED "$(basename "$icon") missing"
  else
    local b
    b="$(od -A n -t u1 -N 26 "$icon" | tr -s ' \n' ' ' | sed 's/^ //; s/ $//')"
    case "$b" in
      "137 80 78 71 13 10 26 10 0 0 0 13 73 72 68 82 0 0 4 0 0 0 4 0 "*" 2") report R6 "icon 1024x1024 RGB, no alpha" ok ;;
      "137 80 78 71 13 10 26 10 0 0 0 13 73 72 68 82 0 0 4 0 0 0 4 0 "*)
        report R6 "icon 1024" FAILED "colour type ${b##* } (App Store needs 2: RGB without alpha)" ;;
      *) report R6 "icon 1024" FAILED "not a 1024x1024 PNG" ;;
    esac
  fi

  # R7, R8
  if [ "$signed" != true ]; then
    report R7 "signed entitlements" skipped "unsigned"
    report R8 "provisioning profiles" skipped "unsigned"
  else
    v="$({
      check_entitlements "$app" "$bundle" yes "$team" | sed 's/^/Runner: /'
      if [ -d "$appex" ]; then
        check_entitlements "$appex" "$bundle.LiveActivity" no "$team" | sed 's/^/appex: /'
      else
        echo "appex missing"
      fi
    } | join_lines)"
    if [ -z "$v" ]; then
      report R7 "signed entitlements (Time Sensitive on Runner, no get-task-allow, no extra key)" ok
    else
      report R7 "signed entitlements" FAILED "$v"
    fi
    local p8
    p8="$({
      check_profile "$app/embedded.mobileprovision" "$team" | sed 's/^/app: /'
      check_profile "$appex/embedded.mobileprovision" "$team" | sed 's/^/appex: /'
    })"
    v="$(grep -v ': warning: ' <<<"$p8" | join_lines || true)"
    local warn
    warn="$(grep ': warning: ' <<<"$p8" | sed 's/: warning: /: /' | join_lines || true)"
    if [ -z "$v" ]; then
      report R8 "App Store profiles of the team, not expired" ok "${warn:+warning: $warn}"
    else
      report R8 "provisioning profiles" FAILED "$v"
    fi
  fi

  # R9
  if [ -z "$ipa" ]; then
    report R9 "ipa" skipped "no --ipa"
  elif [ ! -f "$ipa" ]; then
    report R9 "ipa" FAILED "$(basename "$ipa") missing"
  else
    local list="$tmp/ipa.list"
    problems=()
    if ! "${NAPSTOP_UNZIP:-unzip}" -Z1 "$ipa" >"$list" 2>/dev/null; then
      problems+=("not a zip")
    else
      grep -q '^Payload/Runner\.app/' "$list" || problems+=("no Payload/Runner.app/")
      grep -q '^Payload/Runner\.app/PlugIns/NapStopLiveActivity\.appex/' "$list" ||
        problems+=("no Payload/Runner.app/PlugIns/NapStopLiveActivity.appex/")
      v="$(grep -E '^Payload/[^/]+\.app/.*\.xcconfig$' "$list" | head -n 3 | join_lines || true)"
      [ -z "$v" ] || problems+=("xcconfig in the ipa: $v")
    fi
    if [ "${#problems[@]}" -eq 0 ]; then
      report R9 "ipa holds Runner.app and NapStopLiveActivity.appex" ok
    else
      report R9 "ipa" FAILED "$(printf '%s\n' "${problems[@]}" | join_lines)"
    fi
  fi

  if [ "$failed" -ne 0 ]; then
    echo "release checks: FAILED"
    return 1
  fi
  echo "release checks: ok"
}

# --- self-test ---------------------------------------------------------------------------------------------------

st_plist() { # <file> <body of the top dict>
  {
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
    echo '<plist version="1.0">'
    echo '<dict>'
    printf '%s\n' "$2"
    echo '</dict>'
    echo '</plist>'
  } >"$1"
}

ST_TEAM=TEAMSECRET1

st_info_body() { # [key to drop] [extra body]
  local drop="${1:-}"
  {
    echo '<key>CFBundleIdentifier</key><string>app.napstop</string>'
    echo '<key>CFBundleShortVersionString</key><string>0.1.0</string>'
    echo '<key>CFBundleVersion</key><string>42</string>'
    echo '<key>ITSAppUsesNonExemptEncryption</key><false/>'
    echo '<key>NSAlarmKitUsageDescription</key><string>NapStop đặt báo thức &amp; đánh thức bạn.</string>'
    echo '<key>NSLocationWhenInUseUsageDescription</key><string>NapStop dùng vị trí.</string>'
    echo '<key>NSSupportsLiveActivities</key><true/>'
    echo '<key>UIBackgroundModes</key><array><string>location</string></array>'
    echo '<key>UISupportedInterfaceOrientations~ipad</key><array/>'
    echo '<key>UIApplicationSceneManifest</key><dict><key>UISceneConfigurations</key><dict/></dict>'
  } | { if [ -n "$drop" ]; then grep -v "<key>$drop</key>"; else cat; fi; }
  [ -z "${2:-}" ] || printf '%s\n' "$2"
}

st_ent_body() { # <bundle id> <time-sensitive yes|no> [extra]
  echo "<key>application-identifier</key><string>$ST_TEAM.$1</string>"
  echo "<key>com.apple.developer.team-identifier</key><string>$ST_TEAM</string>"
  echo '<key>beta-reports-active</key><true/>'
  echo '<key>get-task-allow</key><false/>'
  echo "<key>keychain-access-groups</key><array><string>$ST_TEAM.*</string></array>"
  [ "$2" != yes ] || echo '<key>com.apple.developer.usernotifications.time-sensitive</key><true/>'
  printf '%s\n' "${3:-}"
}

st_profile_body() { # [expiration] [extra]
  echo '<key>AppIDName</key><string>NapStop</string>'
  echo '<key>DeveloperCertificates</key><array><data>'
  echo 'TUlJQ2VEQ0NBV0NnQXdJQkFnSUJBVEFOQmdrcWhraUc5dzBCQVFzRkFEQVFNUTR3REFZRFZRUURFd1ZoYkdsalpU'
  echo '</data></array>'
  echo "<key>ExpirationDate</key><date>${1:-2099-01-01T00:00:00Z}</date>"
  echo "<key>TeamIdentifier</key><array><string>$ST_TEAM</string></array>"
  echo '<key>UUID</key><string>00000000-1111-2222-3333-444444444444</string>'
  echo "<key>Entitlements</key><dict><key>get-task-allow</key><false/></dict>"
  printf '%s\n' "${2:-}"
}

# st_case <name> -> fresh case dir with a good app, settings, generated, icon, side files; prints the dir.
st_case() {
  local d="$ST_TMP/$1" app
  rm -rf "$d"
  app="$d/Runner.app"
  mkdir -p "$app/PlugIns/NapStopLiveActivity.appex" "$app/Metadata.appintents" "$d/side"
  st_plist "$app/Info.plist" "$(st_info_body)"
  : >"$app/Runner"
  st_plist "$app/PlugIns/NapStopLiveActivity.appex/Info.plist" \
    '<key>CFBundleIdentifier</key><string>app.napstop.LiveActivity</string>'
  echo '{"actions":{"StopAlarmIntent":{"identifier":"StopAlarmIntent"}}}' >"$app/Metadata.appintents/extract.actionsdata"
  printf '%s\n' 'swift_once' 'StopAlarmIntent' 'Diagnostics are off' >"$d/side/strings.txt"
  cat >"$d/settings.txt" <<'TXT'
Command line invocation:
    /usr/bin/xcodebuild -showBuildSettings

Build settings for action build and target Runner:
    CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements
    PRODUCT_BUNDLE_IDENTIFIER = app.napstop
    SWIFT_ACTIVE_COMPILATION_CONDITIONS =

Build settings for action build and target NapStopLiveActivity:
    CODE_SIGN_ENTITLEMENTS =
    PRODUCT_BUNDLE_IDENTIFIER = app.napstop.LiveActivity
    SWIFT_ACTIVE_COMPILATION_CONDITIONS =
TXT
  # FLUTTER_X=1 and TRACK=true, as Flutter writes them (base64, comma-separated).
  printf 'FLUTTER_ROOT=/x\nDART_DEFINES=%s,%s\n' "$(printf 'FLUTTER_X=1' | base64)" "$(printf 'TRACK=true' | base64)" \
    >"$d/Generated.xcconfig"
  printf '\211PNG\r\n\032\n\000\000\000\015IHDR\000\000\004\000\000\000\004\000\010\002' >"$d/icon.png"
  printf '%s\n' 'Payload/' 'Payload/Runner.app/' 'Payload/Runner.app/Info.plist' \
    'Payload/Runner.app/PlugIns/NapStopLiveActivity.appex/' 'Payload/Runner.app/PlugIns/NapStopLiveActivity.appex/Info.plist' \
    >"$d/NapStop.ipa"
  printf '%s\n' "$d"
}

st_sign() { # <case dir> : signed variant (embedded profiles + entitlements of a good signed build)
  local d="$1"
  : >"$d/Runner.app/embedded.mobileprovision"
  : >"$d/Runner.app/PlugIns/NapStopLiveActivity.appex/embedded.mobileprovision"
  st_plist "$d/side/Runner.app.ent" "$(st_ent_body app.napstop yes)"
  st_plist "$d/side/NapStopLiveActivity.appex.ent" "$(st_ent_body app.napstop.LiveActivity no)"
  st_plist "$d/side/Runner.app.prof" "$(st_profile_body)"
  st_plist "$d/side/NapStopLiveActivity.appex.prof" "$(st_profile_body)"
}

cmd_self_test() {
  ST_TMP="$(mktemp -d)"
  # shellcheck disable=SC2064 # expand now
  trap "rm -rf '$ST_TMP'" RETURN
  local bin="$ST_TMP/bin"
  mkdir -p "$bin"
  # Fakes: each reads the side files of the case ($NAPSTOP_ST_SIDE).
  cat >"$bin/strings" <<'EOF'
#!/usr/bin/env bash
[ "$1" = -a ] && [ -f "$2" ] || exit 2
if [ -f "$NAPSTOP_ST_SIDE/strings.txt" ]; then cat "$NAPSTOP_ST_SIDE/strings.txt"; fi
EOF
  cat >"$bin/codesign" <<'EOF'
#!/usr/bin/env bash
[ "$1" = -d ] && [ "$2" = --entitlements ] || exit 2
for last; do :; done
f="$NAPSTOP_ST_SIDE/$(basename "$last").ent"
[ -f "$f" ] && cat "$f"
EOF
  cat >"$bin/security" <<'EOF'
#!/usr/bin/env bash
[ "$1" = cms ] && [ "$2" = -D ] && [ "$3" = -i ] && [ -f "$4" ] || exit 2
f="$NAPSTOP_ST_SIDE/$(basename "$(dirname "$4")").prof"
[ -f "$f" ] && cat "$f"
EOF
  cat >"$bin/unzip" <<'EOF'
#!/usr/bin/env bash
[ "$1" = -Z1 ] && [ -f "$2" ] || exit 9
cat "$2"
EOF
  chmod +x "$bin"/*
  export NAPSTOP_STRINGS="$bin/strings" NAPSTOP_CODESIGN="$bin/codesign" NAPSTOP_SECURITY="$bin/security" \
    NAPSTOP_UNZIP="$bin/unzip" NAPSTOP_NO_PLUTIL=1

  local pass=0 fails=0 all_out="$ST_TMP/all.out"
  : >"$all_out"
  # run_case <want rc 0|1> <want failed R or -> <name> <case dir> <signed true|false>
  run_case() {
    local want="$1" want_r="$2" name="$3" d="$4" signed="$5" rc=0 args got
    args=(--bundle app.napstop --version 0.1.0 --build 42 --settings "$d/settings.txt" --generated "$d/Generated.xcconfig"
      --icon "$d/icon.png" --ipa "$d/NapStop.ipa")
    [ "$signed" != true ] || args+=(--signed --team "$ST_TEAM")
    (NAPSTOP_ST_SIDE="$d/side" cmd_check "$d/Runner.app" "${args[@]}") >"$ST_TMP/out" 2>&1 || rc=$?
    cat "$ST_TMP/out" >>"$all_out"
    got="$(sed -n 's/^- \(R[0-9]\) .*: FAILED.*/\1/p' "$ST_TMP/out" | paste -sd ' ' -)"
    if [ "$rc" = "$want" ] && [ "${got:--}" = "$want_r" ]; then
      pass=$((pass + 1))
    else
      fails=$((fails + 1))
      echo "self-test FAIL: $name -> exit $rc, failed '${got:--}' (want exit $want, failed '$want_r')" >&2
      sed 's/^/    /' "$ST_TMP/out" >&2
    fi
  }

  local d
  d="$(st_case good)"
  run_case 0 - "good unsigned bundle" "$d" false
  grep -q '^- R7 .*: skipped' "$ST_TMP/out" && grep -q '^- R1 .*: ok' "$ST_TMP/out" || {
    fails=$((fails + 1)); echo "self-test FAIL: good unsigned: R1 ok / R7 skipped lines" >&2; }

  d="$(st_case good-signed)"
  st_sign "$d"
  run_case 0 - "good signed bundle" "$d" true
  grep -q '^- R8 .*: ok' "$ST_TMP/out" || { fails=$((fails + 1)); echo "self-test FAIL: good signed: R8 ok line" >&2; }

  # (1)-(4) Info.plist keys
  d="$(st_case always)"
  st_plist "$d/Runner.app/Info.plist" "$(st_info_body '' '<key>NSLocationAlwaysAndWhenInUseUsageDescription</key><string>x</string>')"
  run_case 1 R3 "(1) Always usage string" "$d" false
  d="$(st_case file-sharing)"
  st_plist "$d/Runner.app/Info.plist" "$(st_info_body '' '<key>UIFileSharingEnabled</key><true/>')"
  run_case 1 R3 "(2) UIFileSharingEnabled" "$d" false
  d="$(st_case no-its)"
  st_plist "$d/Runner.app/Info.plist" "$(st_info_body ITSAppUsesNonExemptEncryption)"
  run_case 1 R3 "(3) ITSAppUsesNonExemptEncryption missing" "$d" false
  d="$(st_case its-true)"
  st_plist "$d/Runner.app/Info.plist" \
    "$(st_info_body ITSAppUsesNonExemptEncryption '<key>ITSAppUsesNonExemptEncryption</key><true/>')"
  run_case 1 R3 "(4) ITSAppUsesNonExemptEncryption true" "$d" false

  # (5), (6) diag code
  d="$(st_case diag-strings)"
  echo '_$s6Runner17DiagRingNowIntentVMn' >>"$d/side/strings.txt"
  run_case 1 R4 "(5) DiagRingNowIntent in Runner" "$d" false
  d="$(st_case diag-metadata)"
  echo '{"actions":{"DiagCrashIntent":{"identifier":"DiagCrashIntent"}}}' >"$d/Runner.app/Metadata.appintents/extract.actionsdata"
  run_case 1 R4 "(6) DiagCrashIntent in Metadata.appintents" "$d" false

  # (7), (8) ids
  d="$(st_case bundle-id)"
  sed -i.bak 's|<string>app.napstop</string>|<string>app.other</string>|' "$d/Runner.app/Info.plist" && rm -f "$d/Runner.app/Info.plist.bak"
  run_case 1 R3 "(7) wrong bundle id" "$d" false
  d="$(st_case build-number)"
  sed -i.bak 's|<string>42</string>|<string>41</string>|' "$d/Runner.app/Info.plist" && rm -f "$d/Runner.app/Info.plist.bak"
  run_case 1 R3 "(8) wrong CFBundleVersion" "$d" false

  # (9), (10) settings, dart-defines
  d="$(st_case settings-diag)"
  # First block (Runner) only.
  awk '!done && /SWIFT_ACTIVE_COMPILATION_CONDITIONS =/ { sub(/=.*/, "= DEBUG NAPSTOP_DIAG"); done = 1 } { print }' \
    "$d/settings.txt" >"$d/s.new" && mv "$d/s.new" "$d/settings.txt"
  run_case 1 R1 "(9) NAPSTOP_DIAG in the Runner settings" "$d" false
  d="$(st_case defines)"
  printf 'DART_DEFINES=%s,%s\n' "$(printf 'FLUTTER_X=1' | base64)" "$(printf 'NAPSTOP_TELEMETRY=on' | base64)" \
    >"$d/Generated.xcconfig"
  run_case 1 R2 "(10) DART_DEFINES with NAPSTOP_TELEMETRY" "$d" false

  # (11)-(14) entitlements
  d="$(st_case ent-no-ts)"
  st_sign "$d"
  st_plist "$d/side/Runner.app.ent" "$(st_ent_body app.napstop no)"
  run_case 1 R7 "(11) signed without time-sensitive" "$d" true
  d="$(st_case ent-task-allow)"
  st_sign "$d"
  st_plist "$d/side/Runner.app.ent" "$(st_ent_body app.napstop yes | sed 's|<key>get-task-allow</key><false/>|<key>get-task-allow</key><true/>|')"
  run_case 1 R7 "(12) get-task-allow true" "$d" true
  d="$(st_case ent-extra)"
  st_sign "$d"
  st_plist "$d/side/Runner.app.ent" \
    "$(st_ent_body app.napstop yes '<key>com.apple.developer.healthkit</key><string>HEALTHVALUE9</string>')"
  run_case 1 R7 "(13) unknown key com.apple.developer.healthkit" "$d" true
  if ! grep -q 'unexpected key com.apple.developer.healthkit' "$ST_TMP/out" || grep -q HEALTHVALUE9 "$ST_TMP/out"; then
    fails=$((fails + 1)); echo "self-test FAIL: (13) must name the key and not print its value" >&2
  fi
  d="$(st_case ent-appex-ts)"
  st_sign "$d"
  st_plist "$d/side/NapStopLiveActivity.appex.ent" "$(st_ent_body app.napstop.LiveActivity yes)"
  run_case 1 R7 "(14) appex with time-sensitive" "$d" true

  # (15), (16) profiles
  d="$(st_case prof-devices)"
  st_sign "$d"
  st_plist "$d/side/Runner.app.prof" "$(st_profile_body '' '<key>ProvisionedDevices</key><array><string>00008110-AAAA</string></array>')"
  run_case 1 R8 "(15) profile with ProvisionedDevices" "$d" true
  d="$(st_case prof-expired)"
  st_sign "$d"
  st_plist "$d/side/NapStopLiveActivity.appex.prof" "$(st_profile_body 2001-01-01T00:00:00Z)"
  run_case 1 R8 "(16) expired profile" "$d" true

  # Not a case of TA07: a profile expiring in 10 days is ok with a warning.
  d="$(st_case prof-soon)"
  st_sign "$d"
  st_plist "$d/side/Runner.app.prof" "$(st_profile_body "$(iso_plus_days 10)")"
  run_case 0 - "profile expiring soon (warning)" "$d" true
  grep -q '^- R8 .*: ok (warning: app: expires ' "$ST_TMP/out" || {
    fails=$((fails + 1)); echo "self-test FAIL: R8 warning line" >&2; }

  # (17)-(19) files, icon, ipa
  d="$(st_case storekit)"
  : >"$d/Runner.app/NapStopPro.storekit"
  run_case 1 R5 "(17) .storekit in the bundle" "$d" false
  d="$(st_case icon-alpha)"
  printf '\211PNG\r\n\032\n\000\000\000\015IHDR\000\000\004\000\000\000\004\000\010\006' >"$d/icon.png"
  run_case 1 R6 "(18) icon with alpha (colour type 6)" "$d" false
  d="$(st_case ipa-no-plugins)"
  printf '%s\n' 'Payload/' 'Payload/Runner.app/' 'Payload/Runner.app/Info.plist' >"$d/NapStop.ipa"
  run_case 1 R9 "(19) ipa without PlugIns" "$d" false

  # (20) the match follows 8 MB of output (far above the 64 KiB pipe buffer; T29.2 L1).
  d="$(st_case large)"
  { head -c 8000000 /dev/zero | tr '\0' 'a'; echo; echo 'DiagCommuteProbe'; } >"$d/side/strings.txt"
  run_case 1 R4 "(20) diag string after 8 MB" "$d" false

  # Review T40.1 #3: names with no capital between Diag and the suffix (an AppShortcutsProvider "DiagShortcuts").
  d="$(st_case diag-shortcuts)"
  echo '_$s6Runner13DiagShortcutsVMn' >>"$d/side/strings.txt"
  run_case 1 R4 "DiagShortcuts in Runner" "$d" false

  # Extra: an unsigned build must not carry a provisioning profile; flat reader on an array root.
  d="$(st_case unsigned-profile)"
  : >"$d/Runner.app/embedded.mobileprovision"
  run_case 1 R5 "embedded.mobileprovision in an unsigned build" "$d" false

  if grep -q "$ST_TEAM" "$all_out"; then
    fails=$((fails + 1))
    echo "self-test FAIL: the team id reached the output" >&2
  fi
  if grep -q '00000000-1111-2222-3333-444444444444' "$all_out"; then
    fails=$((fails + 1))
    echo "self-test FAIL: a profile UUID reached the output" >&2
  fi
  # Flat reader: nested paths, entities, counts.
  st_plist "$ST_TMP/flat.plist" '<key>a</key><array><string>x &amp; y</string><dict><key>k</key><integer> 3 </integer></dict></array><key>b</key><dict/>'
  local fl
  fl="$(flat "$ST_TMP/flat.plist" | paste -sd '|' -)"
  if [ "$fl" = $'a/0\tstring\tx & y|a/1/k\tinteger\t3|a/1\tdict\t1|a\tarray\t2|b\tdict\t0' ]; then
    pass=$((pass + 1))
  else
    fails=$((fails + 1)); echo "self-test FAIL: flat reader: $fl" >&2
  fi
  if printf '<plist><dict><key>a</key><string>x</string></plist>' | flat_xml >/dev/null 2>&1; then
    fails=$((fails + 1)); echo "self-test FAIL: flat reader accepted a broken plist" >&2
  else
    pass=$((pass + 1))
  fi

  echo "release-ci-check self-test: $pass passed, $fails failed"
  [ "$fails" -eq 0 ]
}

case "${1:-}" in
  check) shift; cmd_check "$@" ;;
  flat) [ -n "${2:-}" ] || die "usage: release-ci-check.sh flat <plist>"; flat "$2" ;;
  --self-test) cmd_self_test ;;
  -h | --help) sed -n '2,/^set -euo/p' "${BASH_SOURCE[0]}" | sed '$d' ;;
  *) die "usage: release-ci-check.sh check <Runner.app> --bundle <id> --version <x.y.z> --build <n> [...] | flat <plist> | --self-test" ;;
esac
