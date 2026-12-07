# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples

# If not running interactively, don't do anything
case $- in
    *i*) ;;
      *) return;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=10000
HISTFILESIZE=5000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
    debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
    xterm-color|*-256color) color_prompt=yes;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
#force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
    if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
	# We have color support; assume it's compliant with Ecma-48
	# (ISO/IEC-6429). (Lack of such support is extremely rare, and such
	# a case would tend to support setf rather than setaf.)
	color_prompt=yes
    else
	color_prompt=
    fi
fi

if [ "$color_prompt" = yes ]; then
    PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
    PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm*|rxvt*)
    PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
    ;;
*)
    ;;
esac

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
    test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    alias ls='ls --color=auto'
    #alias dir='dir --color=auto'
    #alias vdir='vdir --color=auto'

    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
fi

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
    . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

. "$HOME/.local/bin/env"
. "$HOME/.cargo/env"

#
##
### BEYOND HERE LAYS MY CUSTOM CONFIGURATIONS
##
#

# Existing tmux shells retain their original environment variables even
# when Sway restarts or tmux receives updated variables from Foot.
# This can prevent graphical applications and swaymsg commands from working.
#
# Refresh only the graphical variables before each Bash prompt,
# preserving pane-specific settings such as PATH and virtual environments.
# Query tmux once per prompt instead of once for each variable.

if [ -n "$TMUX" ]; then

    sync_tmux_env() {
        local entry

        # Retrieve the session environment in a single tmux invocation.
        while IFS= read -r entry; do

            case "$entry" in

                # Export the current values of graphical variables.
                WAYLAND_DISPLAY=*|SWAYSOCK=*|XDG_CURRENT_DESKTOP=*|XDG_SESSION_TYPE=*)
                    export "$entry"
                    ;;

                # Remove variables that tmux has marked for removal.
                -WAYLAND_DISPLAY|-SWAYSOCK|-XDG_CURRENT_DESKTOP|-XDG_SESSION_TYPE)
                    unset "${entry#-}"
                    ;;

            esac

        done < <(tmux show-environment 2>/dev/null)
    }

    # Synchronize before displaying each Bash prompt.
    PROMPT_COMMAND+=(sync_tmux_env)

fi


# Display a welcome message identifying the current workspace, its
# intended role, and how to access the workstation documentation.
# Inside tmux, display the message only once per session rather than
# repeating it every time a new window or pane is created.
# Outside tmux, display instructions appropriate to the virtual console.

# Only display welcome messages in interactive Bash shells.
if [[ $- == *i* ]]; then

    # Determine whether the current shell is running inside tmux.
    if [ -n "$TMUX" ]; then

        # Check whether this tmux session has already displayed its
        # welcome message. @welcomed is a custom tmux session option.
        # -q suppresses errors if the option does not exist.
        # -v returns only the option's value.
        if [ -z "$(tmux show-options -qv @welcomed)" ]; then

            # Mark this session as welcomed so subsequent windows
            # and panes do not repeat the message.
            tmux set-option @welcomed 1

            # Retrieve the session name associated with the current pane.
            s=$(tmux display-message -p -t "$TMUX_PANE" '#S')

            # Display the session name and session navigation shortcut.
            printf '\nSession: %s   (Ctrl+B s browses sessions)\n' "$s"

            # Explain the intended role of the current tmux session.
            # main is the terminal workspace normally accessed from tty1.
            # graphical is the workspace normally accessed from Foot in Sway.
            # Any other session is treated as a custom workspace.
            case "$s" in
                main)      printf 'Terminal workspace. Graphical: tty2.\n' ;;
                graphical) printf 'Graphical workspace (Sway on tty2).\n' ;;
                *)         printf 'Custom tmux workspace.\n' ;;
            esac

            # Remind the user how to access workstation documentation.
            printf '#>> lost or confused? Type: help-me\n\n'
        fi
    else

        # Outside tmux, identify the current terminal device and display
        # instructions based on its assigned role.
        #
        # tty1: primary terminal workspace; provide the tmux attach command.
        # tty2: reserved for automatic Sway startup in .bash_profile.
        # tty3+: ordinary consoles for help, administration and recovery.
        case "$(tty)" in
            /dev/tty1) printf '\nTerminal console. Attach: tmux attach -t main\n' ;;
            /dev/tty2) printf '\nYou should not be seeing this. Sway should run automatically. Was ~/.bash_profile modified? Type: sway\n';;
            /dev/tty[3-9]|/dev/tty[1-9][0-9]) printf '\nFree console (tty3+). Docs: help\n' ;;
        esac

        # Make documentation discoverable regardless of terminal device.
        printf '#>> lost or confused? Type: help-me\n\n'
    fi
fi

# Phone mounting functions for on-demand MTP access.
#
# Dependencies: go-mtpfs, fusermount, mountpoint, nohup
# Mount location: ~/mnt/phone
# Diagnostic log: ~/.cache/go-mtpfs.log

# Mount the phone and display its available storage.
phone-mount() {
    local dir="$HOME/mnt/phone"
    local log="$HOME/.cache/go-mtpfs.log"
    local pid i

    # Create the mount point and log directory if needed.
    mkdir -p "$dir" "$HOME/.cache" || return 1

    # Avoid mounting over an existing mount.
    if mountpoint -q "$dir"; then
        echo "Already mounted."
        ls "$dir"
        return
    fi

    # Start go-mtpfs in the background.
    # Protect it against terminal hangups, disconnect stdin,
    # and redirect standard output and errors to the log.
    nohup go-mtpfs "$dir" >"$log" 2>&1 </dev/null &

    # Record the background process ID for failure handling.
    pid=$!

    # Allow up to 10 seconds for the phone to mount.
    # Check once per second, exiting early on success
    # or if the mounting process terminates.
    for i in $(seq 1 10); do
        sleep 1

        if mountpoint -q "$dir"; then
            echo "Phone mounted at $dir"
            ls "$dir"
            return
        fi

        # Check whether go-mtpfs is still running.
        # Signal 0 checks process existence without killing it.
        kill -0 "$pid" 2>/dev/null || break
    done

    # Terminate the mounting process if it is still running.
    # Prevent abandoned processes from interfering with retries.
    kill "$pid" 2>/dev/null

    echo "Mount failed or timed out."
    echo "Unlock your phone and select File transfer."
    echo "Log: $log"
    return 1
}


# Unmount the phone normally before disconnecting the cable.
phone-umount() {
    local dir="$HOME/mnt/phone"

    # Nothing needs to be done if it is not mounted.
    if ! mountpoint -q "$dir"; then
        echo "Phone is not mounted."
        return 0
    fi

    # Perform a normal FUSE unmount.
    # This may fail if files are still open or in use.
    if fusermount -u "$dir"; then
        echo "Phone unmounted."
    else
        echo "Unmount failed. Close any files in use."
        return 1
    fi
}


# Recover from a stale or inaccessible phone mount.
# Use only when normal unmounting fails, particularly
# after accidentally disconnecting the USB cable.
#
# Do not use during active file transfers.
force-phone-unmount() {
    local dir="$HOME/mnt/phone"

    # Perform a lazy FUSE unmount.
    # Detach the mount immediately and defer cleanup
    # until outstanding filesystem references are released.
    if fusermount -uz "$dir"; then
        echo "Phone mount detached."
    else
        echo "Unable to detach phone mount."
        return 1
    fi
}


# Open the workstation documentation using less, a searchable terminal
# pager that allows navigation without flooding the terminal with text.
# Press q to quit, Space to advance a page, and / to search.
alias help-me='less ~/linux-workstation/docs/help.md'

alias desk='cd ~/desk'

alias copy='wl-copy'

alias paste='wl-paste'

