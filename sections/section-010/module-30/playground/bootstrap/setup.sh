#!/usr/bin/env bash
# Runs inside the playground VM as the astrona user (A Firewall For SSH And HTTP). astrona copies
# only this file into the VM, so the helper functions are inlined below.
set -euo pipefail
getent passwd student >/dev/null || { printf 'The VM has no student user\n' >&2; exit 1; }

# Helper functions from scripts/ci/lab-files/vm-helpers.sh.
student_home=/home/student

# Run a command as student, with student's HOME.
as_student() {
  sudo -u student -H "$@"
}

# Write standard input to a file that student owns, creating its folders:
# student_file <path> [mode]
student_file() {
  local path="$1" mode="${2:-0644}"
  as_student mkdir -p "$(dirname "$path")"
  as_student tee "$path" >/dev/null
  as_student chmod "$mode" "$path"
}

# Write standard input to a file that root owns: root_file <path> [mode]
root_file() {
  local path="$1" mode="${2:-0644}"
  sudo mkdir -p "$(dirname "$path")"
  sudo tee "$path" >/dev/null
  sudo chmod "$mode" "$path"
}

# --- The playground -------------------------------------------------------
# The VM itself plays relay. The practice host bridge is a network
# namespace joined to relay by the veth pair lab0 / enp0s2 on
# 192.168.30.0/24, rebuilt at every boot by the oneshot service lab-net.
root_file /usr/local/sbin/lab-net-up 0755 <<'NET'
#!/usr/bin/env bash
set -euo pipefail
ip link del lab0 2>/dev/null || true
ip netns del bridge 2>/dev/null || true
ip netns add bridge
ip -n bridge link set lo up
ip netns exec bridge sysctl -qw net.ipv4.ping_group_range="0 2147483647"
ip link add lab0 type veth peer name lab-b
ip link set lab-b netns bridge
ip -n bridge link set lab-b name enp0s2
ip addr add 192.168.30.10/24 dev lab0
ip link set lab0 up
ip -n bridge addr add 192.168.30.20/24 dev enp0s2
ip -n bridge link set enp0s2 up
NET
root_file /etc/systemd/system/lab-net.service <<'UNIT'
[Unit]
Description=The practice host bridge of the playground
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/lab-net-up

[Install]
WantedBy=multi-user.target
UNIT
# Two example web servers on relay: the website on port 80 and a debug
# console on port 8080, both python3 -m http.server (Python 3.12.3).
web() { # web <name> <port> <text>
  printf '%s\n' "$3" | root_file "/srv/$1/index.html"
  root_file "/etc/systemd/system/$1.service" <<UNIT
[Unit]
Description=$1, an example web server of relay
After=network.target

[Service]
DynamicUser=yes
AmbientCapabilities=CAP_NET_BIND_SERVICE
ExecStart=/usr/bin/python3 -m http.server $2 --directory /srv/$1
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
}
web relay-web 80 'relay web: ready'
web relay-debug 8080 'relay debug console'
# lab-host <host>: a shell as student inside one practice host (network namespace).
root_file /usr/local/bin/lab-host 0755 <<'HELPER'
#!/usr/bin/env bash
# Opens a shell as student on one practice host: lab-host <host>
set -euo pipefail
host="${1:-}"
if [[ -z "$host" || ! -e "/run/netns/$host" ]]; then
  printf 'Usage: lab-host <host>\nHosts: %s\n' "$(ls /run/netns 2>/dev/null | tr '\n' ' ')" >&2
  exit 1
fi
cd /home/student
exec sudo ip netns exec "$host" sudo -u student -H env PS1="student@$host:\\w\\$ " bash --norc
HELPER
sudo systemctl daemon-reload
sudo systemctl enable --quiet lab-net relay-web relay-debug
sudo systemctl restart lab-net relay-web relay-debug
# Fail the start when bridge cannot reach both web servers of relay.
for attempt in $(seq 1 30); do
  if [[ "$(sudo ip netns exec bridge curl -fsS -m 2 http://192.168.30.10/ 2>/dev/null)" == "relay web: ready" &&
        "$(sudo ip netns exec bridge curl -fsS -m 2 http://192.168.30.10:8080/ 2>/dev/null)" == "relay debug console" ]]; then
    exit 0
  fi
  sleep 1
done
printf 'The example web servers did not start\n' >&2
exit 1
