# Routing

A host can talk directly only to hosts on its own local network. To reach any other network, it must hand each packet to a router, and it must know which router to pick. This module shows how a Linux host makes that choice, how you add a route by hand when the automatic routes are not enough, and how a Linux host becomes a router itself.

You use one command for most of the work: `ip route`, from the `iproute2` package. You read the routing table, ask the kernel which route it picks for an address, add and delete static routes, and switch on IP forwarding with `sysctl`.

## What you will learn

After this module, you can:

- read the routing table of a Linux host with `ip route` and explain each line;
- explain the default route, the default gateway and the longest prefix match;
- find the route for one address with `ip route get`, and the routers on a path with `tracepath`;
- add and delete a static route with `sudo ip route add` and `sudo ip route del`;
- switch on IP forwarding so that a Linux host passes packets between two networks;
- explain why a working path needs a route in both directions.

## How the module is laid out

You start with **The Routing Table**, which reads the routes of a host and shows how the kernel picks one. **Static Routes And IP Forwarding** adds the missing routes between two networks and turns the middle host into a router. A graded lab follows: you connect two networks through a Linux router.

## Before you start

You should know what an IP address and a prefix length such as `/24` are, and how to list the interfaces of a host with `ip addr`. Reading routes needs no special rights; changing them needs `sudo`.

## Your playground

Your playground is one Ubuntu 24.04 virtual machine that holds three small practice hosts: `bridge`, `relay` and `scout`. Each practice host is a network namespace, a separate copy of the Linux network stack with its own interfaces, addresses and routes. `relay` sits between the other two: it is connected to `bridge` on the network `192.168.10.0/24` and to `scout` on the network `192.168.20.0/24`.

To work on one host, open a shell on it with `lab-host`, for example `lab-host bridge`. The prompt then shows the host name, and every command runs on that host. Type `exit` to leave. Each host also has an interface `enp0s1` with the address `10.0.2.15` and a default route, like the network card of a lab virtual machine. In the playground, `enp0s1` is a dummy interface, so packets sent through it go nowhere.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
