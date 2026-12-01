#!/usr/bin/env bash
# Runs inside the lab VM from /opt/astrona-lab, as the astrona user.
# Builds the starting state of the lab.
set -euo pipefail
lab="ats-158-lab-010-01-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/routes-158-010-01-01
# Every VM runs this file; /etc/astrona-lab-vm names the VM. The image turns
# IPv4 forwarding on (/etc/sysctl.d/99-kubernetes.conf), so the lab turns it
# off on every VM. No VM has a route to the far network.
sudo sysctl -qw net.ipv4.ip_forward=0
# The empty workspace folder where the learner starts.
new_workspace "$workspace"
# Fail the start when the VM does not have its lab addresses within a minute.
case "$(cat /etc/astrona-lab-vm)" in
  scout) want='10.10.1.10/24 10.30.1.10/24' ;;
  relay) want='10.10.1.1/24 10.20.1.1/24' ;;
  bridge) want='10.20.1.10/24 10.30.1.20/24' ;;
esac
for address in $want; do
  for attempt in $(seq 1 30); do
    ip -4 -br addr | grep -q " ${address//./\\.}" && break
    [[ $attempt -lt 30 ]] || { printf 'Missing the lab address %s\n' "$address" >&2; exit 1; }
    sleep 2
  done
done
