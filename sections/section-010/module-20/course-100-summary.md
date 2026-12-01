# Summary

The address ranges `10.0.0.0/8`, `172.16.0.0/12` and `192.168.0.0/16` are private (RFC 1918). Routers on the internet do not route them, so a host with a private address needs network address translation (NAT) on its router to talk to other networks.

Source NAT replaces the source address of packets that leave the router with an address of the router. The receiver replies to the router, and connection tracking puts the original address back on the reply. Masquerading is source NAT that always uses the current address of the outgoing interface. It runs at the `postrouting` hook: `oifname "<outer interface>" masquerade`.

Destination NAT replaces the destination of packets that arrive at the router. Port forwarding is destination NAT for one port: `tcp dport 8080 dnat to 192.168.20.10:80` sends connections for port `8080` of the router to port `80` of an inner host. It runs at the `prerouting` hook, before the routing decision. The inner host must send its replies through the router; if it does not, a masquerade rule for the forwarded traffic fixes it, and the server then sees the router as the client. Port forwarding needs IP forwarding, and it works only for connections from other hosts.

nftables keeps rules in tables (one address family each), chains (attached to a hook with a priority) and rules (a match and an action). `sudo nft list ruleset` prints everything, `nft -a` adds the handle of each rule, `nft delete rule ... handle <number>` removes one rule, and `nft delete table` removes a table with all its chains and rules. Rules last until the next reboot unless they are saved to `/etc/nftables.conf`.

Key facts to remember:

- Source NAT and masquerade: `postrouting` hook, priority `srcnat`.
- Destination NAT and port forwarding: `prerouting` hook, priority `dstnat`.
- Connection tracking undoes the translation on every reply.
- Test a port forward from another host, never from the router itself.

<!-- astrona:playground:destroy -->
