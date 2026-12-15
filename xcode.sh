# Xcode CLI (xcodebuild / xcrun / xcodegen) shell shortcuts (zsh / bash). Source this file from ~/.zshrc or ~/.bashrc.

# ------------------------------------------------------------------------------
# Xcode CLI — Base Variables (export any of these before sourcing to override)
# ------------------------------------------------------------------------------
XCODEBUILD_BIN="${XCODEBUILD_BIN:-xcodebuild}"   # whatever is on PATH
XCRUN_BIN="${XCRUN_BIN:-xcrun}"   # whatever is on PATH
if [ -z "${XCODEGEN_BIN:-}" ]; then
  if ! command -v xcodegen >/dev/null 2>&1 && [ -x /opt/homebrew/bin/xcodegen ]; then
    XCODEGEN_BIN="/opt/homebrew/bin/xcodegen"   # Homebrew install that is not on PATH yet
  else
    XCODEGEN_BIN="xcodegen"   # whatever is on PATH
  fi
fi
XC_EVIDENCE_DIR="${XC_EVIDENCE_DIR:-./evidence}"   # where xctf and xcecf write their output

# Aliases below are single-quoted so the variables expand when the alias runs.
# That keeps argument boundaries intact, including paths that contain spaces.
# Nothing here redefines `xcodebuild`, `xcrun` or `xcodegen`, so scripts and CI keep working.

# ------------------------------------------------------------------------------
# Naming Matrix (prefix = domain, suffix = action)
#   xcp*   = Project                xck*   = Swift packages
#   xcb*   = Build                  xct*   = Test
#   xcs*   = Simulator              xce*   = Evidence (results, screenshots)
#   xcc*   = Coverage               xcr*   = Release
#   xcv / xcsdk / xcsel = Toolchain
#   Common suffixes: l = list, j = JSON, f = function (picker or evidence-writing)
# ------------------------------------------------------------------------------

# ------------------------------------------------------------------------------
# Project & Toolchain
# ------------------------------------------------------------------------------
alias xcpl='"$XCODEBUILD_BIN" -list'   # targets, configurations and schemes of the project here
alias xcplj='"$XCODEBUILD_BIN" -list -json'   # the same, as JSON
alias xcpg='"$XCODEGEN_BIN" generate'   # generate the .xcodeproj from project.yml (XcodeGen)
alias xcps='"$XCODEBUILD_BIN" -showBuildSettings'   # build settings: xcps -scheme MyApp
alias xcpd='"$XCODEBUILD_BIN" -showdestinations'   # valid destinations: xcpd -scheme MyApp

alias xcv='"$XCODEBUILD_BIN" -version'   # Xcode version and build number
alias xcsdk='"$XCODEBUILD_BIN" -showsdks'   # installed SDKs
alias xcsel='xcode-select -p'   # the active developer directory

# ------------------------------------------------------------------------------
# Swift Packages
# ------------------------------------------------------------------------------
alias xckr='"$XCODEBUILD_BIN" -resolvePackageDependencies'   # resolve Swift package dependencies

# ------------------------------------------------------------------------------
# Build
# ------------------------------------------------------------------------------
alias xcb='"$XCODEBUILD_BIN" build'   # build with the scheme's default configuration
alias xcbd='"$XCODEBUILD_BIN" build -configuration Debug'   # Debug build: xcbd -scheme MyApp
alias xcbr='"$XCODEBUILD_BIN" build -configuration Release'   # Release build
alias xcba='"$XCODEBUILD_BIN" analyze'   # static analysis: xcba -scheme MyApp
alias xcbc='"$XCODEBUILD_BIN" clean'   # remove build products for the scheme
alias xcbt='"$XCODEBUILD_BIN" build-for-testing'   # build the app and its test bundles

# ------------------------------------------------------------------------------
# Test
# ------------------------------------------------------------------------------
alias xct='"$XCODEBUILD_BIN" test'   # build and run tests
alias xctw='"$XCODEBUILD_BIN" test-without-building'   # run tests from a previous xcbt

# ------------------------------------------------------------------------------
# Simulator
# ------------------------------------------------------------------------------
alias xcsl='"$XCRUN_BIN" simctl list devices available'   # available simulators
alias xcslb='"$XCRUN_BIN" simctl list devices booted'   # booted simulators
alias xcsrt='"$XCRUN_BIN" simctl list runtimes'   # installed simulator runtimes
alias xcsb='"$XCRUN_BIN" simctl boot'   # boot a simulator: xcsb <name-or-udid>
alias xcsd='"$XCRUN_BIN" simctl shutdown'   # shut down a simulator: xcsd <name-or-udid>
alias xcsda='"$XCRUN_BIN" simctl shutdown all'   # shut down every simulator
alias xcso='open -a Simulator'   # open the Simulator app
alias xcsi='"$XCRUN_BIN" simctl install booted'   # install an .app on the booted simulator
alias xcsla='"$XCRUN_BIN" simctl launch booted'   # launch an app: xcsla <bundle-id>

# ------------------------------------------------------------------------------
# Evidence & Coverage (result bundles need Xcode 16 or later for `get test-results`)
# ------------------------------------------------------------------------------
alias xces='"$XCRUN_BIN" xcresulttool get test-results summary'   # summary JSON: xces --path <xcresult>
alias xcet='"$XCRUN_BIN" xcresulttool get test-results tests'   # every test JSON: xcet --path <xcresult>
alias xccv='"$XCRUN_BIN" xccov view --report'   # coverage table: xccv <xcresult>
alias xccj='"$XCRUN_BIN" xccov view --report --json'   # coverage JSON: xccj <xcresult>

# ------------------------------------------------------------------------------
# Release
# ------------------------------------------------------------------------------
alias xcra='"$XCODEBUILD_BIN" archive -configuration Release'   # archive: xcra -scheme MyApp -archivePath <path>
alias xcrx='"$XCODEBUILD_BIN" -exportArchive'   # export: xcrx -archivePath <path> -exportPath <dir> -exportOptionsPlist <plist>

# ------------------------------------------------------------------------------
# Smart Functions (fzf picker and evidence capture)
# ------------------------------------------------------------------------------
# Drop same-named aliases from other alias files, or the definitions below fail to parse.
unalias xcsbf xctf xcecf 2>/dev/null

# Fuzzy simulator boot: pick an available simulator with fzf, boot it and open the Simulator app.
# Without fzf it prints the simulator list instead.
xcsbf() {
  local udid
  if command -v fzf >/dev/null 2>&1; then
    udid=$("$XCRUN_BIN" simctl list devices available \
      | grep -E '\([0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}\)' \
      | sed 's/^ *//' \
      | fzf --height=45% --reverse --header="Select simulator to boot" \
      | grep -oE '[0-9A-F]{8}(-[0-9A-F]{4}){3}-[0-9A-F]{12}')
    if [ -n "$udid" ]; then
      "$XCRUN_BIN" simctl boot "$udid" && open -a Simulator
    fi
  else
    "$XCRUN_BIN" simctl list devices available
    printf '\nUsage: xcsb <name-or-udid> (install fzf for an interactive picker)\n'
  fi
}

# Run tests and keep the evidence: the result bundle goes to $XC_EVIDENCE_DIR/tests/test.xcresult
# and the full xcodebuild output to $XC_EVIDENCE_DIR/tests/test.log. The previous bundle is
# replaced, because xcodebuild refuses to write over an existing one. Code coverage is turned on
# so xccv and xccj have data to report. Returns xcodebuild's status.
# Usage: xctf -scheme MyApp -destination 'platform=iOS Simulator,name=iPhone 17'
xctf() {
  local dir="$XC_EVIDENCE_DIR/tests"
  mkdir -p "$dir" || return 1
  rm -rf "$dir/test.xcresult"
  (
    set -o pipefail
    "$XCODEBUILD_BIN" test -resultBundlePath "$dir/test.xcresult" -enableCodeCoverage YES "$@" 2>&1 | tee "$dir/test.log"
  )
}

# Timestamped simulator screenshot in $XC_EVIDENCE_DIR/screenshots. Prints the file path.
# Takes an optional simulator name or UDID; the default is the booted simulator.
xcecf() {
  local dir="$XC_EVIDENCE_DIR/screenshots" file
  mkdir -p "$dir" || return 1
  file="$dir/$(date +%Y%m%d-%H%M%S).png"
  "$XCRUN_BIN" simctl io "${1:-booted}" screenshot "$file" >/dev/null && printf '%s\n' "$file"
}
