# LDE-cli-alias-xcode

Shell aliases around the Xcode command line tools (`xcodebuild`, `xcrun simctl`, `xcresulttool`,
`xccov`) and [XcodeGen](https://github.com/yonaskolb/XcodeGen), so the daily project, build, test
and simulator commands are a few keystrokes: inspect and generate a project, build and analyze,
boot a simulator, run tests while keeping the result bundle, read results and coverage, and
archive a release. Everything lives in a single file, [`xcode.sh`](xcode.sh), and works in zsh
and bash.

This is the Xcode counterpart of
[LDE-cli-alias-gh](https://github.com/carlosmarte/LDE-cli-alias-gh),
[LDE-cli-alias-claude](https://github.com/carlosmarte/LDE-cli-alias-claude) and
[LDE-cli-alias-antigravity](https://github.com/carlosmarte/LDE-cli-alias-antigravity) and follows
the same layout.

## Naming matrix

Shortcuts start with `xc`, then a domain prefix, then an action. Nothing redefines `xcodebuild`,
`xcrun` or `xcodegen`, so scripts and CI keep working.

| Prefix | Domain |
|---|---|
| `xcp*` | Project |
| `xck*` | Swift packages |
| `xcb*` | Build |
| `xct*` | Test |
| `xcs*` | Simulator |
| `xce*` | Evidence (test results, screenshots) |
| `xcc*` | Coverage |
| `xcr*` | Release |
| `xcv`, `xcsdk`, `xcsel` | Toolchain |

Common action suffixes: `l` list, `j` JSON, `f` function (an `fzf` picker or one that writes
evidence files).

## Quick reference

| Shortcut | Domain | What it does |
|---|---|---|
| `xcpl` / `xcplj` | Project | List targets, configurations and schemes, as text or JSON |
| `xcpg` | Project | `xcodegen generate` |
| `xckr` | Packages | Resolve Swift package dependencies |
| `xcb` / `xcbd` / `xcbr` | Build | Build with the default, Debug or Release configuration |
| `xcba` / `xcbc` | Build | Static analysis / clean |
| `xcsl` / `xcsbf` | Simulator | List available simulators / `fzf` picker that boots the selected one |
| `xct` / `xctf` | Test | Run tests / run tests and keep the result bundle and log |
| `xces --path <xcresult>` | Evidence | Test summary JSON from a result bundle |
| `xccv <xcresult>` / `xccj <xcresult>` | Coverage | Coverage report as a table or JSON |
| `xcecf` | Evidence | Timestamped screenshot of the booted simulator |
| `xcra` / `xcrx` | Release | Archive with the Release configuration / export an archive |

`xcpg`, `xcsb`, `xcsbf`, `xcsd`, `xcsda`, `xcsi`, `xcsla`, `xctf`, `xcecf`, `xcbc`, `xcra` and
`xcrx` write files or change simulator state. The build and test shortcuts write to DerivedData.
The rest only read.

### A full pass

```sh
# Inspect project
xcpl

# Generate project
xcpg

# Resolve dependencies
xckr

# Build application
xcbd -scheme MyApp

# List available simulators
xcsl

# Interactively select and boot simulator
xcsbf

# Run tests and preserve verification evidence
xctf -scheme MyApp \
    -destination 'platform=iOS Simulator,name=iPhone 17'

# Inspect test results
xces --path ./evidence/tests/test.xcresult

# Inspect coverage
xccj ./evidence/tests/test.xcresult

# Capture timestamped screenshot
xcecf

# Analyze source code
xcba -scheme MyApp

# Create release archive
xcra -scheme MyApp -archivePath ./dist/MyApp.xcarchive
```

### Piping into an AI CLI

`xces`, `xcet`, `xccj` and `xcplj` write JSON to stdout, and `xctf` leaves the full build log in
`./evidence/tests/test.log`, so they feed straight into a headless agent query such as `clq`
(LDE-cli-alias-claude) or `agq` (LDE-cli-alias-antigravity):

```sh
xces --path ./evidence/tests/test.xcresult | clq "Summarize the failing tests"
xccj ./evidence/tests/test.xcresult | jq '.targets[] | {name, lineCoverage}'
tail -n 200 ./evidence/tests/test.log | clq "Identify the root cause and the minimal fix"
```

## Aliases

`xcodebuild`, `xcrun` and `xcodegen` below stand for `$XCODEBUILD_BIN`, `$XCRUN_BIN` and
`$XCODEGEN_BIN`. Every alias passes extra arguments through, so add `-project`, `-workspace`,
`-scheme` or `-destination` as needed.

### Project and toolchain

| Alias | Runs | What it does |
|---|---|---|
| `xcpl` | `xcodebuild -list` | Lists the targets, configurations and schemes of the project in this directory. |
| `xcplj` | `xcodebuild -list -json` | The same, as JSON. |
| `xcpg` | `xcodegen generate` | Generates the `.xcodeproj` from `project.yml`. |
| `xcps` | `xcodebuild -showBuildSettings` | Prints build settings. Pass `-scheme`. |
| `xcpd` | `xcodebuild -showdestinations` | Lists the valid destinations for a scheme. Pass `-scheme`. |
| `xcv` | `xcodebuild -version` | Shows the Xcode version and build number. |
| `xcsdk` | `xcodebuild -showsdks` | Lists installed SDKs. |
| `xcsel` | `xcode-select -p` | Prints the active developer directory. |

### Swift packages

| Alias | Runs | What it does |
|---|---|---|
| `xckr` | `xcodebuild -resolvePackageDependencies` | Resolves Swift package dependencies. |

### Build

| Alias | Runs | What it does |
|---|---|---|
| `xcb` | `xcodebuild build` | Builds with the scheme's default configuration. |
| `xcbd` | `xcodebuild build -configuration Debug` | Debug build. |
| `xcbr` | `xcodebuild build -configuration Release` | Release build. |
| `xcba` | `xcodebuild analyze` | Runs the static analyzer. |
| `xcbc` | `xcodebuild clean` | Removes the scheme's build products. |
| `xcbt` | `xcodebuild build-for-testing` | Builds the app and its test bundles without running them. |

### Test

| Alias | Runs | What it does |
|---|---|---|
| `xct` | `xcodebuild test` | Builds and runs tests. |
| `xctw` | `xcodebuild test-without-building` | Runs tests from a previous `xcbt`. |

### Simulator

| Alias | Runs | What it does |
|---|---|---|
| `xcsl` | `xcrun simctl list devices available` | Lists available simulators. |
| `xcslb` | `xcrun simctl list devices booted` | Lists booted simulators. |
| `xcsrt` | `xcrun simctl list runtimes` | Lists installed simulator runtimes. |
| `xcsb` | `xcrun simctl boot` | Boots a simulator by name or UDID. |
| `xcsd` | `xcrun simctl shutdown` | Shuts down a simulator by name or UDID. |
| `xcsda` | `xcrun simctl shutdown all` | Shuts down every simulator. |
| `xcso` | `open -a Simulator` | Opens the Simulator app. |
| `xcsi` | `xcrun simctl install booted` | Installs an `.app` on the booted simulator. |
| `xcsla` | `xcrun simctl launch booted` | Launches an app by bundle id on the booted simulator. |

### Evidence and coverage

| Alias | Runs | What it does |
|---|---|---|
| `xces` | `xcrun xcresulttool get test-results summary` | Test summary JSON. Pass `--path <xcresult>`. |
| `xcet` | `xcrun xcresulttool get test-results tests` | Every test and its result as JSON. Pass `--path <xcresult>`. |
| `xccv` | `xcrun xccov view --report` | Coverage per target, file and function as a table. Pass the `.xcresult` path. |
| `xccj` | `xcrun xccov view --report --json` | The same, as JSON. |

### Release

| Alias | Runs | What it does |
|---|---|---|
| `xcra` | `xcodebuild archive -configuration Release` | Creates an archive. Pass `-scheme` and `-archivePath`. |
| `xcrx` | `xcodebuild -exportArchive` | Exports an archive. Pass `-archivePath`, `-exportPath` and `-exportOptionsPlist`. |

## Functions

| Function | What it does |
|---|---|
| `xcsbf` | Pipes the available simulators into `fzf`, boots the selected one and opens the Simulator app. Without `fzf` it prints the simulator list. |
| `xctf [xcodebuild args]` | Runs `xcodebuild test` with code coverage on, writing the result bundle to `./evidence/tests/test.xcresult` and the full output to `./evidence/tests/test.log`. Returns `xcodebuild`'s exit status. |
| `xcecf [simulator]` | Saves a screenshot to `./evidence/screenshots/<YYYYmmdd-HHMMSS>.png` and prints the path. Defaults to the booted simulator. |

`xctf` passes its arguments to `xcodebuild test`, after `-resultBundlePath` and
`-enableCodeCoverage YES`.

`xcsbf` reads the UDID from the selected line. Booting a simulator that is already booted is
reported as an error by `simctl`, and the Simulator app is not opened.

## Differences from `xcodebuild` defaults

- **`xctf` replaces the previous result bundle.** `xcodebuild` refuses to write to a
  `-resultBundlePath` that already exists, so `xctf` deletes `./evidence/tests/test.xcresult`
  before each run. `test.log` is overwritten too. Copy them elsewhere to keep a run.
- **`xctf` turns code coverage on.** It passes `-enableCodeCoverage YES` regardless of the
  scheme's setting, so `xccv` and `xccj` have data.
- **`xcra` archives Release.** It always passes `-configuration Release`. Run
  `xcodebuild archive` directly to use the scheme's archive configuration.
- **`xcbd` and `xcbr` name the configuration.** They fail on a project that has no `Debug` or
  `Release` configuration. Use `xcb -configuration <name>` there.

## Configuration

Set a variable before the file is sourced to override it. `XC_EVIDENCE_DIR` is read each time a
function runs, so it can also be changed afterwards.

| Variable | Default | Purpose |
|---|---|---|
| `XCODEBUILD_BIN` | `xcodebuild` from `PATH` | The `xcodebuild` executable. |
| `XCRUN_BIN` | `xcrun` from `PATH` | The `xcrun` executable, used for `simctl`, `xcresulttool` and `xccov`. |
| `XCODEGEN_BIN` | `xcodegen` from `PATH`; `/opt/homebrew/bin/xcodegen` if it is not on `PATH` but exists there | The XcodeGen executable. |
| `XC_EVIDENCE_DIR` | `./evidence` | Where `xctf` and `xcecf` write. Relative paths resolve against the current directory. |

Paths containing spaces are supported.

## Requirements

- macOS with the full Xcode app, selected as the active developer directory. If `xcsel` prints
  `/Library/Developer/CommandLineTools`, `xcodebuild` will not run; switch with
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`, or export `DEVELOPER_DIR`.
- Xcode 16 or later for `xces` and `xcet` (`xcresulttool get test-results`). Checked against
  Xcode 27.2.
- Optional: [XcodeGen](https://github.com/yonaskolb/XcodeGen) for `xcpg`.
- Optional: [`fzf`](https://github.com/junegunn/fzf) for the `xcsbf` picker.

## Install

The aliases are sourced from `~/.zshrc`. The recommended location for the file is
`/Users/Shared/LDE/cli-aliases/xcode.sh` so it is shared across users on the machine.
The loader below reads only that folder; to keep the file elsewhere, source it directly.

```sh
mkdir -p /Users/Shared/LDE/cli-aliases
curl -fsSL https://raw.githubusercontent.com/carlosmarte/LDE-cli-alias-xcode/main/xcode.sh \
  -o /Users/Shared/LDE/cli-aliases/xcode.sh

# add the shared loader to ~/.zshrc, unless it is already there
grep -qF '>>> LDE cli-aliases loader >>>' ~/.zshrc || cat >> ~/.zshrc <<'ZSH'

# >>> LDE cli-aliases loader >>>
# Sources every LDE-cli-alias-* file; (N) = no error when the folder is empty or missing
for _lde_alias_file in /Users/Shared/LDE/cli-aliases/*.sh(N); do
  source "$_lde_alias_file"
done
unset _lde_alias_file
# <<< LDE cli-aliases loader <<<
ZSH

source ~/.zshrc
```

Or, if you have this repo cloned, source it straight from the checkout:

```sh
echo 'source /path/to/LDE-cli-alias-xcode/xcode.sh' >> ~/.zshrc
```

### The `~/.zshrc` loader

One loader block in `~/.zshrc` serves every `LDE-cli-alias-*` repo. It sources each `*.sh` file in
`/Users/Shared/LDE/cli-aliases/`, so adding another alias file needs no further `~/.zshrc` edit:

```zsh
# >>> LDE cli-aliases loader >>>
# Sources every LDE-cli-alias-* file; (N) = no error when the folder is empty or missing
for _lde_alias_file in /Users/Shared/LDE/cli-aliases/*.sh(N); do
  source "$_lde_alias_file"
done
unset _lde_alias_file
# <<< LDE cli-aliases loader <<<
```

> [!WARNING]
> - **Add it once.** The block is shared by all `LDE-cli-alias-*` repos. Do not add one per repo.
> - **Remove older single-file lines.** If `~/.zshrc` still has a line such as
>   `[ -f /Users/Shared/LDE/cli-aliases/xcode.sh ] && source ...`, delete it, or the file loads twice.
> - **Every `*.sh` file in the folder runs in every new terminal.** Keep only files you trust there,
>   and do not make the folder writable by other users. Other file types are ignored.
> - **Name clashes: the last file wins.** Files load in alphabetical order, so if two define the
>   same name, the later filename takes effect.
> - **Keep the files fast.** A command that runs while a file loads, such as `$(brew --prefix)` or
>   `eval "$(tool init)"`, slows down every new terminal. Put it inside a function instead.
> - **zsh only.** `(N)` is a syntax error in bash. In `~/.bashrc`, use the version below.

```bash
for _lde_alias_file in /Users/Shared/LDE/cli-aliases/*.sh; do
  if [ -f "$_lde_alias_file" ]; then source "$_lde_alias_file"; fi
done
unset _lde_alias_file
```

### Installing with an AI agent

[`AGENTS.md`](AGENTS.md) contains step-by-step instructions for a coding agent (Claude Code,
Codex, Cursor, etc.) to install `xcode.sh` into your `~/.zshrc`. The agent defaults to the shared
path above and asks for confirmation before downloading or editing anything.

## Update

Re-run the `curl` command above to overwrite the file with the latest version, then
`source ~/.zshrc` or open a new shell.

## Uninstall

Delete the file. Leave the loader in `~/.zshrc`, because other `LDE-cli-alias-*` files use it:

```sh
rm /Users/Shared/LDE/cli-aliases/xcode.sh
```

## Verify

```sh
alias | grep -E '^xc'
xcv                # shows the Xcode version
alias xcra         # shows the archive flags
xcsl
```

## License

[MIT](LICENSE)
