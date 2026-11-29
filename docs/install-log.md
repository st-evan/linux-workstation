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
