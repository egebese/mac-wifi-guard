#!/bin/bash
[ "$EUID" -ne 0 ] && { echo "sudo ile çalıştır: sudo bash uninstall.sh"; exit 1; }
launchctl bootout system/com.n1wifi.awdlguard 2>/dev/null || true
rm -f /Library/LaunchDaemons/com.n1wifi.awdlguard.plist /usr/local/bin/awdl-guard.sh /Users/Shared/.awdl-guard-paused
ifconfig awdl0 up 2>/dev/null || true
echo "AWDL bekçisi kaldırıldı."
