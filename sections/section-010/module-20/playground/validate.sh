#!/usr/bin/env bash
# Checks that the example state is in place. Grades nothing.
set -euo pipefail
test "$(sudo ip netns exec scout curl -fsS -m 2 http://192.168.20.10/)" = "scout telemetry: online"
test "$(sudo ip netns exec bridge curl -fsS -m 2 http://192.168.10.10/)" = "bridge public site"
test "$(sudo ip netns exec relay sysctl -n net.ipv4.ip_forward)" = 1
test -x /usr/local/bin/lab-host
