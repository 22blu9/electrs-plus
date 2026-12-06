#!/bin/bash
# btc.15s.sh — merged menu bar plugin (electrs blue / core orange)
# Requires ers-lib.sh in the same folder (install.sh copies it there).
SD="$(cd "$(dirname "$0")" && pwd)"; . "$SD/ers-lib.sh"
BIN="$BIN_DIR"

jget(){ ers_jget "$1"; }
MODE=$(awk -F= '/^mode=/{print $2; exit}' "$BARCONF" 2>/dev/null); MODE=${MODE:-$DEFAULT_MODE}
case "$MODE" in core) MODE=core ;; *) MODE=electrs ;; esac
ICON=$(awk -F= '/^icon=/{print $2; exit}' "$BARCONF" 2>/dev/null); ICON=${ICON:-$MENU_ICON}
COREICON=$(awk -F= '/^coreicon=/{print $2; exit}' "$BARCONF" 2>/dev/null); COREICON=${COREICON:-$CORE_ICON}
FGREEN=$(awk -F= '/^green=/{print $2; exit}' "$BARCONF" 2>/dev/null); GREEN=${FGREEN:-$GREEN}
FORANGE=$(awk -F= '/^orange=/{print $2; exit}' "$BARCONF" 2>/dev/null); ORANGE=${FORANGE:-$ORANGE}
FRED=$(awk -F= '/^red=/{print $2; exit}' "$BARCONF" 2>/dev/null); RED=${FRED:-$RED}
FBLUE=$(awk -F= '/^blue=/{print $2; exit}' "$BARCONF" 2>/dev/null); BLUE=${FBLUE:-$BLUE}

REQ='{"jsonrpc":"1.0","id":"x","method":"getblockcount","params":[]}'
HEIGHT=$(ers_height)
TIP=$(ers_rpc "$REQ" | jget result)
[ -z "$TIP" ] && TIP=$(ers_curl "$(printf '{"jsonrpc":"1.0","id":"x","method":"getblockcount","params":[]}')" "$(ers_auth)" --max-time 6 2>/dev/null | jget result)
ERUN=$(pgrep -x electrs >/dev/null && echo running || echo stopped)
EDB=$(du -sh "$(ers_dbpath)" 2>/dev/null | awk '{print $1}')
CB=$(core_rpc "$REQ" | jget result)

if [ "$MODE" = electrs ]; then
  if [ -z "$TIP" ]; then MENU="$ICON ? | color=$RED"; DETAIL="bitcoind unreachable"
  elif [ "$ERUN" = stopped ]; then MENU="$ICON stopped | color=$RED"; DETAIL="electrs stopped — ers-start"
  elif [ -z "$HEIGHT" ]; then MENU="$ICON ... | color=$ORANGE"; DETAIL="no index data yet"
  else
    LAG=$(( TIP - HEIGHT )); [ "$LAG" -lt 0 ] && LAG=0
    if [ "$LAG" -le "$LAG_TOL" ]; then
      MENU="$ICON $(ers_fmt "$TIP") | color=$BLUE"
      [ "$LAG" -eq 0 ] && DETAIL="synced ($TIP)" || DETAIL="joining $LAG block(s)"
    else
      PCT=$(awk -v h="$HEIGHT" -v t="$TIP" 'BEGIN{printf "%.1f", h*100/t}')
      MENU="$ICON $(ers_fmt "$HEIGHT")→$(ers_fmt "$TIP") ($PCT%) | color=$BLUE"; DETAIL="$HEIGHT / $TIP"
    fi
  fi
else
  if [ -z "$CB" ]; then MENU="$COREICON ? | color=$RED"; DETAIL="Core RPC down"
  else
    CINFO=$(core_rpc '{"jsonrpc":"1.0","id":"x","method":"getblockchaininfo","params":[]}')
    IBD=$(echo "$CINFO" | jget result.initialblockdownload)
    PROG=$(echo "$CINFO" | jget result.verificationprogress)
    CP=$(core_rpc '{"jsonrpc":"1.0","id":"x","method":"getconnectioncount","params":[]}' | jget result)
    if [ "$IBD" = "True" ]; then
      PCT=$(awk -v p="$PROG" 'BEGIN{printf "%.1f", p*100}')
      MENU="$COREICON $PCT% | color=$ORANGE"; DETAIL="Core IBD — $CB blocks"
    elif [ "${CP:-0}" = "0" ]; then
      MENU="$COREICON $(ers_fmt "$CB") | color=$ORANGE"; DETAIL="Core: 0 peers"
    else
      MENU="$COREICON $(ers_fmt "$CB") · ${CP}p | color=$ORANGE"; DETAIL="Core synced, $CP peers"
    fi
  fi
fi

echo "$MENU"
echo "---"
echo "$DETAIL | size=12"
echo "e:${HEIGHT:--} · c:${CB:--} · db:${EDB:-?} | size=10 color=$GREY"
echo "---"
if [ "$MODE" = electrs ]; then
  echo "Switch to Core (orange) | bash=$BIN/ers-bar params1=mode params2=core refresh=true terminal=false"
  echo "---"
  echo "Electrs icon ($ICON)"
  echo "--Icon ⚛ | bash=$BIN/ers-bar params1=icon params2=⚛ refresh=true terminal=false"
  echo "--Icon ⬡ | bash=$BIN/ers-bar params1=icon params2=⬡ refresh=true terminal=false"
  echo "--Icon ₿ | bash=$BIN/ers-bar params1=icon params2=₿ refresh=true terminal=false"
  echo "---"
  echo "Colors"
  echo "--Pick green… | bash=$BIN/ers-color params1=green terminal=true refresh=true"
  echo "--Pick orange… | bash=$BIN/ers-color params1=orange terminal=true refresh=true"
  echo "--Pick red… | bash=$BIN/ers-color params1=red terminal=true refresh=true"
  echo "--Pick blue… | bash=$BIN/ers-color params1=blue terminal=true refresh=true"
  echo "---"
  echo "Format ($(awk -F= '/^format=/{print $2}' "$BARCONF" 2>/dev/null))"
  echo "--Ones | bash=$BIN/ers-bar params1=ones refresh=true terminal=false"
  echo "--Grouped | bash=$BIN/ers-bar params1=grouped refresh=true terminal=false"
  echo "--Thousands | bash=$BIN/ers-bar params1=thousands refresh=true terminal=false"
  echo "--Millions | bash=$BIN/ers-bar params1=millions refresh=true terminal=false"
  echo "---"
  echo "Commands"
  echo "--ers-stat | bash=$BIN/ers-stat terminal=true"
  echo "--ers-health | bash=$BIN/ers-health terminal=true"
  echo "--ers-logs | bash=$BIN/ers-logs terminal=true"
  echo "--ers-start | bash=$BIN/ers-start terminal=true"
  echo "--ers-stop | bash=$BIN/ers-stop terminal=true"
else
  echo "Switch to Electrs (blue) | bash=$BIN/ers-bar params1=mode params2=electrs refresh=true terminal=false"
  echo "---"
  echo "Core icon ($COREICON)"
  echo "--Icon ⚛ | bash=$BIN/ers-bar params1=coreicon params2=⚛ refresh=true terminal=false"
  echo "--Icon ⬡ | bash=$BIN/ers-bar params1=coreicon params2=⬡ refresh=true terminal=false"
  echo "--Icon ₿ | bash=$BIN/ers-bar params1=coreicon params2=₿ refresh=true terminal=false"
  echo "---"
  echo "Commands"
  echo "--core-stat | bash=$BIN/core-stat terminal=true"
  echo "--core-health | bash=$BIN/core-health terminal=true"
  echo "--core-start | bash=$BIN/core-start terminal=true"
  echo "--core-stop | bash=$BIN/core-stop terminal=true"
fi
echo "---"
echo "Refresh now | refresh=true"
