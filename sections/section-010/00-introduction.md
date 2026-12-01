# Routing, NAT And Firewalls

A packet rarely reaches its receiver in one step. It leaves one network, passes one or more routers and enters another network. On the way, a router may rewrite its addresses, and a firewall may let it in or drop it. When a connection between two networks fails, one of these three jobs is usually the reason. This section teaches all three on Linux.

The section starts with routing. Every Linux host has a routing table: a list of networks and the next step towards each one. You read that table with `ip route`, add a static route by hand, and switch on IP forwarding so that a Linux host passes packets between two networks. That is all a router does.

Next, you learn network address translation (NAT). A router with NAT rewrites the addresses in a packet as it passes. Source NAT lets many hosts with private addresses share one address. Destination NAT, also called port forwarding, sends traffic for one port of the router to a host behind it. You write both rules with nftables, the packet filter of the Linux kernel.

Last, you build a firewall. A firewall reads each packet that arrives and allows it or drops it, based on rules. You allow SSH and HTTP, block every other port, and check the result from another host with `nc` and `curl`.

## What you will learn

When you finish this section, you will be able to:

- Read the routing table of a Linux host and find the route a packet takes with `ip route get`.
- Add and remove a static route, and switch on IP forwarding so a Linux host works as a router.
- Explain source NAT and masquerading, and why home and cloud networks use them.
- Forward a port of a router to a host behind it with an nftables destination NAT rule.
- Explain how a stateful firewall decides, and allow SSH and HTTP while blocking every other port with ufw or nftables.
