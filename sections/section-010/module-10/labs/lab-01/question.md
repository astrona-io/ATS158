# Route Between Two Networks Through A Linux Router

`scout` (`10.10.1.10`) and `bridge` (`10.20.1.10`) sit on two networks. `relay` is joined to both, as `10.10.1.1` and `10.20.1.1`. `bridge` cannot reach `10.10.1.10`. You work on `bridge`; reach the other VMs with `ssh relay` and `ssh scout`.

1. On `scout`, add a route to `10.20.1.0/24` through `relay`.
2. On `bridge`, add a route to `10.10.1.0/24` through `relay`.
3. Make `relay` forward IPv4 packets between its networks.
4. From `bridge`, `ping 10.10.1.10` gets replies.

You are done when `astrona submit --watch` shows every check passing. Do not change the `10.30.1.0/24` network or the first network card of any VM, and do not add NAT or firewall rules.
