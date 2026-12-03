#!/bin/sh

# Fresh-install bootstrap. Run from a normal user account:
#   sudo apt install git && git clone <repo> ~/linux-workstation
#   cd ~/linux-workstation && ./bootstrap.sh

set -eu

# Track the current provisioning stage for error reporting.
stage="Initialization"

# Report failures and interruptions on exit.
on_exit() {
    case "$1" in
        0) ;;
        130)
            printf '\nBootstrap cancelled during: %s\n' "$stage" >&2
            ;;
        143)
            printf '\nBootstrap terminated during: %s\n' "$stage" >&2
            ;;
        *)
            printf '\nBootstrap failed during: %s (exit code: %s)\n' \
                "$stage" "$1" >&2
            ;;
    esac
}

trap 'on_exit "$?"' 0
trap 'exit 130' INT
trap 'exit 143' TERM

# Work from the repository root.
cd "$(dirname "$0")"

# Install provisioning dependencies.
stage="Installing dependencies"
printf '\n%s...\n' "$stage"

sudo apt-get update
sudo apt-get install -y ansible-core stow tmux

# Back up existing Bash configuration files to avoid Stow conflicts.
stage="Backing up Bash configuration"
printf '\n%s...\n' "$stage"

for f in .bashrc .bash_profile; do
    if [ -e "$HOME/$f" ] && [ ! -L "$HOME/$f" ]; then
        mv "$HOME/$f" "$HOME/$f.orig"
    fi
done

cd ansible

# Provision system-wide packages, services and settings.
stage="System provisioning"
printf '\n%s...\n' "$stage"

sudo ansible-playbook site.yml

# Deploy user-level configuration files.
stage="Deploying dotfiles"
printf '\n%s...\n' "$stage"

ansible-playbook dotfiles.yml

# Not certain if this works with sudo-rs. sudo reboot will prompt by itself if creds expired anyway.
# Refresh sudo credentials before the reboot countdown.
#stage="Preparing reboot"
#sudo -v

# Allow the user to cancel the automatic reboot.
stage="Reboot countdown"
printf '\nBootstrap completed successfully.\n'
printf 'Rebooting in 10 seconds. Press Ctrl+C to cancel.\n\n'

for remaining in 10 9 8 7 6 5 4 3 2 1; do
    printf '\rRebooting in %2d seconds...' "$remaining"
    sleep 1
done

# Reboot only after successful provisioning.
stage="Rebooting"
printf '\nRebooting now.\n'
sudo reboot
