#!/bin/bash
# AWDL bekçisi: awdl0 açılırsa kapatır (AirDrop/Handoff Wi-Fi'yi periyodik olarak kanal dışına çekip gecikme yaratıyor).
# /Users/Shared/.awdl-guard-paused varsa hiçbir şey yapmaz (menü çubuğundan duraklatma).
PAUSE=/Users/Shared/.awdl-guard-paused
while :; do
  if [ ! -e "$PAUSE" ] && ifconfig awdl0 2>/dev/null | head -1 | grep -q '<UP'; then
    ifconfig awdl0 down
  fi
  sleep 2
done
