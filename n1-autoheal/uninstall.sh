#!/bin/bash
[ "$EUID" -ne 0 ] && { echo "run with sudo: sudo ./uninstall.sh"; exit 1; }
launchctl bootout system/com.n1wifi.autoheal 2>/dev/null || true
rm -f /Library/LaunchDaemons/com.n1wifi.autoheal.plist /Library/PrivilegedHelperTools/wifi-autoheal.sh /usr/local/bin/wifi-autoheal.sh
echo "Removed."
