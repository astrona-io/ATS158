# Summary

A host sends every packet according to its routing table, which `ip route` prints. Each line names a destination network and the way to reach it: `via` names the gateway, the router that receives the packet next, and `dev` names the interface it leaves through. A line without `via` is a connected route: the kernel adds one for every address on an interface, and the host reaches those hosts directly. The default route covers every address no other line covers, and its gateway is the default gateway.

When several lines match an address, the kernel uses the one with the longest prefix, so `default` (`0.0.0.0/0`) is always the last choice. `ip route get <address>` shows the route the kernel picks. A packet that matches only the default route goes to the default gateway, which may not know the receiver.

`sudo ip route add <network> via <gateway>` adds a static route. The gateway must be on a directly connected network. `ip route replace` adds or changes a route, and `ip route del` removes it. A Linux host forwards packets between its networks only when `net.ipv4.ip_forward` is `1`; `sudo sysctl -w net.ipv4.ip_forward=1` switches it on. A working path needs a route in both directions and forwarding on every router in the middle.

`ping` shows whether replies come back, and its `ttl` value drops by one for each router. `tracepath -n` lists the routers on a path.

Key facts to remember:

- `ip route`: the table. `ip route get <address>`: the route for one address.
- Longest prefix wins. `default` loses against every other match.
- Static route: `sudo ip route add <network> via <gateway>`. Undo: `sudo ip route del` with the same words.
- Router: `net.ipv4.ip_forward = 1`.
- Changes made with `ip route` and `sysctl -w` last until the next reboot; netplan and `/etc/sysctl.d/` keep them.

<!-- astrona:playground:destroy -->
