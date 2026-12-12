#!/bin/bash
# Installs the N1 Wi-Fi autoheal daemon. Run: sudo ./install.sh
set -e
[ "$EUID" -ne 0 ] && { echo "run with sudo: sudo ./install.sh"; exit 1; }
D="$(cd "$(dirname "$0")" && pwd)"
install -o root -g wheel -m 755 "$D/wifi-autoheal.sh" /usr/local/bin/wifi-autoheal.sh
install -o root -g wheel -m 644 "$D/com.n1wifi.autoheal.plist" /Library/LaunchDaemons/
launchctl bootstrap system /Library/LaunchDaemons/com.n1wifi.autoheal.plist 2>/dev/null || true
echo "Installed. Log: /var/log/wifi-autoheal.log (silence = healthy)"
