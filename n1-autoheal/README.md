# n1-autoheal

Copied from **[Ryan-BeppuHome/n1-wifi-autoheal](https://github.com/Ryan-BeppuHome/n1-wifi-autoheal)** (MIT), commit [`9b79cfb`](https://github.com/Ryan-BeppuHome/n1-wifi-autoheal/commit/9b79cfba149bcaec24a3b7c792ad810596feaafd). The only change: the script is installed to `/Library/PrivilegedHelperTools/` (root-only, with an ownership check) instead of `/usr/local/bin/`, which is user-writable on some Macs and would let a non-root process swap a script that runs as root. All credit for the diagnosis and the fix goes to the original author — read their README for the full write-up.

Install: `sudo bash install.sh` · Uninstall: `sudo bash uninstall.sh` · Log: `/var/log/wifi-autoheal.log` (silence = healthy)
