#!/usr/bin/env bash
# Checks that the example state is in place. Grades nothing.
set -euo pipefail
sudo ip netns exec relay ping -c 1 -W 2 192.168.10.10 >/dev/null
sudo ip netns exec relay ping -c 1 -W 2 192.168.20.10 >/dev/null
test "$(sudo ip netns exec relay sysctl -n net.ipv4.ip_forward)" = 0
test -x /usr/local/bin/lab-host
