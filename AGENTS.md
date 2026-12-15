# AGENTS.md

Instructions for AI coding agents working in or with this repository.

## What this repo is

A single shell file, `xcode.sh`, that defines `xc*` aliases and three small functions around the
Xcode command line tools (`xcodebuild`, `xcrun simctl`, `xcresulttool`, `xccov`) and XcodeGen.
There is no build, no tests, and no dependencies. See `README.md` for what each shortcut does.

## Task: install `xcode.sh` into the user's `~/.zshrc`

When a user asks you to install, set up, or enable the Xcode CLI aliases, follow this
procedure. **Do not download, write, or edit anything until the user has confirmed the plan in
step 2.**

### 1. Decide the install path

- **Default:** `/Users/Shared/LDE/cli-aliases/xcode.sh`
- Use the default unless the user names a different location.
- The default directory may not exist yet. Plan to create it with `mkdir -p`.

### 2. Ask and confirm before doing anything

Present the plan to the user in one short message and wait for an explicit yes. The plan must
state:

1. The source: `https://raw.githubusercontent.com/carlosmarte/LDE-cli-alias-xcode/main/xcode.sh`
   (or the local checkout path if the repo is already cloned on this machine).
2. The destination file (the default path above, or the user's override).
3. That `~/.zshrc` will be appended with a `source` line guarded by a file-exists check, unless
   it already loads the destination (see step 4).
4. Whether the destination file already exists and will be overwritten.
5. Whether `~/.zshrc` already contains an `xcode.sh` source line or a loop that sources every
   file in the destination directory (if so, you will not add a duplicate).
6. Whether any other sourced file defines the same names. Check with
   `grep -nE 'alias xc[a-z]*=|^xc[a-z]*\(\)' ~/.zshrc "$(dirname "$DEST")"/*.sh`. Whichever file
   is sourced last wins, so name each overlap and say which definition will take effect.
7. Whether an installed command shares a shortcut's name. Check with
   `command -v xcb xct xcv xcsd xcsel xcsdk`. The aliases shadow those commands in interactive
   shells, so say so if any is present.

Offer the user the chance to change the destination path. If the user declines or does not
answer, stop. Do not proceed on an assumed yes.

### 3. Pull the file

Only after confirmation:

```sh
mkdir -p "$(dirname "$DEST")"
curl -fsSL https://raw.githubusercontent.com/carlosmarte/LDE-cli-alias-xcode/main/xcode.sh -o "$DEST"
```

If the repo is already cloned locally, copying `xcode.sh` from the checkout is acceptable instead
of `curl`. If `curl` fails, report the error and stop. Do not fall back to writing the aliases
from memory.

Sanity-check the download before installing it: the file should be plain text containing only
comments, the `XCODEBUILD_BIN`, `XCRUN_BIN`, `XCODEGEN_BIN` and `XC_EVIDENCE_DIR` assignments,
`alias xc...` lines, one `unalias` line, and the functions `xcsbf`, `xctf` and `xcecf`. If it
contains anything else, stop and show it to the user.

### 4. Wire it into `~/.zshrc`

First check for an existing line:

```sh
grep -nE 'xcode\.sh|cli-aliases' ~/.zshrc
```

If a line already sources the chosen destination, or a loop sources every `*.sh` file in its
directory, skip this step. If a line sources `xcode.sh` from a different path, tell the user and
ask whether to replace it. Otherwise append:

```sh
cat >> ~/.zshrc <<'ZSH'

# LDE-cli-alias-xcode aliases
[ -f /Users/Shared/LDE/cli-aliases/xcode.sh ] && source /Users/Shared/LDE/cli-aliases/xcode.sh
ZSH
```

Substitute the real destination if the user chose a different path. Append only. Do not rewrite
or reorder other content in `~/.zshrc`, and do not touch `~/.zprofile`, `~/.bashrc`, or any other
shell file unless the user asks.

### 5. Check the prerequisites

```sh
xcode-select -p
xcodebuild -version
command -v xcodegen || ls -l /opt/homebrew/bin/xcodegen
command -v fzf
```

- If `xcode-select -p` prints `/Library/Developer/CommandLineTools`, or `xcodebuild -version`
  fails, say so: the aliases load but `xcodebuild` and `simctl` will not run until the full Xcode
  app is the active developer directory. Tell the user to run
  `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`. Do not run it for them; it
  needs `sudo` and changes a machine-wide setting.
- If the Xcode version is older than 16, tell the user that `xces` and `xcet` will not work.
- If XcodeGen is missing, tell the user that `xcpg` will not run.
- If `fzf` is missing, tell the user that `xcsbf` will print the simulator list instead of
  opening a picker.
- Do not install XcodeGen or `fzf` unless the user asks.

### 6. Verify

Load the file in a clean zsh so the user's current shell and other alias files are not involved:

```sh
zsh -fc 'source "$1" && alias | grep -cE "^xc" && whence -w xcsbf xctf xcecf' _ "$DEST"
```

Expect `32`, followed by three lines ending in `function`. Then tell the user to run
`source ~/.zshrc` or open a new terminal, and show them `xcv` and `xcsl` as the two shortcuts to
try first.

Do not run a shortcut that writes files or changes simulator state to verify the install: `xcpg`,
`xcb`, `xcbd`, `xcbr`, `xcba`, `xcbc`, `xcbt`, `xct`, `xctw`, `xctf`, `xcsb`, `xcsbf`, `xcsd`,
`xcsda`, `xcso`, `xcsi`, `xcsla`, `xcecf`, `xcra` or `xcrx`. Those generate or overwrite a
project, build, delete build products or a previous result bundle, boot or shut down simulators,
install apps, or create archives.

### Summary of guard rails

- Default destination: `/Users/Shared/LDE/cli-aliases/xcode.sh`.
- Always ask and confirm before pulling the file and before editing `~/.zshrc`.
- Never overwrite an existing destination file or `~/.zshrc` line without saying so first.
- Append to `~/.zshrc`; never rewrite it.
- Never delete or edit another alias file to resolve a name overlap without the user's say-so.

## Task: update an existing install

Re-run step 3 to the same destination (confirm first, since it overwrites), then step 6.
`~/.zshrc` does not need to change.

## Task: uninstall

Confirm first, then remove the `source` block from `~/.zshrc` (if step 4 added one) and delete
the destination file.

## Using the shortcuts as an agent

Shell aliases are not loaded in the non-interactive shells agents run commands in. If a user
asks you to run one, run the underlying command from the README table instead. For `xctf` and
`xcecf`, source `xcode.sh` in the same command first, or reproduce what the function does. Note
that `xctf` deletes the previous `./evidence/tests/test.xcresult`. Do not run a clean, archive,
export, simulator shutdown or other state-changing command unless the user asked for the shortcut
that performs it.

## Editing `xcode.sh`

- Keep the naming matrix: `xc` prefix, then the domain (`p`, `k`, `b`, `t`, `s`, `e`, `c`,
  `r`), then the action.
- Never define an alias or function named `xcodebuild`, `xcrun`, `xcodegen` or `xcode-select`.
  It would shadow the binary. Also avoid the names of tools Apple ships in `/usr/bin`, such as
  `xctrace`, `xcdebug`, `xcscontrol` and `xcsdiagnose`.
- Keep each alias on one line, single-quoted, with a trailing `#` comment. Single quotes make
  the `*_BIN` variables expand when the alias runs, which keeps paths with spaces intact.
- Use a function only when an alias cannot do the job, and add its name to the `unalias` line.
- Prefer JSON output (`-json`, `--json`, `xcresulttool get test-results`) over parsing
  human-readable output.
- The file must keep working in both zsh and bash.
- Check every action and flag against `xcodebuild -help`, `xcrun simctl help <subcommand>`,
  `xcrun xcresulttool help` or `xcrun xccov help` before adding it.
- Keep the README tables and the expected alias count in step 6 in sync with the file.
