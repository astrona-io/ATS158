#!/usr/bin/env bash
# The reference solution. Runs inside the lab VM from /opt/astrona-lab, as
# the astrona user; every command the learner types runs as student.
set -euo pipefail
lab="ats-158-lab-010-01-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/routes-158-010-01-01
wait_for_vm scout
wait_for_vm relay
on_vm scout 'sudo ip route replace 10.20.1.0/24 via 10.10.1.1'
on_vm relay 'sudo sysctl -w net.ipv4.ip_forward=1'
as_student sudo ip route replace 10.10.1.0/24 via 10.20.1.1
