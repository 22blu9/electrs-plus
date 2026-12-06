# ers-node-kit

An operations & observability kit for **existing electrs nodes**.
Eighteen `ers-*` commands + thirteen optional `core-*` companions, one
shared config (`~/.ers/ers.conf`), an optional macOS menu bar, and a
backup tool for the files that cannot be regenerated.

Design rule: the kit never creates, moves, or reindexes node data.
Read-only reporting everywhere except `ers-start`/`ers-stop` (process
control) and `ers-clean` (truncates one log, preserving index height
in `~/.ers/last-height`).

## Requirements

- Working electrs 0.12+ (bindex; Bitcoin Core 31+) — https://github.com/romanz/electrs
- `python3`; `curl`; `nc` (optional, enables live-height lookup)
- Full experience is macOS (bundle/autostart/menubar/color picker).
  Linux: CLI commands work out of the box; menubar & bundle are skipped
  unless configured.

## Quickstart

    ./install.sh
    exec $SHELL        # fresh shell
    ers-health         # colored health table
    ers-help           # all commands

install.sh probes your node read-only, writes `~/.ers/ers.conf`, installs
commands (macOS: `~/Applications/<APP_NAME>.app/Contents/MacOS`; Linux:
`~/.ers/bin`) and symlinks onto PATH. Mis-detected anything? Edit
`ers.conf` — every command re-reads it live; no reinstall needed.

## Configuration

See `ers.conf.sample` (fully commented) and `BUILD.md` §3 for the full
key reference. Headlines:

- Auth: parsed runtime from electrs `auth=` → bitcoin.conf → cookie.
- Menu bar: **off by default** — set `PLUGIN_DIR` to your SwiftBar folder
  to enable, then rerun install.sh.
- Behavior knobs: FORMAT, LAG_TOL, DEFAULT_MODE, icons, four colors.

## Command tables

`ers-*`: stat · health(+watch) · height · start · stop · logs · ports ·
addr · clients · peers · version · watch · clean · bar · color · backup ·
doc · help.

`core-*` (if shipped): stat · health(+watch) · start(graceful-launch) ·
stop(RPC 'stop', never kill) · logs · peers · clients · ports · addr ·
version · watch · clean · help.

## Autostart (macOS)

Create the bundle as a Login Item pointing at your own start wrapper, or
reuse the pattern: Login Item app → script polls `RPC_URL/rest/`
until bitcoind answers → `caffeinate -ims` wraps electrs in a retry loop.
Set AUTOSTART_SCRIPT in ers.conf so ers-backup archives it.

## Security model

Nothing hardcoded, downloaded, or remotely executed; localhost-only
calls to ports you configured. Harden by rotating rpc credentials —
suite re-reads them automatically.

## Troubleshooting

Field-tested playbook lives in `resources/NODE.md` (also via `ers-doc`):
timeout key `_secs` suffix, bindex REST deadlines, rpcthreads, bash-3.2
quirks, BSD tar, zsh comments, SwiftBar dash-submenus, tor perms, and
the post-upgrade config-regeneration trap.

## Credits

- electrs — © Roman Zeyde & contributors, MIT (icon + project): see
  LICENSES/electrs-MIT.txt
- Bitcoin Core — © The Bitcoin Core developers, MIT
- SwiftBar — © Amr Hameid & contributors, MIT
- ers-node-kit — MIT
