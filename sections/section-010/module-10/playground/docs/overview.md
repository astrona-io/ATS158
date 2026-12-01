# Guided Practice: Routes Between Three Hosts

This is a playground, not a lab. Nothing is graded. Use it to follow the commands on the module pages: read routing tables, add static routes and switch IP forwarding on and off.

## Starting state

The virtual machine runs Ubuntu 24.04 with the usual network tools. You are logged in as the user `student`. The machine holds three practice hosts, each a network namespace with its own interfaces, addresses and routes:

- `bridge` has `192.168.10.10` on `enp0s2`.
- `relay` has `192.168.10.1` on `enp0s2` and `192.168.20.1` on `enp0s3`. IP forwarding is off.
- `scout` has `192.168.20.10` on `enp0s2`.

Each host also has a dummy interface `enp0s1` with `10.0.2.15` and a default route through it. Packets sent through it go nowhere. Open a shell on a host with `lab-host bridge`, `lab-host relay` or `lab-host scout`, and type `exit` to leave it.

## Suggested exercises

1. On `bridge`, print the routing table with `ip route` and name the route that matches `192.168.10.1`.
2. On `bridge`, run `ip route get 192.168.20.10` and see which gateway the kernel picks.
3. On `bridge`, add a route to `192.168.20.0/24` through `192.168.10.1`, and ping `192.168.20.10`.
4. On `relay`, switch on IP forwarding with `sudo sysctl -w net.ipv4.ip_forward=1`, and ping again from `bridge`.
5. On `scout`, add the return route to `192.168.10.0/24` through `192.168.20.1`, and ping again from `bridge`.
6. Trace the path from `bridge` to `scout` with `tracepath -n 192.168.20.10`, then remove every route you added.

Nothing you do here can break a lab. If you want a fresh start, end the playground and start it again.
