# Guided Practice: NAT On A Linux Router

This is a playground, not a lab. Nothing is graded. Use it to follow the commands on the module pages: write source NAT and port forwarding rules with `nft`, test them with `curl`, and remove them again.

## Starting state

The virtual machine runs Ubuntu 24.04 with the usual network tools. You are logged in as the user `student`. The machine holds three practice hosts, each a network namespace with its own interfaces, addresses and routes:

- `bridge` has `192.168.10.10` on `enp0s2` and no route to `192.168.20.0/24`. Its web server answers `bridge public site` on port `80` and logs to `/var/log/bridge-web.log`.
- `relay` has `192.168.10.1` on `enp0s2` and `192.168.20.1` on `enp0s3`. IP forwarding is on, and it has no nftables rules.
- `scout` has `192.168.20.10` on `enp0s2` and its default route through `192.168.20.1`. Its web server answers `scout telemetry: online` on port `80` and logs to `/var/log/scout-web.log`.

Open a shell on a host with `lab-host bridge`, `lab-host relay` or `lab-host scout`, and type `exit` to leave it.

## Suggested exercises

1. On `scout`, run `curl -sS -m 3 http://192.168.10.10/` and read the error.
2. On `relay`, add a masquerade rule for traffic that leaves through `enp0s2`, and repeat the request from `scout`.
3. On `bridge`, read the last line of `/var/log/bridge-web.log` and find the client address.
4. On `relay`, forward port `8080` to `192.168.20.10:80`, and test it from `bridge` with `curl -sS -m 3 http://192.168.10.1:8080/`.
5. On `relay`, list the rules with handles using `sudo nft -a list ruleset`, delete one rule by its handle, then delete the table.

Nothing you do here can break a lab. If you want a fresh start, end the playground and start it again.
