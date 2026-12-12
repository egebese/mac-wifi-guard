#!/bin/bash
# Kurulum: sudo bash install.sh
set -e
[ "$EUID" -ne 0 ] && { echo "sudo ile çalıştır: sudo bash install.sh"; exit 1; }
D="$(cd "$(dirname "$0")" && pwd)"
# Root daemon çalıştıracağı için hedef klasör sadece root tarafından yazılabilir olmalı.
T=/Library/PrivilegedHelperTools
mkdir -p "$T"
[ "$(stat -f %u "$T")" = 0 ] && ! stat -f %Sp "$T" | cut -c6,9 | grep -q w || { echo "$T root dışında yazılabilir, kurulum durduruldu."; exit 1; }
launchctl bootout system/com.n1wifi.awdlguard 2>/dev/null || true
install -o root -g wheel -m 755 "$D/awdl-guard.sh" /Library/PrivilegedHelperTools/awdl-guard.sh
install -o root -g wheel -m 644 "$D/com.n1wifi.awdlguard.plist" /Library/LaunchDaemons/
launchctl bootstrap system /Library/LaunchDaemons/com.n1wifi.awdlguard.plist
echo "AWDL bekçisi kuruldu."
