# Login shell: load Ubuntu's default (.profile -> .bashrc), then auto-attach tmux on tty1 only
[ -f "$HOME/.profile" ] && . "$HOME/.profile"

# Check whether the current shell is interactive.
case $- in
  *i*)
    # AutoStart or attach to tmux only if current shell not already running in tmux, terminal is tty1, and tmux is installed
    if [ -z "$TMUX" ] && [ "$(tty)" = /dev/tty1 ] && command -v tmux >/dev/null 2>&1; then
   
    #Attach to the session named "main", or create it if it does not exist.
    tmux new-session -A -s main
    fi
    ;;
esac
