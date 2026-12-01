#!/usr/bin/env bash
# Runs inside the playground VM as the astrona user (NAT On A Linux Router). astrona copies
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
# Three practice hosts (bridge, relay, scout), each a network namespace,
# rebuilt at every boot by the oneshot service lab-net. relay forwards;
# scout uses relay as its default gateway; bridge has no route to scout.
root_file /usr/local/sbin/lab-net-up 0755 <<'NET'
#!/usr/bin/env bash
set -euo pipefail
for host in bridge relay scout; do
  ip netns del "$host" 2>/dev/null || true
  ip netns add "$host"
  ip -n "$host" link set lo up
  ip netns exec "$host" sysctl -qw net.ipv4.ping_group_range="0 2147483647"
done
connect() { # connect <host> <nic> <address> <host> <nic> <address>
  ip link add lab-a type veth peer name lab-b
  ip link set lab-a netns "$1"; ip -n "$1" link set lab-a name "$2"
  ip link set lab-b netns "$4"; ip -n "$4" link set lab-b name "$5"
  ip -n "$1" addr add "$3" dev "$2"; ip -n "$1" link set "$2" up
  ip -n "$4" addr add "$6" dev "$5"; ip -n "$4" link set "$5" up
}
connect bridge enp0s2 192.168.10.10/24 relay enp0s2 192.168.10.1/24
connect relay enp0s3 192.168.20.1/24 scout enp0s2 192.168.20.10/24
ip -n scout route add default via 192.168.20.1
ip netns exec relay sysctl -qw net.ipv4.ip_forward=1
NET
root_file /etc/systemd/system/lab-net.service <<'UNIT'
[Unit]
Description=The practice hosts bridge, relay and scout of the playground
After=network.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/lab-net-up

[Install]
WantedBy=multi-user.target
UNIT
# One example web server per outer host, on port 80 inside its namespace.
# python3 -m http.server (Python 3.12.3, preinstalled) logs one line per
# request to standard error, which goes to /var/log/<name>.log.
web() { # web <name> <host> <text>
  printf '%s\n' "$3" | root_file "/srv/$1/index.html"
  root_file "/etc/systemd/system/$1.service" <<UNIT
[Unit]
Description=$1, the example web server of $2
Requires=lab-net.service
After=lab-net.service

[Service]
NetworkNamespacePath=/run/netns/$2
DynamicUser=yes
AmbientCapabilities=CAP_NET_BIND_SERVICE
ExecStart=/usr/bin/python3 -m http.server 80 --directory /srv/$1
StandardError=append:/var/log/$1.log
Restart=always

[Install]
WantedBy=multi-user.target
UNIT
}
web scout-web scout 'scout telemetry: online'
web bridge-web bridge 'bridge public site'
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
sudo systemctl enable --quiet lab-net scout-web bridge-web
sudo systemctl restart lab-net
sudo systemctl restart scout-web bridge-web
# Fail the start when the web servers do not answer as the module pages show.
for attempt in $(seq 1 30); do
  if [[ "$(sudo ip netns exec scout curl -fsS -m 2 http://192.168.20.10/ 2>/dev/null)" == "scout telemetry: online" &&
        "$(sudo ip netns exec bridge curl -fsS -m 2 http://192.168.10.10/ 2>/dev/null)" == "bridge public site" ]]; then
    exit 0
  fi
  sleep 1
done
printf 'The example web servers did not start\n' >&2
exit 1
