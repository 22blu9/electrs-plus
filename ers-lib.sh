#!/bin/bash
# ers-lib.sh — shared library for the ers-node-kit. bash 3.2 compatible.
# Sources ~/.ers/ers.conf (or $ERS_CONF); every setting has a safe default.
# Scripts source this as:  . "$(dirname "$0")/ers-lib.sh"

ERS_CONF="${ERS_CONF:-$HOME/.ers/ers.conf}"
[ -f "$ERS_CONF" ] && . "$ERS_CONF"

# --- electrs ---
ELECTRS_CONF="${ELECTRS_CONF:-$HOME/.electrs/config.toml}"
ELECTRS_BIN="${ELECTRS_BIN:-electrs}"
ELECTRUM_PORT="${ELECTRUM_PORT:-50005}"
TLS_PORT="${TLS_PORT:-}"                 # e.g. 50006 (socat stunnel); blank = not used
NETWORK="${NETWORK:-bitcoin}"             # subdir under db_dir

# --- logs ---
ELECTRS_LOG="${ELECTRS_LOG:-$HOME/.electrs/autostart.log}"
[ -r "${ELECTRS_LOG:-/nonexistent}" ] || \
  [ -r "$HOME/.electrs/run_electrs.log" ] && ELECTRS_LOG="$HOME/.electrs/run_electrs.log"

# --- Bitcoin Core ---
BITCOIN_CONF="${BITCOIN_CONF:-$HOME/.bitcoin/bitcoin.conf}"
[ -f "${BITCOIN_CONF:-/nonexistent}" ] || \
  BITCOIN_CONF="$HOME/Library/Application Support/Bitcoin/bitcoin.conf"
BITCOIN_COOKIE="${BITCOIN_COOKIE:-$HOME/.bitcoin/.cookie}"
RPC_URL="${RPC_URL:-http://127.0.0.1:8332}"
RPC_TIMEOUT="${RPC_TIMEOUT:-3}"

# --- paths ---
DB_DIR="${DB_DIR:-}"                      # blank = parse db_dir= from ELECTRS_CONF
BIN_DIR="${BIN_DIR:-}"
[ -n "$BIN_DIR" ] || BIN_DIR="$( [ -d /opt/homebrew/bin ] && echo /opt/homebrew/bin || echo /usr/local/bin )"
PLUGIN_DIR="${PLUGIN_DIR:-}"              # blank = menu bar disabled
STATE_DIR="${STATE_DIR:-$HOME/.ers}"
STATE_FILE="$STATE_DIR/last-height"
BARCONF="${BARCONF:-$STATE_DIR/menubar.conf}"
NODE_MD="${NODE_MD:-$STATE_DIR/NODE.md}"

# --- tor / extras (blank = feature off) ---
TOR_LIB="${TOR_LIB:-}"
TORRC="${TORRC:-}"
TLS_CERT="${TLS_CERT:-}"
TLS_KEY="${TLS_KEY:-}"
AUTOSTART_SCRIPT="${AUTOSTART_SCRIPT:-}"

# --- behavior ---
DISK_WARN_GB="${DISK_WARN_GB:-100}"
FORMAT="${FORMAT:-thousands}"
LAG_TOL="${LAG_TOL:-2}"
case "$LAG_TOL" in ''|*[!0-9]*) LAG_TOL=2 ;; esac
DEFAULT_MODE="${DEFAULT_MODE:-electrs}"
MENU_ICON="${MENU_ICON:-⚛}"
CORE_ICON="${CORE_ICON:-⚛}"
GREEN="${GREEN:-'#34c759'}"; ORANGE="${ORANGE:-'#ff9f0a'}"
RED="${RED:-'#ff453a'}";     BLUE="${BLUE:-'#0a84ff'}"
GREY='#98989d'
PY="${PY:-python3}"
OPEN_CMD="${OPEN_CMD:-open}"

# ---------- helpers ----------

ers_valid_int() { case "${1:-}" in ''|*[!0-9]*) return 1 ;; *) return 0 ;; esac; }

# electrs-first RPC auth (electrs conf auth= -> bitcoin.conf -> cookie)
ers_auth() {
  local a ru rp
  a=$(awk -F'"' '/^auth/{print $2; exit}' "$ELECTRS_CONF" 2>/dev/null)
  if [ -z "$a" ]; then
    ru=$(sed -n 's/^rpcuser=//p' "$BITCOIN_CONF" 2>/dev/null | head -1)
    rp=$(sed -n 's/^rpcpassword=//p' "$BITCOIN_CONF" 2>/dev/null | head -1)
    [ -n "$ru" ] && [ -n "$rp" ] && a="$ru:$rp"
  fi
  [ -z "$a" ] && [ -r "$BITCOIN_COOKIE" ] && a=$(head -1 "$BITCOIN_COOKIE" 2>/dev/null)
  printf '%s' "$a"
}

# Core-first RPC auth (bitcoin.conf -> cookie)
core_auth() {
  local ru rp
  ru=$(sed -n 's/^rpcuser=//p' "$BITCOIN_CONF" 2>/dev/null | head -1)
  rp=$(sed -n 's/^rpcpassword=//p' "$BITCOIN_CONF" 2>/dev/null | head -1)
  if [ -n "$ru" ] && [ -n "$rp" ]; then printf '%s:%s' "$ru" "$rp"; return; fi
  [ -r "$BITCOIN_COOKIE" ] && head -1 "$BITCOIN_COOKIE"
  return 0
}

core_port() {
  local p; p=$(sed -n 's/^rpcport=//p' "$BITCOIN_CONF" 2>/dev/null | head -1)
  printf '%s' "${p:-8332}"
}

core_p2pport() {
  local p; p=$(sed -n 's/^port=//p' "$BITCOIN_CONF" 2>/dev/null | head -1)
  printf '%s' "${p:-8333}"
}

core_datadir() {
  local d; d=$(sed -n 's/^datadir=//p' "$BITCOIN_CONF" 2>/dev/null | head -1)
  if [ -n "$d" ]; then printf '%s' "$d"; else
    case "$(uname)" in Darwin) printf '%s' "$HOME/Library/Application Support/Bitcoin" ;; *) printf '%s' "$HOME/.bitcoin" ;; esac
  fi
}

ers_dbdir() {
  if [ -n "$DB_DIR" ]; then printf '%s' "$DB_DIR"; return; fi
  awk -F'"' '/^db_dir/{print $2; exit}' "$ELECTRS_CONF" 2>/dev/null
}

ers_dbpath() { printf '%s/%s' "$(ers_dbdir)" "$NETWORK"; }

ers_curl() { # $1=json body, $2=auth(empty-ok), uses RPC_URL
  local body="$1" auth="$2"
  if [ -n "$auth" ]; then
    curl -s --max-time "$RPC_TIMEOUT" --user "$auth" -d "$body" "$RPC_URL/" 2>/dev/null
  else
    curl -s --max-time "$RPC_TIMEOUT" -d "$body" "$RPC_URL/" 2>/dev/null
  fi
}

ers_rpc()   { ers_curl "$1" "$(ers_auth)"; }
core_rpc()  { local u; u=$(core_auth); ers_curl "$1" "$u"; }
core_rpc_at() { # $1=body $2=base url ("http://host:port")
  local u; u=$(core_auth)
  if [ -n "$u" ]; then curl -s --max-time "$RPC_TIMEOUT" --user "$u" -d "$1" "$2/" 2>/dev/null
  else curl -s --max-time "$RPC_TIMEOUT" -d "$1" "$2/" 2>/dev/null; fi
}

ers_jget() {
  "$PY" -c 'import sys,json
D=json.load(sys.stdin)
for k in sys.argv[1].split("."):
    if k: D=D[int(k)] if k.isdigit() else D[k]
print(D if not isinstance(D,(dict,list)) else json.dumps(D))' "$1" 2>/dev/null
}

ers_fmt() {
  case "$FORMAT" in
    ones)      printf '%d' "$1" ;;
    grouped)   echo "$1" | sed -E ':a; s/([0-9]+)([0-9]{3})$/\1,\2/; ta' ;;
    thousands) if [ "$1" -ge 1000 ]; then awk -v n="$1" 'BEGIN{printf "%.0fK", n/1000}'; else printf '%d' "$1"; fi ;;
    millions)  awk -v n="$1" 'BEGIN{printf "%.2fM", n/1000000}' ;;
    *)         printf '%d' "$1" ;;
  esac
}

# index height: live Electrum RPC > log > persisted state file
ers_height() {
  local H=""
  if command -v nc >/dev/null 2>&1; then
    H=$(printf '{"jsonrpc":"2.0","id":0,"method":"blockchain.headers.subscribe","params":[]}\n' \
      | nc -w 2 127.0.0.1 "$ELECTRUM_PORT" 2>/dev/null \
      | "$PY" -c 'import sys,json
try: print(json.load(sys.stdin)["result"]["height"])
except Exception: print("")' 2>/dev/null)
  fi
  ers_valid_int "$H" || H=""
  if [ -z "$H" ]; then
    H=$(grep 'height=' "${ELECTRS_LOG:-/nonexistent}" 2>/dev/null | tail -1 | sed -E 's/.*height=([0-9]+).*/\1/')
    ers_valid_int "$H" || H=""
  fi
  if [ -n "$H" ]; then
    mkdir -p "$STATE_DIR" 2>/dev/null
    printf '%s\n' "$H" > "$STATE_FILE" 2>/dev/null
  elif [ -r "$STATE_FILE" ]; then
    H=$(head -1 "$STATE_FILE" 2>/dev/null)
    ers_valid_int "$H" || H=""
  fi
  printf '%s\n' "$H"
}
