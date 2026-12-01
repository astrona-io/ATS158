---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one or more checks red. The fix is always one or two commands.

## Error: Nexthop has invalid gateway

You used a gateway that is not on a network of the VM, such as `10.20.1.1` on `scout`. Each VM must use the address of `relay` on its own network: `10.10.1.1` on `scout`, `10.20.1.1` on `bridge`.

## RTNETLINK answers: File exists

A route to the same network is already in the table. Show it with `ip route show 10.10.1.0/24` (or `10.20.1.0/24` on `scout`). If its gateway is wrong, change it with `sudo ip route replace` and the right gateway.

## RTNETLINK answers: Operation not permitted

You ran `ip route add` or `sysctl -w` without `sudo`. Nothing changed. Run the command again with `sudo`.

## Both routes are in place, but ping shows 100% loss

Forwarding is still off on `relay`. Check it there with `sysctl net.ipv4.ip_forward`; it must print `1`. If it does, check that the route on `scout` exists: without it, the replies go to the default gateway.

## The route is on the wrong VM

The route to `10.20.1.0/24` belongs on `scout`, and the route to `10.10.1.0/24` on `bridge`. The prompt shows which VM a shell runs on. Type `exit` to leave a VM you reached with `ssh`.
