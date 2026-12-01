---
title: Why Each Step Works
order: 1
summary: What each command of the solution changes, and what the checks compare.
---

# Why Each Step Works

This page explains what each command of the solution does and what each check compares. Read it after you finished the lab, or when a check stays red and you want to know why.

## Why bridge cannot reach scout at first

A host sends a packet to the route with the longest matching prefix. At the start, `bridge` knows only its own networks and the default route through `10.0.2.2`. `10.10.1.10` matches only the default route, so the packet leaves through the first network card and never reaches `relay`.

## The route on scout

`sudo ip route add 10.20.1.0/24 via 10.10.1.1` tells `scout` to send every packet for the network of `bridge` to `relay`. The gateway `10.10.1.1` is on a network `scout` is directly connected to, so `scout` can reach it without another router. The `route-on-scout` check runs `ip -j route show 10.20.1.0/24` on `scout` over SSH and looks for the gateway `10.10.1.1`.

## Forwarding on relay

A Linux host drops packets that are not addressed to one of its own addresses, unless `net.ipv4.ip_forward` is `1`. With forwarding on, `relay` passes packets between its two networks and lowers their TTL by one, which is why the replies show `ttl=63`. The `forwarding-on-relay` check reads `sysctl -n net.ipv4.ip_forward` on `relay`. `sysctl -w` changes only the running kernel; a file in `/etc/sysctl.d/` would keep the setting after a reboot.

## The route on bridge

`sudo ip route add 10.10.1.0/24 via 10.20.1.1` is the mirror of the route on `scout`. Its `/24` prefix is longer than the `/0` of the default route, so it wins for every address of `10.10.1.0/24`. The `route-on-bridge` check reads `ip -j route show 10.10.1.0/24` on `bridge` and looks for the gateway `10.20.1.1`.

## The end-to-end test

The `end-to-end` check runs `ip -j route get 10.10.1.10` on `bridge` to make sure the path goes through `10.20.1.1`, then sends two pings. Each part of the path must be in place: the route on `bridge` for the request, forwarding on `relay` in both directions, and the route on `scout` for the reply.
