#!/bin/bash
# Installs the N1 Wi-Fi autoheal daemon. Run: sudo ./install.sh
set -e
[ "$EUID" -ne 0 ] && { echo "run with sudo: sudo ./install.sh"; exit 1; }
D="$(cd "$(dirname "$0")" && pwd)"
# The daemon runs this as root, so the target dir must be writable by root only.
T=/Library/PrivilegedHelperTools
mkdir -p "$T"
[ "$(stat -f %u "$T")" = 0 ] && ! stat -f %Sp "$T" | cut -c6,9 | grep -q w || { echo "$T is writable by non-root users; aborting."; exit 1; }
launchctl bootout system/com.n1wifi.autoheal 2>/dev/null || true
install -o root -g wheel -m 755 "$D/wifi-autoheal.sh" /Library/PrivilegedHelperTools/wifi-autoheal.sh
install -o root -g wheel -m 644 "$D/com.n1wifi.autoheal.plist" /Library/LaunchDaemons/
launchctl bootstrap system /Library/LaunchDaemons/com.n1wifi.autoheal.plist 2>/dev/null || true
echo "Installed. Log: /var/log/wifi-autoheal.log (silence = healthy)"
