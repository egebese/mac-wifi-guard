#!/bin/bash
# wifi-autoheal.sh — fires on NETWORK CHANGE (never a timer). Verifies, then restarts the N1 Wi-Fi
# driver only if genuinely wedged. Root-owned; LaunchDaemon com.n1wifi.autoheal.
# v2 2026-08-31: polls for readiness instead of fixed sleeps. ~87s -> ~25s. Logs TRUE elapsed time.
LOG=/var/log/wifi-autoheal.log
STAMP=/var/run/wifi-autoheal.last
COOLDOWN=600     # at most one heal per 10 min
BAD=1.5          # median secs above this = wedged (healthy ~0.08s; wedged pegs at the 4s cap)
T0=$(date +%s)
say(){ echo "$(date '+%F %H:%M:%S') [+$(( $(date +%s) - T0 ))s] $*" >> "$LOG"; }

if [ -f "$STAMP" ]; then
  [ $(( $(date +%s) - $(stat -f %m "$STAMP") )) -lt "$COOLDOWN" ] && exit 0
fi

wait_for_ip(){ local n=0; while [ $n -lt "$1" ]; do [ -n "$(ipconfig getifaddr en0)" ] && return 0; sleep 1; n=$((n+1)); done; return 1; }
wait_for_drivers(){ local n=0; while [ $n -lt "$1" ]; do
    [ "$(pgrep -f AppleCentauri | wc -l | tr -d ' ')" -ge 3 ] && return 0; sleep 1; n=$((n+1)); done; return 1; }

wait_for_ip 25 || exit 0                                   # no Wi-Fi IP -> not our business
[ "$(route -n get default 2>/dev/null | awk '/interface:/{print $2}')" != "en0" ] && exit 0  # Ethernet in use

median(){ local t=(); for i in 1 2 3; do
    t+=("$(curl -s --interface en0 -o /dev/null -w '%{time_total}' --max-time 4 \
        https://www.google.com/generate_204 2>/dev/null || echo 4)")
  done; printf '%s\n' "${t[@]}" | sort -n | sed -n '2p'; }
bad(){ awk -v m="$1" -v b="$BAD" 'BEGIN{exit !(m+0>b+0)}'; }

M=$(median)
bad "$M" || exit 0                                          # healthy: silent, no action

say "WEDGED on $(ipconfig getifaddr en0): median ${M}s — restarting Wi-Fi driver"
touch "$STAMP"
pkill -9 -f AppleCentauri; pkill -9 -x centaurid; pkill -9 -x airportd
wait_for_drivers 15
networksetup -setairportpower en0 on >/dev/null 2>&1
wait_for_ip 15
A=$(median)
if bad "$A"; then say "STILL WEDGED after driver restart (${A}s) — reboot may be needed"
else say "CURED: ${M}s -> ${A}s  (total ${SECONDS}s from daemon start)"; fi
