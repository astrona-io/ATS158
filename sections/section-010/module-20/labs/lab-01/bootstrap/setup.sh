#!/usr/bin/env bash
# Runs inside the lab VM from /opt/astrona-lab, as the astrona user.
# Builds the starting state of the lab.
set -euo pipefail
lab="ats-158-lab-010-02-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/nat-158-010-02-01
# Every VM runs this file; /etc/astrona-lab-vm names the VM. The image turns
# IPv4 forwarding on (/etc/sysctl.d/99-kubernetes.conf), so the lab turns it
# off on every VM. scout keeps its default route through the first network
# card, so replies to bridge only find their way back through NAT on relay.
sudo sysctl -qw net.ipv4.ip_forward=0
vm="$(cat /etc/astrona-lab-vm)"
# The empty workspace folder where the learner starts.
new_workspace "$workspace"
case "$vm" in
  relay) want='10.10.2.1/24 10.20.2.1/24' ;;
  scout) want='10.20.2.10/24 10.30.2.10/24' ;;
  bridge) want='10.10.2.10/24 10.30.2.20/24' ;;
esac
# Fail the start when the VM does not have its lab addresses within a minute.
for address in $want; do
  for attempt in $(seq 1 30); do
    ip -4 -br addr | grep -q " ${address//./\\.}" && break
    [[ $attempt -lt 30 ]] || { printf 'Missing the lab address %s\n' "$address" >&2; exit 1; }
    sleep 2
  done
done
if [[ "$vm" == scout ]]; then
  # scout-web: python3 -m http.server (Python 3.12.3, preinstalled) on
  # 10.20.2.10:80. It logs one line per request to /var/log/scout-web.log.
  printf 'scout telemetry: online\n' | root_file /srv/scout-web/index.html
  root_file /etc/systemd/system/scout-web.service <<'UNIT'
[Unit]
Description=scout-web, the inner web server of the lab
After=network-online.target
Wants=network-online.target

[Service]
DynamicUser=yes
AmbientCapabilities=CAP_NET_BIND_SERVICE
ExecStart=/usr/bin/python3 -m http.server 80 --bind 10.20.2.10 --directory /srv/scout-web
StandardError=append:/var/log/scout-web.log
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
UNIT
  sudo systemctl daemon-reload
  sudo systemctl enable --quiet scout-web
  sudo systemctl restart scout-web
  for attempt in $(seq 1 30); do
    [[ "$(curl -fsS -m 2 http://10.20.2.10/ 2>/dev/null)" == "scout telemetry: online" ]] && exit 0
    sleep 1
  done
  printf 'scout-web did not start\n' >&2
  exit 1
fi
