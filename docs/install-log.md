# Install log
## 2026-11-27: Ubuntu Server 26.04 alongside Windows 10
Machine: Thinkpad L570 (20J8), i5-7200U, 8GB, Samsung MZ7TY256 SSD.

Windows prep: `powercfg /h off` (also kills fast startup). Secure Boot on, Bitlocker already decrypted.
Layout before: ESP 100MB, MSR 16MB, C: ~173GiB, 65GiB unallocated, Recovery 530MB.

No USB stick, so the installer ran from a temporary partition on the same disk:
- diskpart: root partition 60400MiB typed Linux filesystem (0FC63DAF-8483-4772-8E79-3D69D8477DE4), then TEMPINST 6144MiB FAT32 as T:.
- ubuntu-26.04-live-server-amd64.iso, SHA256 verified, copied to T: with robocopy (no file >= 4GiB).
- Windows BCD entry chain-loading \EFI\boot\bootx64.efi failed (0xc000007b). Booting "Ubuntu Installer" from the F12 firmware menu worked. BCD entry deleted afterwards; backup at C:\BCD_backup_before_ubuntu.
- Subquity said "block probing did not discover any disks" because the installation media was on the only disk. Fix: add `toram` to the linux line in GRUB (press e).
- Storage: custom layout. New ext4 on sda4 at /, existing ESP sda1 at /boot/efi without format, everything else untouched. Installer created a 4GB /swap.img. OpenSSH was enabled in the installer and was disabled after first boot.

## First boot
- `efibootmgr -n 0000` boots Windows once (verified twice). Ubuntu is first in BootOrder.
- Deleted TEMPINST (`parted /dev/sda rm 5`), then `growpart /dev/sda 4` and `resize2fs /dev/sda4`. Root is 64GiB fstab uses UUIDs, no edit needed.
- Full upgrade; installed tmux git stow ansible-core.
- Added Mozilla and VS Code apt repos (keys in /etc/apt/keyrings; Mozilla pinned at 1000 so Firefox is not Ubuntu's snap stub).
- Package list: manifests/packages-workstation.txt. Baseline unit/timer/package lists: manifests/baseline-*.
- Added /etc/apparmor.d/usr.lib.firefox.firefox (unconfined profile granting `userns`) so Mozilla's .deb Fireox can sandbox under Ubuntu's apparmor_restrict_unprivileged_userns=1. Copy in files/apparmor/.

## 2026-11-28: NetworkManager result
- First attempt left the old netplan wpa_supplicant unit holding wlp3s0, so NM saw it as unavailable. Fix: stop neplan-wpa-wlp30, disable all three sockets, flush the address, restart NM.
- Wi-Fi profiles (home/work Starlink, phone hotspot) created with `nmcli --ask device wifi connect`. Metered is et per profile (`nmcli connection modify <name> connection.metered yes|no`); there is no global default.
- Firefox AppArmor profile verified: about:support shows Content Process Sandbox and User Namespaces true.

## tmux
- dotfiles/tmux/.tmux.conf and dotfiles/.bash_profile, deployed with `stow -t ~ bash tmux` from dotfiles/.
- Auto-attach lives in .bash_profile: login shells, tty1 only, skipped when $TMUX is set. No exec, so detach drops to a plain shell. Sway is launched from tty2, outside tmux.

## 2026-11-29/30: cleanup, Ansible baseline, tmux/Sway workflow
- Purged kdump-tools and open-vm-tools; crashkernel= is gone from /proc/cmdline (it had reserved 512 MB).
- snapd and lxd-installer purged. The simulation proposed removing ubuntu-server/ubuntu-server-minimal. /etc/apt/preferences.d/nosnap.pref blocks snapd reinstalls. Never run `apt autoremove` without checking `apt-get -s autoremove` first.
- Disabled ModemManager, multipathd, open-iscsi, apport and the md* timers; cloud-init disabled via /etc/cloud/cloud-init.disabled. ufw enabled (deny incoming, allow outgoing). Only loopback port 53 listens.
- Boot: ~23 s total (6 s firmware, 6 s loader, 2 s kernel, 2 s initrd, 6 s userspace).
- Ansible: ansible/site.yml (system play) must run as root via `sudo ansible-playbook site.yml`, because `-K` with sudo-rs times out waiting for the become prompt. ansible/dotfiles.yml (Stow) runs as the normal user. Running the system play as root would stow into root's home. Check-mode run is clean; the live run is deferred to a VM test.
- tmux: session `main` on tty1 (auto-attach in .bash_profile), session `graphical` for foot (foot.ini: shell=tmux new-session -A -s graphical). tty2 does `exec sway`; tty3+ stay plain.
- ~/.bashrc moved into the repo (dotfiles/bash). It holds sync_tmux_env (re-imports WAYLAND_DISPLAY, SWAYSOCK, XDG_CURRENT_DESKTOP and XDG_SESSION_TYPE from tmux before each prompt), the welcome banner, and the `help-me` alias for docs/help.md.
- Sway config is stowed from dotfiles/sway. Foot is not autostarted; Super+Enter opens it.
- Power survey: mem_sleep = [deep] (S3); tlp.service enabled; BAT0 exposes charge_control_{start,end}_threshold, so ThinkPad charge thresholds are available.

## 2026-11-30: power management
- Verified: mem_sleep = [deep] (S3), tlp.service enabled, power-profiles-daemon inactive (no conflict). Lid defaults already suspend on close and ignore when docked, so there is no logind override.
- Battery BAT0 (LGC 00NY486): 37020/47520 mWh full vs design = 77.9% health. cycle_count not reported.
- Charge thresholds via TLP (natacpi): start 80, stop 90, in ansible/roles/laptop/files/50-battery.conf (deployed to /etc/tlp.d/50-battery.conf only if BAT0 exposes charge_control_end_threshold). Chosen because the laptop is mostly on AC.

## 2026-12-02: power audit
- TLP defaults verified, no overrides needed: intel_pstate/powersave with EPP balance_power; runtime PM auto on all PCI devices and sda; SATA link policy med_power_with_dipm; HDA audio power_save=1; PCIe ASPM left on BIOS preference (deliberately not forced). No platform profile on this hardware (normal for a 2017 ThinkPad).
- SSD: 0 reallocated sectors, 36 C, 7856 power-on hours, wear indicators ~80 (normalized, counts down from 100).
- powertop deliberately not installed (conflict risk with TLP, read-only value not worth it).

## 2026-12-03: Sway session, fonts, packages, bootstrap
- Power: TLP defaults verified, no overrides: intel_pstate/powersave EPP balance_power; runtime PM auto on PCI devices and sda; SATA link med_power_with_dipm; HDA power_save=1; ASPM left on BIOS preference. No platform profile (normal for a 2017 ThinkPad). SSD: 0 reallocated sectors, ~80% life left (normalized). powertop deliberately not installed (TLP conflict risk). Wi-Fi powersave left at NM default; auto-connect kept.
- Sway: waybar via swaybar_command, mako (bottom-right), swayidle (lock 5 min, screen off 10, suspend 20, lock before sleep), swaylock on $mod+Escape, screenshots via scripts/shot, volume/mic/brightness keys in the Sway config. No gaps; 2 px borders; "Aero Horizon" palette.
- Fonts: Selawik (MIT, licence kept) in dotfiles/fonts; Stow folded ~/.local/share/fonts into the repo. UI font Selawik; icons from fonts-font-awesome, which is really FA 4.7 (family "FontAwesome"), so FA5 codepoints such as f538 do not render, it falls back to FA4 equivalents.
- Wallpaper: single 1920x1080 PNG (2 MB) in dotfiles/wallpaper, tracked as the default.
- Packages: removed mesa-va-drivers (AMD/Nouveau only; Intel uses intel-media-va-driver, vainfo shows iHD); p7zip-full replaced by 7zip; added libnotify-bin, fonts-font-awesome, l3afpad. Remaining manual packages are the installer base set and are not in the manifest.
- Purged: snapd, lxd-installer, kdump-tools, open-vm-tools, apport, open-iscsi, multipath-tools, mdadm, landscape-common, lxd-agent-loader. All are in the baseline purge task (apport lineinfile removed). Kept update-notifier-common, needrestart, unattended-upgrades. Never run apt autoremove without checking `apt-get -s autoremove`.
- bootstrap.sh installs ansible-core/stow/tmux, moves aside .bashrc/.bash_profile, runs site.yml (root) and dotfiles.yml (user), then reboots after a 10 s countdown.
- battery-watch: user service (/etc/systemd/user, enabled globally); warns at 20%, critical at 15%, suspends at 10%; alerts via mako and tmux display-message.

## 2026-12-04: workspace, firewall, VS Code, keys
- ~/desk is the personal workspace. Created by dotfiles.yml with a never-overwritten README; contents are never in the repo. tty1 tmux `main` and foot's `graphical` session start there; alias `desk` cds to it.
- ufw: deny incoming, allow outgoing, managed in the baseline role (command-based; no ufw module in ansible-core).
- VS Code: apt repo file matches the repo copy; debconf code/add-microsoft-repo=false set via Ansible; runs under xdg_shell (native Wayland). Settings in dotfiles/vscode.
- Rust: no global rust-analyzer; VS Code extension used. rustfmt and clippy are not installed (add with rustup if wanted).
- Keys: F1-F3 volume/mute work with Fn held; F8 airplane mode works; F5/F6 brightness not working, under investigation.
- NetworkManager switch (manual, not in Ansible, because the NIC name and the connection drop make it unsafe to automate): wrote /etc/netplan/01-networkmanager.yaml with renderer: NetworkManager, removed the installer netplan files (they hold Wi-Fi passwords), masked systemd-networkd-wait-online, disabled the three networkd sockets and systemd-networkd.service, stopped netplan-wpa-wlp3s0, flushed wlp3s0, restarted NetworkManager, then `nmcli --ask device wifi connect <SSID>`. Metered is set per profile.
- set aliases copy and paste to wl-copy and wl-paste in `~/.bashrc`

## 2026-12-07: brightness, USB, Android, development, maintenance
- Brightness: /sys/class/backlight/intel_backlight/brightness was root:root 644 and brightnessctl ships no udev rule. Added roles/laptop/files/90-backlight.rules (chgrp video, g+w), deployed by Ansible with a udevadm trigger and a video-group task (uses SUDO_USER, works under sudo-rs). F5/F6 now adjust brightness. My earlier "works through logind" claim was wrong.
- Keyboard: F-keys are primary; media functions need Fn. Sway grabs bound XF86 keys, so wev never sees them.
- udiskie: systemd user service (gir1.2-notify-0.7 for notifications), automount on, tray off, ignores internal disks. A foreground instance alongside the service gives AlreadyMounted. A tmux alert via event_hook was tried and abandoned.
- Android (Poco M7, 2717:ff40 in MTP mode): manual phone-mount/phone-umount functions in .bashrc (go-mtpfs at ~/mnt/phone). Unlock and File transfer stay manual by design. udev/systemd automation considered, not built.
- Development: uv 0.13.10, rustc/cargo 1.100.1 (minimal rustup profile) installed with upstream curl|sh installers, tracked in manifests/external-tools.txt. Rootless Podman verified (rootless: true, pasta, subuid/subgid, hello-world). GitHub SSH skipped (VS Code sign-in; push from VS Code). Bluetooth not used, not installed.
- Maintenance: unattended-upgrades Allowed-Origins are Ubuntu only (Firefox and code update via manual apt). fstrim.timer weekly, ran today. SMART PASSED. Swap is a 4 GB /swap.img, 0 B used; zram deferred until real load shows swap use.
- /root verified clean after an accidental sudo run of dotfiles.yml.

## 2026-12-08: foot-tmux, status bar
- foot windows run scripts/foot-tmux: each gets its own grouped tmux session over the shared `graphical` base session, in ~/desk. Windows carry @foot_owner; on close they pass to a foot still viewing them, otherwise are killed. flock serializes launches and cleanup. destroy-unattached stays off, because the wrapper's cleanup does the destroying and the option would reap the base session first.
- tmux: after-new-window hook tags windows created in foot-managed sessions, so unowned windows no longer escape the cleanup.
- Welcome banner removed; replaced by a tmux status bar and a one-line hint on plain consoles.
- help.md: wmenu and window switcher documented.

## 2026-12-09: layout bar, foot reaping, update audit
- Waybar custom/layout module: scripts/ws-layout (swaymsg subscribe + jq on the focused workspace's .representation, JSON, prints only on change).
- foot windows now close when the last tmux window they own is destroyed: tmux window-unlinked hook runs scripts/foot-reap, which takes the foot-tmux flock and detaches managed clients owning no windows. Before this, `exit` in a second foot showed the first foot's window.
- apt: Dec 7 and 8 unattended-upgrades runs skipped by ConditionACPower; Dec 5 failed (network not online, then a download failure). Metered-flag effect unconfirmed. Manual apt upgrade run; reboot required.
- openssh-server purged and added to the purge list.
- help.md: layout keys, stock aliases, scripts, updates wording.

## 2026-12-09: stow config
- dotfiles/stow/.stowrc (linked to ~/.stowrc): --dir=$HOME/linux-workstation/dotfiles, --target=$HOME, --verbose=2, so stow works from any directory and reports every action. `stow` added to the dotfiles.yml package list; Ansible still passes -d/-t explicitly.

## 2026-12-21: credential store, hibernation, housekeeping
- VS Code could not save its GitHub token: no Secret Service provider. Installed gnome-keyring, libpam-gnome-keyring, libsecret-tools (no desktop environment needed).
- /etc/pam.d/login: `auth optional pam_gnome_keyring.so` after common-auth, `session optional pam_gnome_keyring.so auto_start` after common-session (backup login.bak). ~/.vscode/argv.json sets "password-store": "gnome-libsecret".
- First keyring was created by D-Bus activation (Default_keyring), so PAM could not unlock it. Deleted ~/.local/share/keyrings and rebooted; PAM now creates login.keyring. After reboot: Locked=false, default alias = login. Sign-in persisted across a reboot.
- Automatic unlock is a convenience trade-off: any process in the logged-in session can read the unlocked keyring.
- Ansible: PAM lines in baseline (lineinfile), argv.json in dotfiles.yml, packages in the manifest.
- Hibernation: not possible with Secure Boot. Kernel log: "Lockdown: hibernation is restricted"; /sys/power/disk is [disabled]. Decision deferred until after the partition plan.
- Waybar: reload with `swaymsg reload`; SIGUSR2 left the bar dead. FA 4.7 escapes replace all raw glyphs. foot.ini selection-target moved under [main].
- glow installed for help-me; .stowrc added.
