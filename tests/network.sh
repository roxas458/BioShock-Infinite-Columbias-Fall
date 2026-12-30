#!/usr/bin/env bash
set -euo pipefail
case "${1:-reconnect}" in
  reconnect) scene=network; deadline=65 ;;
  full) scene=evacuation; deadline=210 ;;
  *) echo "Usage: bash tests/network.sh [reconnect|full]" >&2; exit 2 ;;
esac
logs=$(mktemp -d)
echo "Running $scene with logs in $logs"
peers=()
start_peer() {
  local seat=$1
  XDG_DATA_HOME="$logs/$seat" timeout "$deadline" godot --headless --path . "tests/$scene.tscn" -- "$seat" > "$logs/peer$seat.log" 2>&1 &
  peers+=("$!")
}
touch "$logs/peer0.log"
start_peer 0
for attempt in {1..300}; do
  if grep -q 'HOST LISTENING' "$logs/peer0.log"; then break; fi
  if ! kill -0 "${peers[0]}" 2>/dev/null; then cat "$logs/peer0.log"; exit 1; fi
  sleep 0.1
done
for seat in 1 2 3; do start_peer "$seat"; done
result=0
for pid in "${peers[@]}"; do wait "$pid" || result=1; done
for log in "$logs"/*.log; do
  cat "$log"
  grep -q "NETWORK PASS" "$log" || result=1
  if grep -q "ERROR:" "$log"; then result=1; fi
done
exit "$result"
