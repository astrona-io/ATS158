#!/usr/bin/env bash
# Runs inside the lab VM from /opt/astrona-lab, as the astrona user.
# Builds the starting state of the lab.
set -euo pipefail
lab="ats-158-lab-010-03-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/firewall-158-010-03-01
# Every VM runs this file; /etc/astrona-lab-vm names the VM.
vm="$(cat /etc/astrona-lab-vm)"
# The empty workspace folder where the learner starts.
new_workspace "$workspace"
case "$vm" in
  relay) want='10.10.3.10/24' ;;
  bridge) want='10.10.3.20/24' ;;
esac
# Fail the start when the VM does not have its lab address within a minute.
for address in $want; do
  for attempt in $(seq 1 30); do
    ip -4 -br addr | grep -q " ${address//./\\.}" && break
    [[ $attempt -lt 30 ]] || { printf 'Missing the lab address %s\n' "$address" >&2; exit 1; }
    sleep 2
  done
done
if [[ "$vm" == relay ]]; then
  # No firewall at the start: ufw off and off at boot, nftables.service off.
  sudo ufw --force disable >/dev/null
  sudo systemctl disable --quiet nftables 2>/dev/null || true
  # Two example web servers, python3 -m http.server (Python 3.12.3,
  # preinstalled): the website on port 80 and a debug console on port 8080.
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
  sudo systemctl daemon-reload
  sudo systemctl enable --quiet relay-web relay-debug
  sudo systemctl restart relay-web relay-debug
  for attempt in $(seq 1 30); do
    if [[ "$(curl -fsS -m 2 http://10.10.3.10/ 2>/dev/null)" == "relay web: ready" &&
          "$(curl -fsS -m 2 http://10.10.3.10:8080/ 2>/dev/null)" == "relay debug console" ]]; then
      exit 0
    fi
    sleep 1
  done
  printf 'The example web servers did not start\n' >&2
  exit 1
fi
