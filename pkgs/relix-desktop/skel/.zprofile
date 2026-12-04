# Start MangoWC when logging in on the first virtual terminal.
if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ] && command -v mango >/dev/null; then
  mkdir -p "$HOME/.local/state"
  mango >"$HOME/.local/state/mango.log" 2>&1
fi
