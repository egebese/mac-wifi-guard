# mac-wifi-guard

**Steady Wi-Fi on macOS.** A small toolkit that removes periodic latency spikes caused by AWDL (AirDrop/Handoff/Continuity), auto-recovers Apple's N1 Wi-Fi chip when it wedges, and tells you what happened from the menu bar.

If 4K streams randomly drop to 480p, Twitter/X videos stall, or calls stutter — while a speed test says everything is fine — this is probably for you.

---

## The problem

Your Mac has one Wi-Fi radio. **AWDL** (Apple Wireless Direct Link) is the peer-to-peer link behind AirDrop, Handoff, Universal Control, Sidecar, AirPlay-to-Mac, Apple Watch unlock and iPhone Mirroring. To stay discoverable, macOS periodically hops that radio **off your router's channel** to listen for nearby Apple devices. While it's away, your packets wait.

It doesn't lower your bandwidth. It makes your latency **jitter** — and video players read jitter as "the network got worse" and drop quality or stall.

It happens even when you're not using any of those features, and turning them off in System Settings is often not enough: macOS brings `awdl0` back up on its own within minutes.

### Measured on an M5 MacBook Pro (macOS 27), 60 s of pings at 10 Hz

| | AWDL active | With `awdl-guard` |
|---|---|---|
| Router ping, spikes > 30 ms | 55 / 600 | **2 / 600** |
| Router ping, jitter (stddev) | 13.6 ms | **3.1 ms** |
| Internet ping, spikes > 30 ms | 78 / 600 | **0 / 600** |
| Internet ping, max | 93 ms | **24 ms** |
| Internet ping, jitter (stddev) | 18.6 ms | **1.2 ms** |

The spikes weren't random: every ~6 seconds latency ramped from ~30 ms to 70–90 ms over ~3 seconds, then dropped. Same pattern to the router and to the internet — so it's the Wi-Fi link, not the ISP.

> How much this hits you depends on your router's channel. AWDL generally lives on channel 6 (2.4 GHz) and 149 (5 GHz; 44 in some regions). If your router is on that same channel the radio barely has to hop, and the effect is much smaller.

---

## Check if you're affected (no install needed)

```bash
# 1. Baseline: 60 s of pings to your router (replace with your gateway IP)
ping -c 600 -i 0.1 192.168.1.1 | tail -1

# 2. Turn AWDL off temporarily
sudo ifconfig awdl0 down

# 3. Measure again right away (macOS may bring AWDL back within minutes)
ping -c 600 -i 0.1 192.168.1.1 | tail -1
```

Compare `max` and `stddev`. A large drop means AWDL is your problem. Undo with `sudo ifconfig awdl0 up`.

---

## What's inside

| Component | What it does | Runs as |
|---|---|---|
| [`awdl-guard/`](awdl-guard) | Keeps `awdl0` down. Checks every 2 s; does nothing while paused. | LaunchDaemon (root) |
| [`n1-autoheal/`](n1-autoheal) | On network change, detects a wedged N1 Wi-Fi driver and restarts it (~25 s, no reboot). Silent when healthy. **M5-era Macs only.** | LaunchDaemon (root) |
| [`menubar/`](menubar) | Menu bar icon + notifications for autoheal events, and a one-click toggle to pause the AWDL guard. Starts at login. | Your user, no root |

---

## Install

Requires macOS 13+ and the Xcode Command Line Tools (`xcode-select --install`) to build the menu bar app.

```bash
git clone https://github.com/egebese/mac-wifi-guard.git
cd mac-wifi-guard

# AWDL guard — the main fix
sudo bash awdl-guard/install.sh

# N1 autoheal — only if your Mac has Apple's N1 Wi-Fi chip (M5-era)
#   check: ps ax | grep -c AppleCentauri   → 3+ means yes
sudo bash n1-autoheal/install.sh

# Menu bar app — builds to ~/Applications/N1 Autoheal.app and registers a login item
bash menubar/build.sh
```

Allow notifications when prompted, then use **Test bildirimi gönder** in the menu to confirm they arrive.

---

## Usage

Click the Wi-Fi icon in the menu bar:

- **AWDL bekçisi** (AWDL guard) — checked = guard on, Wi-Fi steady. Uncheck it when you need AirDrop, Handoff, Apple Watch unlock or iPhone Mirroring; check it again when you're done.
- Status line and last autoheal event.
- **Logu aç** — open the autoheal log.

The icon changes with autoheal state:

| Icon | Meaning |
|---|---|
| `wifi` | Healthy, or just healed |
| `wifi.exclamationmark` | Wedge detected, restarting the driver |
| `wifi.slash` | Still wedged after restart — reboot |

> The menu bar UI is currently in Turkish. PRs for localization are welcome.

### Trade-off

While the guard is on, **AirDrop, Handoff, Universal Clipboard, Universal Control, Sidecar, AirPlay to this Mac, Apple Watch unlock and iPhone Mirroring don't work.** That's the price of a steady link; the toggle is there so you only pay it when you want to.

---

## How it works

**awdl-guard** — a 10-line shell loop under `launchd` (`KeepAlive`). Every 2 seconds: if `/Users/Shared/.awdl-guard-paused` doesn't exist and `awdl0` is `UP`, run `ifconfig awdl0 down`. The menu bar app pauses/resumes it by creating/removing that file, so the app itself never needs root.

**n1-autoheal** — triggered by `launchd` `WatchPaths` on network-config files (never a timer). Waits for a Wi-Fi IP, skips if Ethernet is primary, takes the median of 3 HTTPS fetches. Under 1.5 s → exits silently. Over → kills the N1 DriverKit processes (`AppleCentauri*`, `centaurid`, `airportd`), lets launchd respawn them clean, re-measures and logs `CURED` / `STILL WEDGED` to `/var/log/wifi-autoheal.log`. Rate-limited to once per 10 minutes. See the [upstream README](https://github.com/Ryan-BeppuHome/n1-wifi-autoheal) for the full diagnosis.

**menubar** — a single-file Swift/AppKit app. Polls the autoheal log's size every 5 s, reads only new lines, and posts a notification for each event. It never touches the network.

```
network change ─▶ launchd ─▶ n1-autoheal measures
                                ├─ fast → exit silently
                                └─ slow → restart N1 driver → log
                                                              │
                         menu bar app reads new line ◀────────┘ → notification

awdl0 comes up ─▶ awdl-guard (≤2 s) ─▶ awdl0 down      (unless paused from the menu)
```

---

## Uninstall

```bash
sudo bash awdl-guard/uninstall.sh      # also brings awdl0 back up
sudo bash n1-autoheal/uninstall.sh

launchctl bootout gui/$(id -u)/com.n1wifi.autoheal.menu
rm -rf ~/Library/LaunchAgents/com.n1wifi.autoheal.menu.plist "$HOME/Applications/N1 Autoheal.app"
```

---

## Credits

- **N1 Wi-Fi autoheal** is by **[Ryan-BeppuHome](https://github.com/Ryan-BeppuHome)** — [n1-wifi-autoheal](https://github.com/Ryan-BeppuHome/n1-wifi-autoheal) (MIT). The files in [`n1-autoheal/`](n1-autoheal) are copied from upstream commit [`9b79cfb`](https://github.com/Ryan-BeppuHome/n1-wifi-autoheal/commit/9b79cfba149bcaec24a3b7c792ad810596feaafd), with one change: the daemon script installs to a root-only directory. The diagnosis (driver state, not radio state) and the fix are entirely theirs — go star it.
- The AWDL latency issue has been documented by many people over the years; this repo just packages a guard and a toggle around it.

## License

MIT — see [LICENSE](LICENSE). `n1-autoheal/` remains © Ryan-BeppuHome under MIT.
