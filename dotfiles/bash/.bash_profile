# Login shell: load Ubuntu's default (.profile -> .bashrc), then auto-attach tmux on tty1 only
[ -f "$HOME/.profile" ] && . "$HOME/.profile"

# Check whether the current shell is interactive.
case $- in
  *i*)
    # Determine which terminal the user is logged into
    case "$(tty)" in

      # First virtual console: terminal-based workspace
      /dev/tty1)
        # Check that we are outsde tmux and tmux is installed
        if [ -z "$TMUX" ] && command -v tmux >/dev/null 2>&1; then
   
          # Attach to the session named "main", or create it if it does not exist.
          tmux new-session -A -s main -c "$HOME/desk"
        fi
        ;;

      # Second virtual console: graphical workspace
      /dev/tty2)
        # Check that no Wayland display is active in this env and sway is installed
        if [ -z "$WAYLAND_DISPLAY" ] && command -v sway >/dev/null 2>&1; then

          # Identify the desktop env and session type to applications launched from Sway
          export XDG_CURRENT_DESKTOP=sway XDG_SESSION_TYPE=wayland
          exec sway
        fi
        ;;
    esac
    ;;
esac
