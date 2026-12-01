# The Routing Table

Every time a host sends a packet, it must answer one question: where does this packet go next? If the receiver is on the same local network, the host sends the packet straight to it. If not, the host hands the packet to a router. The kernel answers the question from a list called the routing table. This page reads that list and shows how the kernel picks one line from it.

## The three hosts of this module

The examples on this page use the three hosts of the playground. `bridge` and `scout` are on two different networks. `relay` is connected to both, so it can pass packets between them.

![Diagram: bridge with address 192.168.10.10 on the network 192.168.10.0/24, relay with 192.168.10.1 on that network and 192.168.20.1 on the network 192.168.20.0/24, and scout with 192.168.20.10](images/three-hosts.svg)

Each line between two hosts is one local network. `relay` has one interface on each network, with one address on each.

## Read the routing table

`ip route` prints the routing table. Each line is one route: a destination network and the way to reach it. Open a shell on `bridge` with `lab-host bridge`, then run:

```sh
ip route
```

```text
default via 10.0.2.2 dev enp0s1 proto dhcp src 10.0.2.15 metric 100
10.0.2.0/24 dev enp0s1 proto kernel scope link src 10.0.2.15
192.168.10.0/24 dev enp0s2 proto kernel scope link src 192.168.10.10
```

The interface names can differ on your machine, for example `ens3` or `eth0`. Read each line from left to right:

- The first word is the destination. `192.168.10.0/24` means every address from `192.168.10.0` to `192.168.10.255`. `default` means every address that no other line covers.
- `via 10.0.2.2` names a gateway: the router that receives the packet next. A line without `via` means the destination is on a local network, so the host sends the packet straight to the receiver.
- `dev enp0s2` names the interface the packet leaves through.
- `proto kernel` says the kernel added the route by itself. It does that for every address you give an interface, because an address with `/24` means "this whole `/24` network is directly connected". `proto dhcp` says the route came from DHCP, the protocol that gives a host its address automatically.
- `scope link` says the destination is reachable directly on that link.
- `src 192.168.10.10` is the source address the host puts on packets that use this route.
- `metric 100` is a cost. When two routes have the same destination, the kernel uses the one with the lower metric.

The two lines with `proto kernel` are called connected routes. The first line is the default route, and its gateway `10.0.2.2` is the default gateway: the router that gets every packet for which the host has no better route.

## How the kernel picks a route

For each packet, the kernel compares the receiver address with every destination in the table. Several lines can match, because `default` matches every address. The kernel then uses the line with the longest prefix, that is, the most specific network. This rule is called the longest prefix match.

![Diagram: the receiver address 192.168.10.1 matches both the default route and the route for 192.168.10.0/24; the kernel picks 192.168.10.0/24 because /24 is longer than /0. The address 192.168.20.10 matches only the default route](images/route-lookup.svg)

`default` is the same as `0.0.0.0/0`: a prefix of length zero, which matches everything and loses against every other match. That is why the default route is the last choice.

## Ask the kernel which route it picks

You do not have to work out the longest prefix match by hand. `ip route get` asks the kernel which route it would use for one address. Ask for `relay`, which is on the same network as `bridge`:

```sh
ip route get 192.168.10.1
```

```text
192.168.10.1 dev enp0s2 src 192.168.10.10 uid 0
    cache
```

There is no `via`, so `bridge` sends the packet straight to `192.168.10.1` through `enp0s2`. `uid 0` is the user ID of the process that asked; this output came from the root user, so your shell shows your own user ID there. `cache` marks the end of the answer. You can ignore both. Now ask for `scout`, which is on the other network:

```sh
ip route get 192.168.20.10
```

```text
192.168.20.10 via 10.0.2.2 dev enp0s1 src 10.0.2.15 uid 0
    cache
```

No line in the table covers `192.168.20.0/24`, so the kernel falls back to the default route. It sends the packet to `10.0.2.2` through `enp0s1`. That gateway knows nothing about `scout`, so the packet never arrives. `ping` shows the result:

```sh
ping -c 3 192.168.20.10
```

```text
PING 192.168.20.10 (192.168.20.10) 56(84) bytes of data.

--- 192.168.20.10 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2057ms
```

Every packet is lost. `bridge` has a route for the address, but it is the wrong one: the right next step is `relay`, and the table does not say so. Adding that route is the topic of the next page.

## The table of a router

A router is a host with interfaces on two or more networks. Leave `bridge` with `exit`, open a shell on `relay` with `lab-host relay`, and read its table:

```sh
ip route
```

```text
default via 10.0.2.2 dev enp0s1 proto dhcp src 10.0.2.15 metric 100
10.0.2.0/24 dev enp0s1 proto kernel scope link src 10.0.2.15
192.168.10.0/24 dev enp0s2 proto kernel scope link src 192.168.10.1
192.168.20.0/24 dev enp0s3 proto kernel scope link src 192.168.20.1
```

`relay` has a connected route for each of its two networks, so it can reach both `bridge` and `scout` directly. It knows the way. The other two hosts do not know yet that `relay` is the way.

> [!NOTE]
> On Fedora and RHEL, `ip route` and `ip route get` work the same way and print the same kind of lines. Older guides use `route -n` or `netstat -rn` from the `net-tools` package, which Ubuntu 24.04 does not install. `ip route` replaces both.

> [!TIP]
> **Why this matters for Cloud Native:** every container and every Kubernetes pod has its own routing table, usually with one default route through the interface `eth0`. When a pod cannot reach a service, `ip route` and `ip route get <address>` inside the pod show which way its packets leave.

You can now read every part of a route, explain the default route and the longest prefix match, and ask the kernel which route it uses for one address. You also saw what happens when the best match is the wrong way. The next page fixes that with a static route.

## Common pitfalls

> [!WARNING]
> - A route that exists is not always the right route. When a packet matches only `default`, it goes to the default gateway, which may not know the receiver. Check with `ip route get <address>`.
> - `default` is the last choice, not the first. A more specific line always wins.
> - Interface names differ between machines. Read the `dev` value from your own `ip route` output; do not copy it from a page.
