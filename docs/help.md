# System Help

This document is rendered using Glow, a terminal Markdown reader.

| Key | Action |
|---|---|
| ↑ / ↓ | Scroll one line |
| Page Up / Page Down | Scroll one page |
| Home / End | Jump to beginning or end |
| q | Exit |

NOTE: If you see raw Markdown instead of formatting, Glow isn't installed. Press q to exit.
---

# Workstation help

Ubuntu Server, terminal first. Sway (Wayland) launched manually in tty2.
Everything here is rebuilt from the repo `~/linux-workstation`.
Open this file with: `help-me`

## The three consoles
| Console | What happens at login |
|---|---|
| tty1 (Ctrl+Alt+F1) | Attaches to tmux session `main`, starting in ~/desk |
| tty2 (Ctrl+Alt+F2) | Auto-starts Sway. `swaymsg exit` returns to the login prompt |
| tty3+ | Plain shell, for repair and experiments |

tmux sessions may not  survive Sway exiting and do not survive a reboot.
Detaching (`Ctrl-b d`) on tty1 leaves you in a plain shell.

## Where things live
- `~` is the account: dotfiles, config, caches. You shouldn't keep work here.
- `~/desk` is the workspace (Windows Desktop/Documents): code, notes, archive. These should never be added to repo. Alias: `desk`.
- `~/linux-workstation` is the repo: ansible/, dotfiles/, manifests/, docs/.
- Dotfiles in the repo are symlinked into `~` by Stow. Editing `~/.bashrc` edits the repo file.

## tmux (prefix Ctrl-b)
`c` new window | `|` split side by side | `-` split stacked | `s` session list
`d` detach | `[` scroll/copy mode (vi keys, `q` quits) | `z` zoom pane | `r` reload config
Mouse is on. Each foot window is its own view of session `graphical`; windows are shared, current window is not.

## Sway (Super = Windows key)
| Keys | Action |
|---|---|
| Super+Enter | Terminal (foot, attaches to tmux `graphical`) |
| Super+d | Program launcher (wmenu) |
| Super+Tab | Window switcher (all workspaces) |
| Super+Escape | Lock screen |
| Super+1..9 | Workspace; Super+Shift+1..9 sends the window there |
| Super+arrows or h/j/k/l | Move focus; add Shift to move the window |
| Super+Shift+q | Close window |
| Super+f | Fullscreen |
| Super+Shift+space | Toggle floating |
| Super+Shift+c | Reload config |
| Print / Shift+Print | Screenshot of a region / whole screen (to ~/Pictures/Screenshots and clipboard) |
| Fn+F1/F2/F3, F5/F6 | Mute, volume down/up; brightness (F-row needs Fn on this laptop) |

Idle: lock at 5 min, screen off at 10, suspend at 20. Closing the lid suspends.
Leave Sway from a terminal with `swaymsg exit`.
Reload the config and restart the bar with `swaymsg reload`. Do not use `pkill -SIGUSR2 waybar`; it could leave the bar dead.

## Launching programs
- **Super+d** opens wmenu, a bar at the top of the screen. Type part of a name, Enter runs it, Esc cancels. It lists every executable on PATH, so graphical apps (firefox, code, vlc) and terminal tools both appear.
- **Super+Tab** opens the same bar listing every open window on every workspace; pick one to jump to it (script: winswitch, depends on jq).
- Every foot window, whether from Super+Enter or wmenu, goes through foot-tmux. Super+Shift+Return opens foot with plain bash if that wrapper is ever broken.
- There is no file manager and no icon launcher.

## Arranging windows (Sway layout)
| Keys | Action |
|---|---|
| Super+b / Super+v | Next window opens beside (horizontal) / below (vertical) the focused one |
| Super+e | Toggle between the two split directions |
| Super+s / Super+w | Stacking / tabbed layout for the focused container |
| Super+a | Focus the parent container (to move or resize a whole group) |
| Super+r | Resize mode (arrows or h/j/k/l; Enter or Esc leaves) |
| Super+space | Switch focus between tiled and floating windows |
| Super+Shift+minus / Super+minus | Send window to scratchpad / show-hide it |
| Super+0 / Super+Shift+0 | Workspace 10 / send window there |
The bar shows the focused workspace's container tree. A letter marks each container's layout (H horizontal, V vertical, S stacked, T tabbed), with the apps inside the brackets.
Super+Shift+e opens an exit prompt that needs a mouse click; `swaymsg exit` from a terminal is simpler.

## Aliases and helpers
| Command | What it does |
|---|---|
| `desk` | cd ~/desk |
| `copy` / `paste` | wl-copy / wl-paste (Wayland clipboard) |
| `help-me` | Open this file |
| `phone-mount` | Mount an Android phone at ~/mnt/phone (unlock it and choose File transfer first) |
| `phone-umount` | Unmount it before unplugging |
| `force-phone-unmount` | Lazy unmount after pulling the cable early |
| `ll`, `la`, `l` | Ubuntu's default `ls` shortcuts (long list, all files, compact) |
| `cls` | Aliases the `clear` command |
| `alert` | Pops a notification when a long command finishes: `sleep 5; alert` |
| `upgrade-system` | runs `sudo apt update && sudo apt upgrade' |
| `shot`, `winswitch`, `foot-tmux`, `foot-reap`, `ws-layout`, `battery-watch` | Scripts in ~/.local/bin (see dotfiles/scripts) |

## Hardware behaviour
- **Network:** NetworkManager. `nmcli device wifi list`, `nmcli --ask device wifi connect <SSID>`, `nmcli connection show`. Known networks auto-connect. Metered is per profile: `nmcli connection modify <name> connection.metered yes|no`. Metered connections skip unattended upgrades.
- **Battery:** TLP holds charge between 80% and 90% (ThinkPad thresholds). Alerts at 20% and 15%; suspends at 10% (battery-watch service; shows in mako and as a tmux message).
- **USB drives:** udiskie mounts them automatically under /run/media/<user>/<LABEL>. Eject: `udisksctl unmount -b /dev/sdX1 && udisksctl power-off -b /dev/sdX`. Internal disks (Windows) are never auto-mounted.
- **Phone:** manual by design (see helpers).
- **Brightness / volume:** brightnessctl and wpctl. Audio is PipeWire.
- **External monitor (untested):** Sway extends to a plugged-in output automatically. List outputs with `swaymsg -t get_outputs`. Set one with `swaymsg output <NAME> mode 1920x1080@60Hz position 1920 0`. To make it permanent, put the same `output` line in the Sway config. Internal screen is eDP-1.
- **Credentials:** gnome-keyring (Secret Service) is unlocked by your login password through PAM, so apps like VS Code can save sign-ins. `secret-tool` is the terminal client. Locking Sway or tmux does not lock the keyring. If you change your Linux password with `passwd`, the keyring follows. If it ever stops unlocking, delete `~/.local/share/keyrings` and log in again (saved sign-ins are lost).

## Switching networking to NetworkManager (manual, once)
Ubuntu Server's installer configures netplan with systemd-networkd. This setup uses NetworkManager. Do this at the physical console, not over SSH, because the connection drops. Tested on ThinkPad L570, Ubuntu Server 26.04; interface names may differ elsewhere.
1. NetworkManager is installed by the system playbook. Note your interface names: `ip -br link`.
2. Back up and clear the installer's netplan files. They contain Wi-Fi passwords, so never commit them:
   `sudo mkdir -p /root/netplan-backup && sudo cp -a /etc/netplan/*.yaml /root/netplan-backup/ && sudo rm /etc/netplan/*.yaml`
3. `sudo nano /etc/netplan/01-networkmanager.yaml`:
   ```
   network:
     version: 2
     renderer: NetworkManager
     ethernets:
       YOUR-ETHERNET-NAME:
         dhcp4: true
         optional: true
   ```
   Then `sudo chmod 600 /etc/netplan/01-networkmanager.yaml`.
4. Hand over:
   ```
   sudo systemctl mask systemd-networkd-wait-online.service
   sudo systemctl disable --now systemd-networkd.service systemd-networkd.socket systemd-networkd-resolve-hook.socket systemd-networkd-varlink.socket
   sudo systemctl stop 'netplan-wpa-*.service'
   sudo netplan apply
   sudo systemctl enable --now NetworkManager
   sudo systemctl restart NetworkManager
   ```
5. `nmcli device` should show Wi-Fi as `disconnected`, not `unmanaged`/`unavailable`. Then `nmcli --ask device wifi connect "SSID"` and `ping -c2 ubuntu.com`.
6. Delete `/root/netplan-backup` once it works (it holds plaintext passwords). If it fails, copy the backup files back into `/etc/netplan/`, remove `01-networkmanager.yaml`, run `sudo netplan apply` and `sudo systemctl enable --now systemd-networkd`.

## Updates and packages
- Security updates install themselves (unattended-upgrades) only while the laptop is on AC power, and Ubuntu's config skips metered connections. No auto-reboots. Login shows pending updates and "reboot required".
- Firefox and VS Code come from their own apt repos and update only when you run `sudo apt update && sudo apt upgrade`.
- snapd, cloud-init, apport and similar are removed or disabled. You shouldn't run `apt autoremove` without checking `apt-get -s autoremove` first.
- uv and Rust come from upstream installers (manifests/external-tools.txt): `uv self update`, `rustup update`.
- Rootless Podman: always use full image names, for example `docker.io/library/hello-world`.

## Not set up on purpose
An SSH server, Bluetooth, zram (swap is a 4 GB file; revisit if swap use grows), GitHub SSH key (VS Code handles sign-in), a file manager, a display manager, snaps. hibernation (Secure Boot lockdown disables it but working on it).

## Changing and rebuilding
- Change a setting: edit the file in the repo, then `sudo ansible-playbook site.yml` (system) and `ansible-playbook dotfiles.yml` (user). Do NOT run the dotfiles.yml playbook with sudo.
- Packages: add the name to manifests/packages-workstation.txt, then run the system playbook.
- Fresh install: install Ubuntu Server, connect to the network, `sudo apt install git`, clone the repo, run `./bootstrap.sh`. The NetworkManager switch is a manual step (see docs/install-log.md). Restore ~/desk and credentials separately.
- stow -n -R <package> previews a dotfile change from any directory; drop -n to apply it.

## When something breaks
1. tty3+ (Ctrl+Alt+F3) is always a clean shell. You can switch to those and diagnose from there.
2. `systemctl --failed`, then `journalctl -b -p warning --no-pager | tail`.
3. Sway won't start: tty1 still works. Fix the config in the repo, or boot with the config stowed away.
4. Windows: press F12 at boot and pick Windows Boot Manager.
5. Dual boot: to boot Windows once, find its number with `sudo efibootmgr` (the "Windows Boot Manager" line, e.g. Boot0000), then `sudo efibootmgr -n 0000 && sudo reboot` using that number. The next reboot returns to the default. The firmware boot menu (F12 on ThinkPads) also works.

