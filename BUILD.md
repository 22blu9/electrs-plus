# BUILD.md — building & configuring the kit

There are two audiences: **you (builder)** assembling/distributing the kit,
and **each user** adapting it to their node. Config surfaces are strictly
separated so neither ever touches code.

## 1. Builder checklist (once, before distributing)

Run from the kit root:

    grep -RInE 'parman|krasimirs|/Volumes/parmanode|2TB External|/opt/homebrew/(var|etc)' scripts/ menubar/ ers-lib.sh install.sh

Expected output: **zero lines**. Any hit means a personal constant leaked
into a shipped file — fix by moving it into `ers-lib.sh` defaults or an
`ers.conf` key, then re-grep. (`/opt/homebrew/bin` as a *candidate* for
BIN_DIR autodetect is allowed; `/opt/homebrew/var|etc` as tor paths is not
— those belong in the generated ers.conf.)

Syntax gate:

    for f in ers-lib.sh install.sh uninstall.sh scripts/* menubar/*; do bash -n "$f" || echo "FAIL: $f"; done

Optional polish: `shellcheck scripts/*` (informal warnings OK).

## 2. Every config file in the tree, and who edits it

| File | Edit when | By whom |
| --- | --- | --- |
| `ers-lib.sh` | Never by hand | Maintainer only (holds defaults) |
| `ers.conf.sample` | Reference only | Read, don't ship-edit |
| `~/.ers/ers.conf` (generated) | After install, anytime | **User** — the whole customization surface |
| `menubar/btc.15s.sh` | Never | Reads ers-lib at runtime |
| `resources/build-icns.sh` | Run, don't edit | User with the PNG |
| `resources/NODE.md` | Optional docs tweak | Anyone |

Rule that makes this work: **scripts contain no constants** — they source
`ers-lib.sh`, which sources `~/.ers/ers.conf`, which is the only place
values ever change.

## 3. User-side configuration reference (~/.ers/ers.conf)

Full annotated sample: `ers.conf.sample`. The keys users most often touch:

| Key | Typical reason to set it |
| --- | --- |
| ELECTRS_CONF / BITCOIN_CONF | Non-standard config locations (probe missed them) |
| RPC_URL / ELECTRUM_PORT / TLS_PORT | Non-standard ports; remote bitcoind host |
| ELECTRS_LOG | Different progress-log path |
| DB_DIR / NETWORK | Pruned/network variants; testnet= etc. |
| PLUGIN_DIR | Enable menu bar (default OFF — see §5) |
| BARCONF | Migration path for an existing swiftbar.conf |
| FORMAT / LAG_TOL / DEFAULT_MODE / *_ICON / GREEN…BLUE | Menu bar taste |
| TOR_LIB / TORRC / TLS_CERT / TLS_KEY / AUTOSTART_SCRIPT | What `ers-backup` covers |
| DISK_WARN_GB | Small-disk boxes |
| ELECTRS_BIN | Wrapper scripts or non-PATH binaries |
| BIN_DIR | Systems where autodetect picks wrong prefix |
| PY / OPEN_CMD | python3 elsewhere; `open` absent on Linux (ers-doc falls back to less) |

Auth is never configured here — parsed at runtime from ELECTRS_CONF
(`auth=`), BITCOIN_CONF (rpcuser/rpcpassword), or the cookie file, in that
order where applicable. Rotating credentials needs zero changes here.

## 4. Icon (.icns) build

The kit ships no binary; the icon is produced locally from the electrs
project logo PNG (1024×1024 recommended):

    cp /path/to/electrs_1024x1024x32.png resources/electrs.png
    ./resources/build-icns.sh          # -> resources/electrs.icns

On macOS installs, install.sh attaches `resources/electrs.icns` to the app
bundle when present (CFBundleIconFile). Attribution is mandatory per the
license action: see `LICENSES/electrs-MIT.txt` header block.

## 5. Design decisions baked in (don't undo casually)

- **PLUGIN_DIR defaults to empty** — the menu bar is opt-in. Users who
  never set it get a pure-CLI kit with zero background actors.
- Backups exclude blockchain/index by design (reproducible); included
  items are keyed by ers.conf, never globbed blindly.
- All commands tolerate missing pieces (down/warn rows, not crashes);
  health output is meaningful even with bitcoind stopped.
- bash 3.2 compatibility (no $((16#..)), no associative arrays).

## 6. Test protocol (per release)

1. Fresh VM/container or second Mac, node present: run install.sh; confirm
   every probe line matches reality.
2. `ers-health` with node UP: expect ok across rpc/rest/electrum/process.
3. Same with electrs STOPPED: process row down, others still ok.
4. `ers-clean` → `ers-height` unchanged (state-file layer working).
5. Menu bar ON: toggle Mode both ways; one block after new tip arrives,
   bar must NOT go red (lag tolerance).
6. `ers-backup` on Linux tar (GNU): archive extracts, hostname identical.
7. Uninstall leaves: electrs running, configs intact, onion serving.

## 7. Known gaps

- systemd/cron autostart templates for Linux: unwritten (macOS bundle+
  Login Item is included via install instructions in README §Autostart).
- Code signing/notarization absent (personal distribution OK).
- `ers-color` (native picker) is macOS-only by nature; other platforms get
  plain `ers-bar color <state> <hex>`.
- Logo asset location in the electrs repo should be cited precisely in
  LICENSES/electrs-MIT.txt once confirmed upstream.
