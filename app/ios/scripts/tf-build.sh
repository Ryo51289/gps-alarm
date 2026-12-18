#!/usr/bin/env bash
# Build steps of .github/workflows/ios-testflight.yml (docs/specs/T40.1.md §3.5, §3.6): archive, sign, export and upload
# a TestFlight build with xcodebuild only (no fastlane). Never `set -x`; never prints a secret, the team id or a UUID.
#
# usage: tf-build.sh <command> [args]
#   preflight <dry|upload>        tools, `flutter build ios --config-only`, ExportOptions keys in `xcodebuild -help`,
#                                 no Diag.xcconfig / stale Signing.xcconfig; upload: the 3 App Store Connect secrets
#   signing-setup                 upload only. manual when IOS_DIST_P12_BASE64 is set (temporary keychain, 2 App Store
#                                 profiles checked and installed), else automatic (IOS_TEAM_ID). Writes the .p8 key and
#                                 ios/Flutter/Signing.xcconfig; exports NAPSTOP_* to $GITHUB_ENV (stdout KEY=VALUE without)
#   configure <build_number>      drops pubspec default-flavor (flutter#176820), pub get, `flutter build ios --release
#                                 --config-only --no-codesign --build-number N` (no dart-define); no NAPSTOP_* define
#   archive <dry|upload> <path>   xcodebuild archive (dry: CODE_SIGNING_ALLOWED=NO)
#   export-options <export|upload> <internal_only true|false> <out.plist>
#   export <archive> <dir>        signed IPA in <dir> (checked before the upload)
#   upload <archive>              exportArchive with destination=upload
#   cleanup                       keychain, installed profiles, key, p12, Signing.xcconfig (never fails)
#   --self-test                   stubs for security / xcodebuild / flutter / curl (TA08); runs on Linux/WSL
# Environment in: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_BASE64 (upload); IOS_DIST_P12_BASE64, IOS_DIST_P12_PASSWORD,
#   IOS_PROFILE_APP_BASE64, IOS_PROFILE_APPEX_BASE64 (manual); IOS_TEAM_ID (automatic: required; manual: compared);
#   NAPSTOP_INTERNAL_ONLY [true]; NAPSTOP_TF_ROOT [app/]; RUNNER_TEMP [TMPDIR].
#   Tools: NAPSTOP_XCODEBUILD, NAPSTOP_SECURITY, NAPSTOP_FLUTTER, NAPSTOP_CURL; NAPSTOP_PROFILES_DIRS (':'-separated,
#   default: both places Xcode reads profiles from).
# Environment out ($GITHUB_ENV): NAPSTOP_SIGNING_MODE, NAPSTOP_TEAM_ID, NAPSTOP_ASC_KEY_PATH, NAPSTOP_KEYCHAIN,
#   NAPSTOP_PROFILE_APP_UUID, NAPSTOP_PROFILE_APPEX_UUID, NAPSTOP_BUNDLE_ID. Under GitHub Actions the team id and the
#   UUIDs are masked (::add-mask::) before they are written.
# Output: "- <step>: ok|FAILED (<reason without secret>)"; errors as "::error::" on stderr. Bash 3.2 compatible (macOS).
set -euo pipefail

SELF="${BASH_SOURCE[0]}"
SCRIPTS="$(cd "$(dirname "$SELF")" && pwd)"
ROOT="${NAPSTOP_TF_ROOT:-$(cd "$SCRIPTS/../.." && pwd)}"
TMP_ROOT="${RUNNER_TEMP:-${TMPDIR:-/tmp}}"
XB="${NAPSTOP_XCODEBUILD:-xcodebuild}"
SEC="${NAPSTOP_SECURITY:-security}"
FL="${NAPSTOP_FLUTTER:-flutter}"
CURL="${NAPSTOP_CURL:-curl}"
KEYCHAIN="$TMP_ROOT/napstop-signing.keychain-db"
STATE="$TMP_ROOT/napstop-signing.state"
EXPORT_KEYS="method destination teamID signingStyle signingCertificate provisioningProfiles uploadSymbols manageAppVersionAndBuildNumber testFlightInternalTestingOnly"

fail() { # fail <step> <reason>
  echo "- $1: FAILED ($2)"
  echo "::error::$1: $2" >&2
  exit 1
}
ok() { echo "- $1: ok${2:+ ($2)}"; }
usage() {
  echo "::error::usage: tf-build.sh preflight|signing-setup|configure|archive|export-options|export|upload|cleanup|--self-test" >&2
  exit 2
}

flat() { bash "$SCRIPTS/release-ci-check.sh" flat "$1"; }
fval() { awk -F '\t' -v p="$2" '$1 == p { print $3; exit }' "$1"; }
ftyp() { awk -F '\t' -v p="$2" '$1 == p { print $2; exit }' "$1"; }

bundle_id() {
  local f="$ROOT/ios/Flutter/AppIdentity.xcconfig" v
  v="$(sed -nE 's/^NAPSTOP_BUNDLE_ID[[:space:]]*=[[:space:]]*([A-Za-z0-9.-]+)[[:space:]]*$/\1/p' "$f" 2>/dev/null | head -n 1)"
  [ -n "$v" ] || fail config "NAPSTOP_BUNDLE_ID not found in ios/Flutter/AppIdentity.xcconfig"
  printf '%s\n' "$v"
}

# out <KEY> <VALUE> [mask]: to $GITHUB_ENV, else stdout. Under Actions a masked value is first announced with
# "::add-mask::<value>" on stdout (where the runner reads workflow commands). The workflow drops every "^::" line
# before a step log goes into summary.md (review T40.1 #1); the self-test checks both.
out() {
  if [ "${3:-}" = mask ] && [ "${GITHUB_ACTIONS:-}" = true ]; then echo "::add-mask::$2"; fi
  if [ -n "${GITHUB_ENV:-}" ]; then printf '%s=%s\n' "$1" "$2" >>"$GITHUB_ENV"; else printf '%s=%s\n' "$1" "$2"; fi
}

need() { command -v "$1" >/dev/null 2>&1 || fail preflight "$2 not found"; }

# decode <secret var name> <file>: base64 secret into a file (umask 077 by the caller); only the name is ever printed.
decode() {
  local name="$1" file="$2"
  [ -n "${!name:-}" ] || fail signing "secret $name missing"
  if ! printf '%s' "${!name}" | base64 --decode >"$file" 2>/dev/null || [ ! -s "$file" ]; then
    rm -f "$file"
    fail signing "secret $name is not base64"
  fi
}

# --- commands ----------------------------------------------------------------------------------------------------

cmd_preflight() {
  local mode="${1:-}" help k v
  case "$mode" in dry | upload) ;; *) usage ;; esac
  need "$XB" xcodebuild
  need "$FL" flutter
  [ "$mode" != upload ] || need "$SEC" security
  # awk reads the whole help (grep -q could end the pipe early).
  "$FL" build ios --help 2>/dev/null | awk '/--config-only/ { f = 1 } END { exit !f }' ||
    fail preflight "flutter build ios has no --config-only"
  help="$("$XB" -help 2>&1 || true)"
  for k in $EXPORT_KEYS; do
    grep -Eq "^[[:space:]]*$k[[:space:]]*:" <<<"$help" || fail preflight "xcodebuild -help lacks export option $k"
  done
  [ ! -e "$ROOT/ios/Flutter/Diag.xcconfig" ] || fail preflight "Diag.xcconfig present: release builds never have it (D5)"
  [ ! -e "$ROOT/ios/Flutter/Signing.xcconfig" ] || fail preflight "stale Signing.xcconfig"
  bundle_id >/dev/null
  if [ "$mode" = upload ]; then
    for v in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8_BASE64; do
      [ -n "${!v:-}" ] || fail preflight "secret $v missing"
    done
    [[ "$ASC_KEY_ID" =~ ^[A-Z0-9]{10}$ ]] || fail preflight "ASC_KEY_ID format"
  fi
  ok preflight "$mode, export options and --config-only present"
}

# check_profile <role app|appex> <decoded .mobileprovision> <want bundle id> -> sets P_UUID, P_TEAM, P_EXP
check_profile() {
  local role="$1" file="$2" want="$3" plist fl now soon
  plist="$TMP_ROOT/napstop-$role.plist"
  fl="$TMP_ROOT/napstop-$role.flat"
  "$SEC" cms -D -i "$file" >"$plist" 2>/dev/null || fail signing "$role profile is not a provisioning profile"
  flat "$plist" >"$fl" 2>/dev/null || fail signing "$role profile is not a provisioning profile"
  P_UUID="$(fval "$fl" UUID)"
  P_TEAM="$(fval "$fl" TeamIdentifier/0)"
  P_EXP="$(fval "$fl" ExpirationDate)"
  [[ "$P_UUID" =~ ^[0-9A-Fa-f-]{36}$ ]] || fail signing "$role profile has no UUID"
  [[ "$P_TEAM" =~ ^[A-Z0-9]{10}$ ]] || fail signing "$role profile has no team"
  [ "$(fval "$fl" Entitlements/application-identifier)" = "$P_TEAM.$want" ] ||
    fail signing "$role profile is for another app id (want $want)"
  if [ -n "$(ftyp "$fl" ProvisionedDevices)" ] || [ -n "$(ftyp "$fl" ProvisionsAllDevices)" ] ||
    [ "$(ftyp "$fl" Entitlements/get-task-allow)" = true ]; then
    fail signing "$role profile is not an App Store profile"
  fi
  if [ "$role" = app ] &&
    [ "$(ftyp "$fl" Entitlements/com.apple.developer.usernotifications.time-sensitive)" != true ]; then
    fail signing "app profile lacks Time Sensitive: enable the capability on the App ID, then regenerate the profile"
  fi
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  soon="$(date -u -d '+30 days' +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -v+30d +%Y-%m-%dT%H:%M:%SZ)"
  [ -n "$P_EXP" ] && [[ "$P_EXP" > "$now" ]] || fail signing "$role profile expired"
  if [[ "$P_EXP" < "$soon" ]]; then echo "::warning::$role profile expires ${P_EXP%%T*} (< 30 days)" >&2; fi
  rm -f "$plist" "$fl"
}

profile_dirs() {
  if [ -n "${NAPSTOP_PROFILES_DIRS:-}" ]; then
    tr ':' '\n' <<<"$NAPSTOP_PROFILES_DIRS"
  else
    # Xcode 16+ reads UserData; older tools the MobileDevice folder. Both get a copy.
    echo "$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
    echo "$HOME/Library/MobileDevice/Provisioning Profiles"
  fi
}

cmd_signing_setup() {
  umask 077
  local mode=automatic team bundle dir key kcpw ids existing=() line d app_uuid="" appex_uuid="" app_exp="" appex_exp=""
  [ -z "${IOS_DIST_P12_BASE64:-}" ] || mode=manual
  bundle="$(bundle_id)"
  for v in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8_BASE64; do [ -n "${!v:-}" ] || fail signing "secret $v missing"; done
  [[ "$ASC_KEY_ID" =~ ^[A-Z0-9]{10}$ ]] || fail signing "ASC_KEY_ID format"
  if [ "$mode" = manual ]; then
    for v in IOS_DIST_P12_PASSWORD IOS_PROFILE_APP_BASE64 IOS_PROFILE_APPEX_BASE64; do
      [ -n "${!v:-}" ] || fail signing "secret $v missing"
    done
  elif [ -z "${IOS_TEAM_ID:-}" ]; then
    fail signing "IOS_TEAM_ID missing (automatic signing: set the Environment secret, or the manual signing secrets)"
  fi
  : >>"$STATE"

  # App Store Connect API key (both modes).
  dir="$TMP_ROOT/asc/private_keys"
  mkdir -p "$dir"
  key="$dir/AuthKey_$ASC_KEY_ID.p8"
  decode ASC_KEY_P8_BASE64 "$key"
  chmod 600 "$key"
  grep -q 'BEGIN PRIVATE KEY' "$key" || fail signing "ASC key is not a .p8 private key"

  if [ "$mode" = manual ]; then
    kcpw="$(head -c 24 /dev/urandom | base64 | tr -d '\n')"
    echo "keychain $KEYCHAIN" >>"$STATE"
    "$SEC" create-keychain -p "$kcpw" "$KEYCHAIN" >/dev/null || fail signing "create-keychain failed"
    "$SEC" set-keychain-settings -lut 21600 "$KEYCHAIN" >/dev/null || fail signing "set-keychain-settings failed"
    "$SEC" unlock-keychain -p "$kcpw" "$KEYCHAIN" >/dev/null || fail signing "unlock-keychain failed"
    decode IOS_DIST_P12_BASE64 "$TMP_ROOT/dist.p12"
    "$SEC" import "$TMP_ROOT/dist.p12" -P "$IOS_DIST_P12_PASSWORD" -A -t cert -f pkcs12 -k "$KEYCHAIN" >/dev/null 2>&1 ||
      fail signing "p12 import failed (OpenSSL 3 p12? re-export with -legacy, appendix C)"
    rm -f "$TMP_ROOT/dist.p12"
    if "$CURL" -fsSL https://www.apple.com/certificateauthority/AppleWWDRCAG3.cer -o "$TMP_ROOT/wwdr.cer" 2>/dev/null; then
      "$SEC" import "$TMP_ROOT/wwdr.cer" -k "$KEYCHAIN" >/dev/null 2>&1 || true
    fi
    rm -f "$TMP_ROOT/wwdr.cer"
    "$SEC" set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$kcpw" "$KEYCHAIN" >/dev/null 2>&1 ||
      fail signing "set-key-partition-list failed"
    while IFS= read -r line; do
      line="$(sed -E 's/^[[:space:]]*"?//; s/"?[[:space:]]*$//' <<<"$line")"
      [ -n "$line" ] && [ "$line" != "$KEYCHAIN" ] && existing+=("$line")
    done < <("$SEC" list-keychains -d user 2>/dev/null || true)
    "$SEC" list-keychains -d user -s "$KEYCHAIN" ${existing[@]+"${existing[@]}"} >/dev/null ||
      fail signing "list-keychains failed"
    ids="$("$SEC" find-identity -v -p codesigning "$KEYCHAIN" 2>/dev/null || true)"
    grep -q '"Apple Distribution: ' <<<"$ids" || fail signing "no Apple Distribution identity in the p12"

    decode IOS_PROFILE_APP_BASE64 "$TMP_ROOT/napstop-app.mobileprovision"
    check_profile app "$TMP_ROOT/napstop-app.mobileprovision" "$bundle"
    app_uuid="$P_UUID" team="$P_TEAM" app_exp="$P_EXP"
    decode IOS_PROFILE_APPEX_BASE64 "$TMP_ROOT/napstop-appex.mobileprovision"
    check_profile appex "$TMP_ROOT/napstop-appex.mobileprovision" "$bundle.LiveActivity"
    appex_uuid="$P_UUID" appex_exp="$P_EXP"
    [ "$P_TEAM" = "$team" ] || fail signing "the two profiles belong to different teams"
    if [ -n "${IOS_TEAM_ID:-}" ] && [ "$IOS_TEAM_ID" != "$team" ]; then fail signing "IOS_TEAM_ID differs from the profiles"; fi
    while IFS= read -r d; do
      mkdir -p "$d"
      cp "$TMP_ROOT/napstop-app.mobileprovision" "$d/$app_uuid.mobileprovision"
      cp "$TMP_ROOT/napstop-appex.mobileprovision" "$d/$appex_uuid.mobileprovision"
      printf 'profile %s\nprofile %s\n' "$d/$app_uuid.mobileprovision" "$d/$appex_uuid.mobileprovision" >>"$STATE"
    done < <(profile_dirs)
    rm -f "$TMP_ROOT/napstop-app.mobileprovision" "$TMP_ROOT/napstop-appex.mobileprovision"
  else
    team="$IOS_TEAM_ID"
    [[ "$team" =~ ^[A-Z0-9]{10}$ ]] || fail signing "IOS_TEAM_ID format"
  fi

  {
    echo '// Written by tf-build.sh signing-setup (T40.1) on the runner. Never commit.'
    echo "DEVELOPMENT_TEAM = $team"
    if [ "$mode" = manual ]; then
      echo 'CODE_SIGN_STYLE = Manual'
      echo 'CODE_SIGN_IDENTITY = Apple Distribution'
      echo 'CODE_SIGN_IDENTITY[sdk=iphoneos*] = Apple Distribution'
      echo "NAPSTOP_PROFILE_APP = $app_uuid"
      echo "NAPSTOP_PROFILE_APPEX = $appex_uuid"
      # $(inherited) is for Xcode.
      # shellcheck disable=SC2016
      echo 'OTHER_CODE_SIGN_FLAGS = $(inherited) --keychain '"$KEYCHAIN"
    else
      echo 'CODE_SIGN_STYLE = Automatic'
    fi
  } >"$ROOT/ios/Flutter/Signing.xcconfig"

  out NAPSTOP_SIGNING_MODE "$mode"
  out NAPSTOP_TEAM_ID "$team" mask
  out NAPSTOP_ASC_KEY_PATH "$key"
  out NAPSTOP_BUNDLE_ID "$bundle"
  if [ "$mode" = manual ]; then
    out NAPSTOP_KEYCHAIN "$KEYCHAIN"
    out NAPSTOP_PROFILE_APP_UUID "$app_uuid" mask
    out NAPSTOP_PROFILE_APPEX_UUID "$appex_uuid" mask
    ok signing "manual, team set, profiles: app ok (expires ${app_exp%%T*}), appex ok (expires ${appex_exp%%T*})"
  else
    ok signing "automatic, team set"
  fi
}

cmd_configure() {
  local n="${1:-}" gen line e name
  [[ "$n" =~ ^[1-9][0-9]{0,8}$ ]] || fail configure "build number must be 1-999999999"
  cd "$ROOT"
  sed '/^  default-flavor: dev$/d' pubspec.yaml >pubspec.yaml.tf && mv pubspec.yaml.tf pubspec.yaml
  if grep -q default-flavor pubspec.yaml; then fail configure "default-flavor is still in pubspec.yaml"; fi
  "$FL" pub get --enforce-lockfile || fail configure "flutter pub get failed"
  # No --dart-define, no --flavor (D5, D9). --no-codesign: signing is xcodebuild's job (Signing.xcconfig).
  "$FL" build ios --release --config-only --no-codesign --build-number "$n" || fail configure "flutter build ios --config-only failed"
  gen=ios/Flutter/Generated.xcconfig
  [ -f "$gen" ] || fail configure "Generated.xcconfig missing"
  grep -q "^FLUTTER_BUILD_NUMBER=$n\$" "$gen" || fail configure "FLUTTER_BUILD_NUMBER is not $n"
  line="$(grep '^DART_DEFINES=' "$gen" | head -n 1 | cut -d= -f2- || true)"
  local IFS=,
  for e in $line; do
    [ -n "$e" ] || continue
    name="$(printf '%s' "$e" | base64 --decode 2>/dev/null | cut -d= -f1 || true)"
    case "$name" in NAPSTOP_*) fail configure "dart-define $name in a release build" ;; esac
  done
  ok configure "build number $n"
}

check_auth() { # check_auth <step>: what auth_flags needs (names only in the message)
  [ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER_ID:-}" ] || fail "$1" "ASC_KEY_ID / ASC_ISSUER_ID missing in this step"
  [ -n "${NAPSTOP_ASC_KEY_PATH:-}" ] && [ -f "$NAPSTOP_ASC_KEY_PATH" ] || fail "$1" "API key missing (run signing-setup)"
}
auth_flags() { # the 3 App Store Connect key flags
  printf '%s\n' -authenticationKeyPath "$NAPSTOP_ASC_KEY_PATH" -authenticationKeyID "$ASC_KEY_ID" \
    -authenticationKeyIssuerID "$ASC_ISSUER_ID"
}

# run_xb <log> <step> <args...>: xcodebuild into a log file; console gets the result lines only.
run_xb() {
  local log="$1" step="$2" rc=0
  shift 2
  "$XB" "$@" >"$log" 2>&1 || rc=$?
  grep -E '\*\* [A-Z ]+ (SUCCEEDED|FAILED) \*\*|error:' "$log" | tail -n 20 || true
  [ "$rc" -eq 0 ] || fail "$step" "xcodebuild exit $rc, see $(basename "$log")"
}

cmd_archive() {
  local mode="${1:-}" path="${2:-}" args flags=()
  [ -n "$path" ] || usage
  cd "$ROOT"
  args=(archive -workspace ios/Runner.xcworkspace -scheme Runner -configuration Release -destination 'generic/platform=iOS'
    -archivePath "$path" COMPILER_INDEX_STORE_ENABLE=NO)
  case "$mode" in
    dry) args+=(CODE_SIGNING_ALLOWED=NO) ;;
    upload)
      [ -f ios/Flutter/Signing.xcconfig ] || fail archive "Signing.xcconfig missing (run signing-setup)"
      if [ "${NAPSTOP_SIGNING_MODE:-}" = automatic ]; then
        check_auth archive
        while IFS= read -r l; do flags+=("$l"); done < <(auth_flags)
        args+=(-allowProvisioningUpdates "${flags[@]}")
      fi
      ;;
    *) usage ;;
  esac
  run_xb "$TMP_ROOT/archive.log" archive "${args[@]}"
  [ -d "$path/Products/Applications/Runner.app" ] || fail archive "no Runner.app in the archive"
  ok archive "$mode${NAPSTOP_SIGNING_MODE:+, ${NAPSTOP_SIGNING_MODE} signing}"
}

cmd_export_options() {
  local kind="${1:-}" internal="${2:-}" outp="${3:-}" team="${NAPSTOP_TEAM_ID:-}" mode="${NAPSTOP_SIGNING_MODE:-}" bundle
  case "$kind" in export | upload) ;; *) usage ;; esac
  case "$internal" in true | false) ;; *) usage ;; esac
  [ -n "$outp" ] || usage
  [[ "$team" =~ ^[A-Z0-9]{10}$ ]] || fail export-options "NAPSTOP_TEAM_ID missing (run signing-setup)"
  case "$mode" in manual | automatic) ;; *) fail export-options "NAPSTOP_SIGNING_MODE missing (run signing-setup)" ;; esac
  bundle="$(bundle_id)"
  {
    echo '<?xml version="1.0" encoding="UTF-8"?>'
    echo '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">'
    echo '<plist version="1.0">'
    echo '<dict>'
    echo '	<key>method</key><string>app-store-connect</string>'
    echo "	<key>destination</key><string>$kind</string>"
    echo "	<key>teamID</key><string>$team</string>"
    if [ "$mode" = manual ]; then
      [[ "${NAPSTOP_PROFILE_APP_UUID:-}" =~ ^[0-9A-Fa-f-]{36}$ ]] && [[ "${NAPSTOP_PROFILE_APPEX_UUID:-}" =~ ^[0-9A-Fa-f-]{36}$ ]] ||
        fail export-options "profile UUIDs missing (run signing-setup)"
      echo '	<key>signingStyle</key><string>manual</string>'
      echo '	<key>signingCertificate</key><string>Apple Distribution</string>'
      echo '	<key>provisioningProfiles</key>'
      echo '	<dict>'
      echo "		<key>$bundle</key><string>$NAPSTOP_PROFILE_APP_UUID</string>"
      echo "		<key>$bundle.LiveActivity</key><string>$NAPSTOP_PROFILE_APPEX_UUID</string>"
      echo '	</dict>'
    else
      echo '	<key>signingStyle</key><string>automatic</string>'
    fi
    echo '	<key>uploadSymbols</key><true/>'
    echo '	<key>manageAppVersionAndBuildNumber</key><false/>'
    echo "	<key>testFlightInternalTestingOnly</key><$internal/>"
    echo '</dict>'
    echo '</plist>'
  } >"$outp"
  if command -v plutil >/dev/null 2>&1; then plutil -lint "$outp" >/dev/null || fail export-options "plist lint failed"; fi
}

cmd_export() {
  local archive="${1:-}" dir="${2:-}" opts="$TMP_ROOT/ExportOptions-export.plist" flags=() n
  [ -n "$archive" ] && [ -n "$dir" ] || usage
  cmd_export_options export "${NAPSTOP_INTERNAL_ONLY:-true}" "$opts"
  if [ "${NAPSTOP_SIGNING_MODE:-}" = automatic ]; then
    flags+=(-allowProvisioningUpdates)
    check_auth export
    while IFS= read -r l; do flags+=("$l"); done < <(auth_flags)
  fi
  rm -rf "$dir"
  run_xb "$TMP_ROOT/export.log" export -exportArchive -archivePath "$archive" -exportOptionsPlist "$opts" -exportPath "$dir" \
    ${flags[@]+"${flags[@]}"}
  n="$(find "$dir" -maxdepth 1 -name '*.ipa' -type f | wc -l | tr -d ' ')"
  [ "$n" = 1 ] || fail export "expected one .ipa, found $n"
  ok export "$(basename "$(find "$dir" -maxdepth 1 -name '*.ipa' -type f)")"
}

cmd_upload() {
  local archive="${1:-}" opts="$TMP_ROOT/ExportOptions-upload.plist" flags=()
  check_auth upload
  [ -n "$archive" ] || usage
  cmd_export_options upload "${NAPSTOP_INTERNAL_ONLY:-true}" "$opts"
  while IFS= read -r l; do flags+=("$l"); done < <(auth_flags)
  run_xb "$TMP_ROOT/upload.log" upload -exportArchive -archivePath "$archive" -exportOptionsPlist "$opts" \
    -exportPath "$TMP_ROOT/upload" -allowProvisioningUpdates "${flags[@]}"
  ok upload "internal only: ${NAPSTOP_INTERNAL_ONLY:-true}"
}

cmd_cleanup() {
  set +e
  local kind path kc="${NAPSTOP_KEYCHAIN:-}"
  if [ -f "$STATE" ]; then
    while read -r kind path; do
      case "$kind" in
        keychain) kc="$path" ;;
        profile) rm -f "$path" ;;
      esac
    done <"$STATE"
  fi
  if [ -n "$kc" ]; then "$SEC" delete-keychain "$kc" >/dev/null 2>&1; fi
  rm -rf "$TMP_ROOT/asc" "$TMP_ROOT/dist.p12" "$TMP_ROOT/wwdr.cer" "$TMP_ROOT"/napstop-*.mobileprovision* \
    "$TMP_ROOT"/napstop-*.plist "$TMP_ROOT"/napstop-*.flat "$TMP_ROOT/upload" "$STATE" "$ROOT/ios/Flutter/Signing.xcconfig"
  echo "- cleanup: ok"
  return 0
}

# --- self-test (TA08) --------------------------------------------------------------------------------------------

cmd_self_test() {
  local st pass=0 fails=0
  st="$(mktemp -d)"
  # shellcheck disable=SC2064 # expand now
  trap "rm -rf '$st'" RETURN
  mkdir -p "$st/bin"
  cat >"$st/bin/security" <<'EOF'
#!/usr/bin/env bash
echo "$1" >>"$ST_LOG/security.log"
case "$1" in
  create-keychain | set-keychain-settings | unlock-keychain | set-key-partition-list | delete-keychain) exit 0 ;;
  import) [ "${ST_P12_FAIL:-}" != 1 ] || exit 1; exit 0 ;;
  list-keychains) [ "$2" = -d ] && [ "$#" -eq 3 ] && echo '    "/Users/runner/Library/Keychains/login.keychain-db"'; exit 0 ;;
  find-identity) echo '  1) 0123456789ABCDEF0123456789ABCDEF01234567 "Apple Distribution: Test Team (TEAMSECRT9)"'; exit 0 ;;
  cms) [ "$2" = -D ] && [ "$3" = -i ] && cat "$4" ;;
  *) exit 3 ;;
esac
EOF
  cat >"$st/bin/xcodebuild" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = -help ]; then
  echo 'Available keys for -exportOptionsPlist:'
  for k in compileBitcode destination manageAppVersionAndBuildNumber method provisioningProfiles signingCertificate \
    signingStyle teamID testFlightInternalTestingOnly uploadSymbols; do
    [ "$k" = "${ST_DROP_KEY:-}" ] || printf '\t%s : String\n\n\t\tdescription\n' "$k"
  done
  exit 0
fi
echo "$*" >>"$ST_LOG/xcodebuild.log"
prev=""
for a; do
  if [ "$prev" = -exportPath ]; then mkdir -p "$a"; : >"$a/Runner.ipa"; fi
  if [ "$prev" = -archivePath ] && [ "$1" = archive ]; then mkdir -p "$a/Products/Applications/Runner.app"; fi
  prev="$a"
done
echo '** EXPORT SUCCEEDED **'
EOF
  cat >"$st/bin/flutter" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  'build ios --help') echo '    --config-only    Update the project configuration without performing a build.' ;;
  'pub get --enforce-lockfile') ;;
  build\ ios\ --release\ --config-only\ --no-codesign\ --build-number\ *)
    mkdir -p ios/Flutter
    printf 'FLUTTER_BUILD_NUMBER=%s\nDART_DEFINES=%s\n' "${!#}" "${ST_DEFINES:-}" >ios/Flutter/Generated.xcconfig ;;
  *) exit 4 ;;
esac
EOF
  printf '#!/usr/bin/env bash\nexit 22\n' >"$st/bin/curl"
  chmod +x "$st/bin"/*

  # Fake secrets: markers that must never reach the output.
  local key_b64 profile_ok team=TEAMSECRT9 uuid_app=AAAAAAAA-1111-2222-3333-444444444444
  local uuid_appex=BBBBBBBB-1111-2222-3333-444444444444
  key_b64="$(printf -- '-----BEGIN PRIVATE KEY-----\nPRIVATEKEYMARKER\n-----END PRIVATE KEY-----\n' | base64 | tr -d '\n')"
  st_profile() { # <uuid> <app id> [time-sensitive yes|no] [extra]
    local ts=""
    [ "${3:-yes}" != yes ] || ts='<key>com.apple.developer.usernotifications.time-sensitive</key><true/>'
    printf '%s' "<?xml version=\"1.0\"?><plist version=\"1.0\"><dict><key>UUID</key><string>$1</string>
<key>TeamIdentifier</key><array><string>$team</string></array><key>ExpirationDate</key><date>2099-01-01T00:00:00Z</date>
<key>Entitlements</key><dict><key>application-identifier</key><string>$team.$2</string><key>get-task-allow</key><false/>$ts</dict>${4:-}</dict></plist>" |
      base64 | tr -d '\n'
  }
  profile_ok="$(st_profile "$uuid_app" app.napstop)"

  # run <name> <want 0|1> <command...>; env comes from the caller (a subshell per case).
  local o="$st/out" all="$st/all.out"
  : >"$all"
  newcase() { # fresh root, RUNNER_TEMP, GITHUB_ENV, logs
    rm -rf "$st/c"
    mkdir -p "$st/c/root/ios/Flutter" "$st/c/rt" "$st/c/log"
    printf 'name: napstop\nversion: 0.1.0+1\nflutter:\n  default-flavor: dev\n' >"$st/c/root/pubspec.yaml"
    printf '// x\nNAPSTOP_BUNDLE_ID = app.napstop\n' >"$st/c/root/ios/Flutter/AppIdentity.xcconfig"
    : >"$st/c/genv"
  }
  run() {
    local name="$1" want="$2" rc=0
    shift 2
    (
      export NAPSTOP_TF_ROOT="$st/c/root" RUNNER_TEMP="$st/c/rt" GITHUB_ENV="$st/c/genv" ST_LOG="$st/c/log" \
        NAPSTOP_SECURITY="$st/bin/security" NAPSTOP_XCODEBUILD="$st/bin/xcodebuild" NAPSTOP_FLUTTER="$st/bin/flutter" \
        NAPSTOP_CURL="$st/bin/curl" NAPSTOP_PROFILES_DIRS="$st/c/p1:$st/c/p2"
      unset GITHUB_ACTIONS ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8_BASE64 IOS_DIST_P12_BASE64 IOS_DIST_P12_PASSWORD \
        IOS_PROFILE_APP_BASE64 IOS_PROFILE_APPEX_BASE64 IOS_TEAM_ID NAPSTOP_SIGNING_MODE NAPSTOP_TEAM_ID NAPSTOP_KEYCHAIN \
        NAPSTOP_ASC_KEY_PATH NAPSTOP_PROFILE_APP_UUID NAPSTOP_PROFILE_APPEX_UUID NAPSTOP_INTERNAL_ONLY ST_DEFINES ST_DROP_KEY ST_P12_FAIL
      # Values written by earlier steps of the case.
      while IFS='=' read -r k v; do [ -n "$k" ] && export "$k=$v"; done <"$st/c/genv"
      "$@"
    ) >"$o" 2>&1 || rc=$?
    grep -v "^::add-mask::" "$o" >>"$all" || true # announced masks are not results (see the GITHUB_ACTIONS case)
    if { [ "$want" = 0 ] && [ "$rc" = 0 ]; } || { [ "$want" = 1 ] && [ "$rc" != 0 ]; }; then
      pass=$((pass + 1))
    else
      fails=$((fails + 1))
      echo "self-test FAIL: $name -> exit $rc (want $want)" >&2
      sed 's/^/    /' "$o" >&2
    fi
  }
  expect_out() { # <name> <fixed string that must be in the last output>
    if grep -qF -- "$2" "$o"; then pass=$((pass + 1)); else
      fails=$((fails + 1)); echo "self-test FAIL: $1: output lacks '$2'" >&2; sed 's/^/    /' "$o" >&2
    fi
  }
  check() { # <name> <shell condition>
    if eval "$2"; then pass=$((pass + 1)); else fails=$((fails + 1)); echo "self-test FAIL: $1" >&2; fi
  }
  settings_lines() { grep -vc '^//' "$st/c/root/ios/Flutter/Signing.xcconfig" 2>/dev/null || echo 0; }
  asc=(ASC_KEY_ID=ABCDE12345 ASC_ISSUER_ID=11111111-2222-3333-4444-555555555555 "ASC_KEY_P8_BASE64=$key_b64")
  manual=("${asc[@]}" "IOS_DIST_P12_BASE64=$(printf 'P12BYTES' | base64)" IOS_DIST_P12_PASSWORD=P12PASSWORDMARKER
    "IOS_PROFILE_APP_BASE64=$profile_ok" "IOS_PROFILE_APPEX_BASE64=$(st_profile "$uuid_appex" app.napstop.LiveActivity no)")

  # (1) automatic without / with IOS_TEAM_ID
  newcase
  run "(1) automatic without IOS_TEAM_ID" 1 env "${asc[@]}" bash "$SELF" signing-setup
  expect_out "(1) names IOS_TEAM_ID" "IOS_TEAM_ID missing"
  newcase
  run "(1) automatic" 0 env "${asc[@]}" IOS_TEAM_ID=$team bash "$SELF" signing-setup
  expect_out "(1) automatic mode" "- signing: ok (automatic, team set)"
  check "(1) automatic Signing.xcconfig: 2 settings" '[ "$(settings_lines)" = 2 ] && grep -qx "CODE_SIGN_STYLE = Automatic" "$st/c/root/ios/Flutter/Signing.xcconfig"'
  check "(1) automatic: no keychain" '! grep -q create-keychain "$st/c/log/security.log" 2>/dev/null'

  # (2) manual
  newcase
  run "(2) manual" 0 env "${manual[@]}" bash "$SELF" signing-setup
  expect_out "(2) manual mode" "- signing: ok (manual, team set, profiles: app ok (expires 2099-01-01), appex ok (expires 2099-01-01))"
  check "(2) Signing.xcconfig: 7 settings, UUIDs of the profiles" '[ "$(settings_lines)" = 7 ] &&
    grep -qx "NAPSTOP_PROFILE_APP = $uuid_app" "$st/c/root/ios/Flutter/Signing.xcconfig" &&
    grep -qx "NAPSTOP_PROFILE_APPEX = $uuid_appex" "$st/c/root/ios/Flutter/Signing.xcconfig" &&
    grep -qx "CODE_SIGN_STYLE = Manual" "$st/c/root/ios/Flutter/Signing.xcconfig" &&
    grep -qx "DEVELOPMENT_TEAM = $team" "$st/c/root/ios/Flutter/Signing.xcconfig"'
  check "(2) GITHUB_ENV holds the outputs" 'grep -qx NAPSTOP_SIGNING_MODE=manual "$st/c/genv" && grep -qx "NAPSTOP_PROFILE_APP_UUID=$uuid_app" "$st/c/genv" &&
    grep -q "^NAPSTOP_ASC_KEY_PATH=.*/asc/private_keys/AuthKey_ABCDE12345.p8$" "$st/c/genv"'
  check "(2) profiles installed in both folders" '[ -f "$st/c/p1/$uuid_app.mobileprovision" ] && [ -f "$st/c/p2/$uuid_appex.mobileprovision" ]'
  check "(2) p12 removed after import" '[ ! -e "$st/c/rt/dist.p12" ]'
  # (7) key file mode 600 (not on NTFS: Git Bash has no real modes) and no secret in any output so far.
  case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*) echo "self-test: (7) mode 600 not checked on $(uname -s)" ;;
    *) check "(7) .p8 mode 600" '[ "$(stat -c %a "$st/c/rt/asc/private_keys/AuthKey_ABCDE12345.p8" 2>/dev/null || stat -f %Lp "$st/c/rt/asc/private_keys/AuthKey_ABCDE12345.p8")" = 600 ]' ;;
  esac

  # (6) ExportOptions after the manual setup above, then automatic.
  local kind internal f
  for kind in export upload; do
    for internal in true false; do
      f="$st/c/rt/eo-$kind-$internal.plist"
      run "(6) export-options manual $kind $internal" 0 bash "$SELF" export-options "$kind" "$internal" "$f"
      flat_eo="$(bash "$SCRIPTS/release-ci-check.sh" flat "$f" | LC_ALL=C sort | paste -sd "|" - || true)"
      want="$(printf '%s\n' "destination	string	$kind" "manageAppVersionAndBuildNumber	false	false" \
        "method	string	app-store-connect" "provisioningProfiles	dict	2" \
        "provisioningProfiles/app.napstop	string	$uuid_app" "provisioningProfiles/app.napstop.LiveActivity	string	$uuid_appex" \
        "signingCertificate	string	Apple Distribution" "signingStyle	string	manual" "teamID	string	$team" \
        "testFlightInternalTestingOnly	$internal	$internal" "uploadSymbols	true	true" | LC_ALL=C sort | paste -sd "|" - || true)"
      check "(6) ExportOptions manual $kind $internal" '[ "$flat_eo" = "$want" ]'
    done
  done
  newcase
  run "(6) automatic setup" 0 env "${asc[@]}" IOS_TEAM_ID=$team bash "$SELF" signing-setup
  f="$st/c/rt/eo-auto.plist"
  run "(6) export-options automatic upload" 0 bash "$SELF" export-options upload true "$f"
  flat_eo="$(bash "$SCRIPTS/release-ci-check.sh" flat "$f" | LC_ALL=C sort | paste -sd "|" - || true)"
  want="$(printf '%s\n' "destination	string	upload" "manageAppVersionAndBuildNumber	false	false" "method	string	app-store-connect" \
    "signingStyle	string	automatic" "teamID	string	$team" "testFlightInternalTestingOnly	true	true" "uploadSymbols	true	true" |
    LC_ALL=C sort | paste -sd '|' -)"
  check "(6) ExportOptions automatic" '[ "$flat_eo" = "$want" ]'
  run "(6) export-options bad kind" 1 bash "$SELF" export-options nope true "$f"
  # archive / export / upload with the stub (automatic: the 3 key flags, upload always).
  run "archive upload automatic" 0 env "${asc[@]}" bash "$SELF" archive upload "$st/c/rt/A.xcarchive"
  check "archive automatic: -allowProvisioningUpdates and key flags" 'grep -q "^archive .*-allowProvisioningUpdates -authenticationKeyPath .*AuthKey_ABCDE12345.p8 -authenticationKeyID ABCDE12345 -authenticationKeyIssuerID " "$st/c/log/xcodebuild.log"'
  run "export" 0 env "${asc[@]}" bash "$SELF" export "$st/c/rt/A.xcarchive" "$st/c/rt/ipa"
  run "upload" 0 env "${asc[@]}" bash "$SELF" upload "$st/c/rt/A.xcarchive"
  check "upload: destination upload, key flags" 'grep -q "^-exportArchive .*ExportOptions-upload.plist .*-allowProvisioningUpdates -authenticationKeyPath " "$st/c/log/xcodebuild.log"'

  # (3)-(5) manual failures
  newcase
  run "(3) app profile without time-sensitive" 1 env "${manual[@]}" "IOS_PROFILE_APP_BASE64=$(st_profile "$uuid_app" app.napstop no)" bash "$SELF" signing-setup
  expect_out "(3) hint" "enable the capability on the App ID, then regenerate the profile"
  newcase
  run "(4) app profile for another app id" 1 env "${manual[@]}" "IOS_PROFILE_APP_BASE64=$(st_profile "$uuid_app" app.other)" bash "$SELF" signing-setup
  expect_out "(4) reason" "app profile is for another app id"
  newcase
  run "(5) IOS_TEAM_ID differs" 1 env "${manual[@]}" IOS_TEAM_ID=OTHERTEAM1 bash "$SELF" signing-setup
  expect_out "(5) reason" "IOS_TEAM_ID differs from the profiles"
  newcase
  run "development profile" 1 env "${manual[@]}" \
    "IOS_PROFILE_APPEX_BASE64=$(st_profile "$uuid_appex" app.napstop.LiveActivity no '<key>ProvisionedDevices</key><array><string>x</string></array>')" \
    bash "$SELF" signing-setup
  expect_out "development profile reason" "appex profile is not an App Store profile"
  newcase
  run "missing appex profile secret" 1 env "${manual[@]}" IOS_PROFILE_APPEX_BASE64= bash "$SELF" signing-setup
  expect_out "missing secret named" "secret IOS_PROFILE_APPEX_BASE64 missing"
  newcase
  run "p12 import failure" 1 env "${manual[@]}" ST_P12_FAIL=1 bash "$SELF" signing-setup
  expect_out "p12 hint" "re-export with -legacy"

  # (8) configure
  local n
  for n in 0 abc 1234567890; do
    newcase
    run "(8) configure $n" 1 bash "$SELF" configure "$n"
  done
  newcase
  run "(8) configure with NAPSTOP_PRO" 1 env "ST_DEFINES=$(printf 'FLUTTER_X=1' | base64),$(printf 'NAPSTOP_PRO=on' | base64)" bash "$SELF" configure 7
  expect_out "(8) names the define" "dart-define NAPSTOP_PRO in a release build"
  newcase
  run "(8) configure FLUTTER_X only" 0 env "ST_DEFINES=$(printf 'FLUTTER_X=1' | base64)" bash "$SELF" configure 7
  check "(8) default-flavor dropped" '! grep -q default-flavor "$st/c/root/pubspec.yaml" && grep -q "^version: 0.1.0+1$" "$st/c/root/pubspec.yaml"'

  # (9) cleanup after a manual setup, twice.
  newcase
  run "(9) manual setup" 0 env "${manual[@]}" bash "$SELF" signing-setup
  run "(9) cleanup" 0 bash "$SELF" cleanup
  check "(9) cleanup removed key, profiles, Signing.xcconfig, deleted the keychain" '[ ! -e "$st/c/rt/asc" ] &&
    [ ! -e "$st/c/p1/$uuid_app.mobileprovision" ] && [ ! -e "$st/c/p2/$uuid_appex.mobileprovision" ] &&
    [ ! -e "$st/c/root/ios/Flutter/Signing.xcconfig" ] && grep -q delete-keychain "$st/c/log/security.log"'
  run "(9) cleanup again" 0 bash "$SELF" cleanup

  # (10) preflight
  newcase
  run "(10) preflight dry" 0 bash "$SELF" preflight dry
  run "(10) preflight upload" 0 env "${asc[@]}" bash "$SELF" preflight upload
  run "(10) preflight upload without secrets" 1 bash "$SELF" preflight upload
  expect_out "(10) names the secret only" "secret ASC_KEY_ID missing"
  run "(10) preflight bad key id" 1 env "${asc[@]}" ASC_KEY_ID=abc bash "$SELF" preflight upload
  run "(10) xcodebuild without testFlightInternalTestingOnly" 1 env ST_DROP_KEY=testFlightInternalTestingOnly bash "$SELF" preflight dry
  expect_out "(10) names the key" "xcodebuild -help lacks export option testFlightInternalTestingOnly"
  : >"$st/c/root/ios/Flutter/Diag.xcconfig"
  run "(10) preflight with Diag.xcconfig" 1 bash "$SELF" preflight dry
  expect_out "(10) Diag reason" "Diag.xcconfig present"

  # Review T40.1 #1: under GitHub Actions the team id and the UUIDs are announced as masks on stdout; the summary is
  # built from the step output without "^::" lines (as ios-testflight.yml does), so the D13 filter keeps it.
  newcase
  run "GITHUB_ACTIONS manual setup" 0 env "${manual[@]}" GITHUB_ACTIONS=true bash "$SELF" signing-setup
  check "masks announced for team and both UUIDs" 'grep -qx "::add-mask::$team" "$o" &&
    grep -qx "::add-mask::$uuid_app" "$o" && grep -qx "::add-mask::$uuid_appex" "$o"'
  local sum="$st/c/rt/result" dropped=0 v
  mkdir -p "$sum"
  {
    echo "## testflight"
    grep -v '^::' "$o" || true
    echo "- R7 signed entitlements (Time Sensitive on Runner, no get-task-allow, no extra key): ok"
    echo "- C1 GoogleService-Info.plist in bundle: ok (BUNDLE_ID expected app.napstop)"
    echo "- A6 no entitlements, no provisioning profile: skipped (signed build; R7/R8 of release-ci-check)"
    echo "- uploaded: build 7 (0.1.0); App Store Connect → NapStop → TestFlight"
  } >"$sum/summary.md"
  # The D13 filter of the workflow (Result files step).
  for v in ABCDE12345 11111111-2222-3333-4444-555555555555 P12PASSWORDMARKER "$team" "$uuid_app" "$uuid_appex"; do
    while IFS= read -r f; do [ -n "$f" ] && rm -f "$f" && dropped=$((dropped + 1)); done < <(grep -rlF -- "$v" "$sum" || true)
  done
  check "summary survives the D13 filter" '[ "$dropped" = 0 ] && [ -f "$sum/summary.md" ]'
  check "summary keeps signing, R, C, A and upload lines" 'grep -q "^- signing: ok (manual, team set" "$sum/summary.md" &&
    grep -q "^- R7 " "$sum/summary.md" && grep -q "^- C1 " "$sum/summary.md" && grep -q "^- A6 " "$sum/summary.md" &&
    grep -q "^- uploaded: build 7 " "$sum/summary.md"'

  # (7) no secret in any output line.
  local m
  for m in PRIVATEKEYMARKER P12PASSWORDMARKER "$key_b64" "$uuid_app" "$uuid_appex" "$team" ABCDE12345; do
    if grep -qF -- "$m" "$all"; then
      fails=$((fails + 1))
      echo "self-test FAIL: (7) a secret or id reached the output: ${m:0:4}…" >&2
    else
      pass=$((pass + 1))
    fi
  done

  echo "tf-build self-test: $pass passed, $fails failed"
  [ "$fails" -eq 0 ]
}

case "${1:-}" in
  preflight) shift; cmd_preflight "$@" ;;
  signing-setup) shift; cmd_signing_setup "$@" ;;
  configure) shift; cmd_configure "$@" ;;
  archive) shift; cmd_archive "$@" ;;
  export-options) shift; cmd_export_options "$@" ;;
  export) shift; cmd_export "$@" ;;
  upload) shift; cmd_upload "$@" ;;
  cleanup) shift; cmd_cleanup "$@" ;;
  --self-test) cmd_self_test ;;
  -h | --help) sed -n '2,/^set -euo/p' "$SELF" | sed '$d' ;;
  *) usage ;;
esac
