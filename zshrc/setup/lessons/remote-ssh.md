# Remote SSH Setup (lhome/rhome)

**lhome** = home machine (Arch, `<LAN-IP>`), **rhome** = same machine over public IP.
Key: `~/.ssh/id_ed25519_usb128`

## Why

### Why `--remote` and not the plain rofi command
Running `thememode.sh <flavor>` over ssh looks equivalent and is not. Almost
everything in the rofi path is guarded or fails harmlessly without a Wayland
session, but two blocks kill a process and then try to restart it:

```sh
if pkill -x waybar; then sleep 0.3; fi
waybar >/dev/null 2>&1 &        # no WAYLAND_DISPLAY over ssh -> exits at once
```
and the same shape for `zen-bin`, where the zen.cfg bridge is not installed. The
`pkill` succeeds and the restart does not, so you ssh in and leave that desktop
with no bar and no browser, unrecoverable from your side. `--remote` runs
`_set_flavor` plus `_reload_tui` — signals, the tmux server, nvim sockets — and
skips every GUI restart.

Harmless but worth knowing: `awww query` fails over ssh, so `_cur_wall` comes
back empty and `random_wallpaper` fires for nothing. `gsettings` and the portal
restart may actually succeed, since pam_systemd gives the ssh session an
`XDG_RUNTIME_DIR` and the session bus is reachable through it.

### The tradeoff
The flip is persistent: ssh in from a latte machine and that box **stays** latte,
including the next time you open it directly and on its next boot, since `--init`
restores from the same file. The env var is the part that is per-session, which
is why both are kept — two clients with different flavors still each get their
own nvim and prompt, and nvim is right even when the flip does not run at all.

The flavor file stays authoritative locally. An env var is read at process start,
so it can never drive live switching: `thememode.sh` repaints running nvim over
its socket and re-renders oh-my-posh via WINCH, both off the file/symlink. For
the same reason oh-my-posh keeps the `current_theme` symlink locally — it bakes
the config path in at init, and only the symlink moving underneath makes
TRAPWINCH pick up a switch.

`bat` is wired the same way, with one wrinkle: it has no include directive and
picks its theme by *name*, so the whole config is the theme file — four copies of
`bat/config` differing only in the `--theme=` line, exactly as lazygit does it.

`--theme=auto` with `--theme-light`/`--theme-dark` looks like it should make all
of that unnecessary. It does not: in testing it fell back to Monokai whenever bat
could not query the terminal, and it only splits light from dark, so frappe,
macchiato and mocha would collapse into one theme.

## Manual checklist

### 1. sshd on lhome
```sh
sudo pacman -S openssh
sudo systemctl enable --now sshd
```
`/etc/ssh/sshd_config`:
```
PasswordAuthentication no
PubkeyAuthentication yes
AcceptEnv CATPPUCCIN_FLAVOR
```
`sudo systemctl reload sshd` after editing. `zshrc/setup/scripts/network.sh` appends
the `AcceptEnv` line on a fresh install; see section 6 for what it is for.

### 2. Deploy key
```sh
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_usb128 -C "usb128"
ssh-copy-id -i ~/.ssh/id_ed25519_usb128.pub nerdninja420@<LAN-IP>
```

### 3. Router port forwarding
TCP port 22 → `<LAN-IP>:22`. Also set a static DHCP lease for lhome's MAC so its local IP never changes.

### 4. SSH client config (`~/.config/ssh/config`)
```
Host lhome
    Hostname <LAN-IP>
    User nerdninja420
    IdentityFile ~/.ssh/id_ed25519_usb128

Host rhome
    Hostname <public-ip>   # or duckdns hostname
    User nerdninja420
    IdentityFile ~/.ssh/id_ed25519_usb128
```

### 5. DuckDNS (fix public IP changes)
Register at duckdns.org, create a subdomain, then on lhome:
```sh
# ~/duckdns/duck.sh
echo url="https://www.duckdns.org/update?domains=SUBDOMAIN&token=TOKEN&ip=" | curl -k -o ~/duckdns/duck.log -K -
```
Run every 5min via cron: `*/5 * * * * ~/duckdns/duck.sh`
Then set `rhome` Hostname to `SUBDOMAIN.duckdns.org`.

### 6. Catppuccin flavor follows the client
Remote TUIs read the *remote* box's flavor file, so `ssh` from a latte machine
into a mocha one painted mocha highlights into a latte terminal. Worst in nvim,
which runs `transparent_background` and so drew remote-flavor highlights straight
onto the local background — half the screen latte, half mocha.

SUPER+S (`hypr/scripts/launch-kitmux-ssh.sh`) sends this machine's flavor:
```sh
CATPPUCCIN_FLAVOR="$(cat ~/.local/share/nvim/catppuccin-flavor)" kitty ssh -t rhome ...
```
A command prefix, not an export. Read fresh on every launch, so a session that
outlives a flavor switch still sends the current one; and it never enters the
local environment, where a stale value would pin newly launched TUIs to the old
flavor while the file was already correct. kitty passes it down to the ssh binary
it execs, and `SendEnv` carries it from there.

This lived in a zsh `ssh` function until it was dropped, which only ever covered
ssh typed into an interactive shell — SUPER+S bypassed it entirely, Hyprland
execing the script and kitty the ssh binary with no shell in between. The launcher
is now the only entry point, so a hand-typed `ssh` forwards nothing; a future
non-shell launcher would need the prefix again.

An env var only reaches programs that read one. nvim and oh-my-posh do; lazygit,
btop, yazi, zathura and tmux are driven purely by the `current_theme` symlinks,
so the remote's `zshrc.zsh` also flips those on login:

```zsh
if [[ -n "$SSH_CONNECTION" && -n "$CATPPUCCIN_FLAVOR" ]] &&
   [[ "$CATPPUCCIN_FLAVOR" != "$(cat ~/.local/share/nvim/catppuccin-flavor)" ]]; then
  ~/.config/rofi/scripts/theme/thememode.sh --remote "$CATPPUCCIN_FLAVOR"
fi
```

Gating on `SSH_CONNECTION` stops a stray local export from silently re-theming
the whole desktop; gating on a real difference makes every login after the first
cost one `cat`. It runs above the oh-my-posh init, which reads the symlink it
re-points.

Four pieces have to line up, and a miss in any one fails silently:

| Where | What |
|-------|------|
| client `ssh/config` | `SendEnv CATPPUCCIN_FLAVOR` under `Host lhome rhome` |
| server `/etc/ssh/sshd_config` | `AcceptEnv CATPPUCCIN_FLAVOR` (section 1) |
| server `zshrc/zshrc.zsh` | the flip above |
| both checkouts | nvim + oh-my-posh prefer the env var, flavor file otherwise |

## Recurring operations

### Troubleshooting
- **Timeout on rhome** → public IP changed. Check: `ssh lhome "curl -s ifconfig.me"`
- **Connection refused** → sshd not running: `systemctl status sshd`
- **Permission denied** → key not in `~/.ssh/authorized_keys` on lhome
- **Remote nvim/prompt is the wrong flavor** → `echo $CATPPUCCIN_FLAVOR` on the far side.
  Empty = sshd dropped it: check `AcceptEnv` (section 1), then `sudo systemctl reload sshd`.
  Set but wrong colors = that checkout predates the env-var support, `git pull` there.
