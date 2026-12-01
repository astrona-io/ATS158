---
title: Why Each Step Works
order: 1
summary: What each command of the solution changes, and what the checks compare.
---

# Why Each Step Works

This page explains what each command of the solution does and what each check compares. Read it after you finished the lab, or when a check stays red and you want to know why.

## Forwarding

The forwarded connection enters `relay` on the outer network and leaves on the inner one. Linux passes packets between interfaces only when `net.ipv4.ip_forward` is `1`. The `ip-forwarding` check reads `sysctl -n net.ipv4.ip_forward` on `relay` over SSH.

## Destination NAT

The rule `ip daddr 10.10.2.1 tcp dport 8080 dnat to 10.20.2.10:80` runs at the `prerouting` hook, before `relay` picks a route. It changes the destination of each new connection to `10.20.2.10:80`, so the routing decision then sends the packet to the inner network. Connection tracking remembers the change and turns the source of each reply back into `10.10.2.1:8080`. Matching on `ip daddr` instead of an interface name keeps the rule correct on any VM, because the names of network cards differ.

## Source NAT

`scout` keeps its default route through its first network card. Without source NAT, its reply to `10.10.2.10` follows that route and never passes `relay`, so the translation is never undone and `bridge` waits until it gives up. The rule `ip daddr 10.20.2.10 tcp dport 80 masquerade` runs at the `postrouting` hook and replaces the source of the forwarded packets with the address of `relay` on the inner network, `10.20.2.1`. `scout` replies to that address on its own network, and `relay` undoes both translations on the way back.

## What the checks compare

The `port-forward` check runs `curl http://10.10.2.1:8080/` on `bridge` and compares the page with `scout telemetry: online`. The `source-nat` check sends the same request, then reads the last line of `/var/log/scout-web.log` on `scout` and passes when the client address at the start of the line is `10.20.2.1`.

Rules made with `nft` last until the next reboot. To keep them, save them to `/etc/nftables.conf` and enable the `nftables` service; the lab does not ask for it.
