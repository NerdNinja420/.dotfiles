# NetworkManager with the iwd Wi-Fi backend

Switched 2026-09-18 (on Fedora, kept on Arch). `zshrc/setup/scripts/network.sh` does the install,
config and service swap; the files it copies to `/etc` live in `~/.config/iwd/`,
`~/.config/NetworkManager/` and `~/.config/systemd/system/`. Rollback: remove `/etc/NetworkManager/conf.d/wifi-backend.conf`, disable iwd,
unmask + enable wpa_supplicant, restart NetworkManager.

## Why

### What changes
- The Wi-Fi interface is `wlan0`: iwd ships `/usr/lib/systemd/network/80-iwd.link`
  (`NamePolicy=keep kernel`), so udev never renames it to `wlp9s0`. No `wifi-p2p` device.
- iwd owns credentials: PSK networks land in `/var/lib/iwd/<ssid>.psk` on first connect and NM
  profiles keep working unchanged. `iwctl known-networks list` shows what iwd has.

### Two interfaces (`[DriverQuirks] DefaultInterface`)
By default iwd removes the kernel's interface and creates its own, and on the ThinkPad (mt7921e)
it sometimes left both: `iw dev` listed the connected `wlan0` and an idle `wlan1` (Fedora, and
Arch after a reboot on 2026-10-14). tmux-wifi's `iw dev $(get_wireless_device) link` then became
`iw dev wlan1 wlan0 link`, iw answered with its usage text, and the status bar showed "probing …"
or `<devname>`. `DefaultInterface=mt7921e` under `[DriverQuirks]` in `/etc/iwd/main.conf` (set by
`network.sh`) keeps the kernel's interface. It replaces `[General] UseDefaultInterface=true`,
deprecated in iwd 3, and matches on the driver, so it is harmless on other cards. The plugin bug
(it does not pick the *connected* interface) is still there; keep it in mind for any other tool
that reads `iw dev`.

### iwd starts before the interface exists
With the quirk iwd only adopts an interface that is there when it starts; it logs "No default
interface for wiphy 0", ignores the `wlan0` that appears a moment later, and NetworkManager shows
the device as unavailable until `systemctl restart NetworkManager` (seen 2026-10-14).
`systemd/system/iwd.service.d/wait-for-wlan.conf`, copied by `network.sh`, orders iwd after
`sys-subsystem-net-devices-wlan0.device`. It must name `wlan0`, not `wlp9s0`: because of
`80-iwd.link` the `wlp9s0` device never appears, and every boot then waited 90 s for the job to
time out.

## Manual checklist

### Enterprise (eduroam) — the catch
NM's iwd backend refuses 802.1X profiles unless iwd already knows the network
(`nm-device-iwd.c`: "802.1x connections must have IWD provisioning files"). NM writes that file
(`/var/lib/iwd/eduroam.8021x`) itself (`iwd-config-path=auto`, the default), but only when a
profile is *added*, and it silently skips it (`nm-iwd-manager.c`, debug log only) when:
- `connection.permissions` is set. geteduroam sets `user:<you>`.
- `802-1x.altsubject-matches` is set. geteduroam sets `DNS:radius.<institution>`; use `domain-match`.
- `/var/lib/iwd/eduroam.8021x` already exists.

The CA path is copied as is, and iwd runs with `ProtectHome=yes`, so a cert under `$HOME` fails
the handshake. Fixed 2026-10-15 (geteduroam 0.15, TTLS/PAP) by, as root: copy the CA to
`/etc/iwd/eduroam-ca.pem`; in the keyfile drop `permissions=`, turn `altsubject-matches=DNS:X;`
into `domain-match=X` and point `ca-cert=` at the copy; `nmcli connection delete`, put the keyfile
back, `nmcli connection load` it. Then `nmcli connection up "eduroam (from geteduroam)"`.

### eduroam login times out (`[EAPoL] MaxHandshakeTime`)
iwd allows 5 s from association to the end of the handshake, EAP included. The institution's RADIUS often
answers later: "EAP negotiation stopped after the Identity exchange", "4-Way handshake failed …
reason: 15", every attempt exactly 5 s after "associated". iwd then tries the next AP, and after
~15 failures in a minute the controller locks the laptop out: deauth reason 252 right after a
successful login, then `connect-failed, status: 37`/`1` and `connect-timeout` for minutes, which no
restart fixes (2026-10-16, it looked like the `wait-for-wlan.conf` drop-in broke Wi-Fi; it hadn't).
`MaxHandshakeTime=30` under `[EAPoL]` in `main.conf` (not in `iwd.config(5)`, read in `eapol.c`)
gives RADIUS time. Locked out anyway: wait a few minutes, don't keep restarting.

### Nothing reconnects after a failed connection (`ipv4.dhcp-timeout`)
With the iwd backend NM leaves autoconnect to iwd and ignores the profile's `autoconnect-retries`.
On 2026-11-05 an eduroam AP dropped the laptop, iwd logged straight back in, but DHCP got no lease;
NM failed the activation after 45 s and told iwd to disconnect, and an explicit disconnect turns
iwd's autoconnect off. Nothing logged for 10 minutes until a restart.

Handing autoconnect to NM instead (`wifi.iwd.autoconnect=no`) was worse. On 2026-11-07, after a
resume, eduroam's RADIUS stalled through the nearest AP; iwd's `Network.Connect` returned
`net.connman.iwd.Failed`, which `nm-device-iwd.c` maps to `NO_SECRETS` for every network, and
`nm-policy.c` then blocks the profile from autoconnect until a secret agent registers, with no
timer. Wi-Fi stayed off until `nmcli connection up` (its `--ask` agent lifts the block).

So iwd keeps autoconnect, which skips a failing AP and retries on every periodic scan (at most
5 min apart), and `ipv4.dhcp-timeout=2147483647` under `[connection]` in `wifi-backend.conf`
keeps NM from ever failing an activation on DHCP, so it never sends the disconnect.

While a connection is activating, `nmcli device wifi rescan` fails with "Scanning not allowed while
unavailable", even though the device isn't unavailable. `rescan && connect` then never connects.
`nmcli device disconnect wlan0` first, or connect without the rescan.

`nmcli device wifi connect eduroam` can never work for 802.1X on any backend — it tries to
build a profile from the scan result, which has no EAP settings.
