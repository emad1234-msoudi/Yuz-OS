#!/bin/sh
# /usr/local/bin/yuz-play-sound.sh
# Play a startup sound in a robust way:
# - supports paplay (PulseAudio), canberra-gtk-play (libcanberra), pw-play (PipeWire), gst-play-1.0, aplay
# - waits a few seconds for session sound socket (best-effort)
# - logs to /var/log/yuz-sound.log
set -euo pipefail

LOG=/var/log/yuz-sound.log
exec >>"$LOG" 2>&1

SOUND="/usr/share/sounds/yuz-os/startup.ogg"
[ -f "$SOUND" ] && echo "YUZ: Found sound: $SOUND" || { echo "YUZ: No startup sound found, exit"; exit 0; }

# wait briefly for user sound server (best-effort)
wait_for_sound() {
  # run for up to 8 seconds
  for i in 1 2 3 4 5 6 7 8; do
    # PulseAudio socket typical location for per-user: /run/user/UID/pulse/native
    if [ -S "/run/user/$(id -u)/pulse/native" ] || [ -S "/run/user/$(id -u)/pulse-socket" ]; then
      echo "YUZ: pulse socket found"
      return 0
    fi
    # PipeWire socket check (best-effort)
    if [ -S "/run/user/$(id -u)/pipewire-0" ] || [ -S "/run/user/$(id -u)/pipewire-1" ]; then
      echo "YUZ: pipewire socket found"
      return 0
    fi
    # if paplay or pw-play present consider ready
    if command -v paplay >/dev/null 2>&1 || command -v pw-play >/dev/null 2>&1; then
      return 0
    fi
    sleep 1
  done
  echo "YUZ: sound server not detected after wait, still attempting playback"
  return 1
}

wait_for_sound || true

# Try players in order of reliability for desktop sessions
if command -v paplay >/dev/null 2>&1; then
  echo "YUZ: Using paplay"
  paplay "$SOUND" || true
elif command -v canberra-gtk-play >/dev/null 2>&1; then
  echo "YUZ: Using canberra-gtk-play"
  canberra-gtk-play --file="$SOUND" || true
elif command -v pw-play >/dev/null 2>&1; then
  echo "YUZ: Using pw-play"
  pw-play "$SOUND" || true
elif command -v gst-play-1.0 >/dev/null 2>&1; then
  echo "YUZ: Using gst-play-1.0"
  gst-play-1.0 --quiet "$SOUND" || true
elif command -v aplay >/dev/null 2>&1; then
  echo "YUZ: Using aplay (wav only?)"
  aplay "$SOUND" || true
else
  echo "YUZ: No playback command found (paplay/pw-play/canberra/gst-play/aplay)."
fi

exit 0
