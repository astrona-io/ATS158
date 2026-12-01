#!/usr/bin/env bash
# The reference solution. Runs inside the lab VM from /opt/astrona-lab, as
# the astrona user; every command the learner types runs as student.
set -euo pipefail
lab="ats-158-lab-010-02-01"
if [[ "$(cat /etc/astrona-lab 2>/dev/null)" != "$lab" ]]; then
  printf 'Refusing to run outside the lab VM %s\n' "$lab" >&2
  exit 1
fi
lab_directory="$(cd "$(dirname "$0")/.." && pwd)"
source "$lab_directory/bootstrap/helpers.sh"
workspace=/home/student/nat-158-010-02-01
wait_for_vm relay
wait_for_vm scout
on_vm relay 'sudo sysctl -w net.ipv4.ip_forward=1'
on_vm relay 'sudo nft -f -' <<'RULES'
add table ip nat
delete table ip nat
table ip nat {
	chain prerouting {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.10.2.1 tcp dport 8080 dnat to 10.20.2.10:80
	}
	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		ip daddr 10.20.2.10 tcp dport 80 masquerade
	}
}
RULES
