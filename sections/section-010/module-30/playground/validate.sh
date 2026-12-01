#!/usr/bin/env bash
# Checks that the example state is in place. Grades nothing.
set -euo pipefail
test "$(sudo ip netns exec bridge curl -fsS -m 2 http://192.168.30.10/)" = "relay web: ready"
test "$(curl -fsS -m 2 http://127.0.0.1:8080/)" = "relay debug console"
test -x /usr/local/bin/lab-host
