#!/bin/bash
export XDG_RUNTIME_DIR=/tmp/runtime
mkdir -p "$XDG_RUNTIME_DIR" && chmod 700 "$XDG_RUNTIME_DIR"
export DISPLAY=:99
rm -f /tmp/.X99-lock
Xvfb :99 -screen 0 1280x720x24 &
sleep 1
fluxbox &
x11vnc -display :99 -forever -shared -passwd "$VNC_PASSWORD" -rfbport 5900 &

cat > /tmp/run.sh <<'INNER'
start_discord() {
  pkill -x Discord 2>/dev/null
  sleep 2
  rm -f /root/.config/discord/Singleton* "$XDG_RUNTIME_DIR"/discord-ipc-*
  discord --no-sandbox --disable-gpu --disable-dev-shm-usage &
}
healthy() {
  python3 -c 'import os,socket; s=socket.socket(socket.AF_UNIX); s.connect(os.environ["XDG_RUNTIME_DIR"]+"/discord-ipc-0")' 2>/dev/null
}
python3 -u /app/rpc.py &
start_discord
sleep 90
bad=0
while true; do
  sleep 20
  if healthy; then bad=0; else bad=$((bad+1)); fi
  if [ "$bad" -ge 3 ]; then
    echo "Discord not responding, restarting it"
    start_discord
    bad=0
    sleep 90
  fi
done
INNER

exec dbus-run-session -- bash /tmp/run.sh
