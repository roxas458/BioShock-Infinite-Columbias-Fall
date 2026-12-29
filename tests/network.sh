#!/usr/bin/env bash
set -euo pipefail
logs=$(mktemp -d)
peers=()
start_peer() {
  local seat=$1
  XDG_DATA_HOME="$logs/$seat" timeout 65 godot --headless --path . tests/network.tscn -- "$seat" > "$logs/peer$seat.log" 2>&1 &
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
