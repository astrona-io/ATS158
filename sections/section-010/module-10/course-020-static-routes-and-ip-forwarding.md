# Static Routes And IP Forwarding

The kernel adds a route for every network a host is directly connected to, and DHCP usually adds a default route. Networks behind another router are not in the table, so packets for them go to the default gateway and get lost. A static route is a route that you add by hand: it tells the host which router leads to one network. This page adds the missing routes between `bridge` and `scout`, and switches on the setting that lets `relay` pass packets between them.

## Add a static route

`ip route add <network> via <gateway>` adds a route. The gateway must be an address on a network the host is directly connected to, because the host sends the packet straight to it. For `bridge`, the gateway to `192.168.20.0/24` is `relay` at `192.168.10.1`.

Changing routes needs administrator rights. Open a shell on `bridge` with `lab-host bridge`. Without `sudo`, the command fails:

```sh
ip route add 192.168.20.0/24 via 192.168.10.1
```

```text
RTNETLINK answers: Operation not permitted
```

Run it again with `sudo`. It prints nothing when it works:

```sh
sudo ip route add 192.168.20.0/24 via 192.168.10.1
```

Read the table to see the new line:

```sh
ip route
```

```text
default via 10.0.2.2 dev enp0s1 proto dhcp src 10.0.2.15 metric 100
10.0.2.0/24 dev enp0s1 proto kernel scope link src 10.0.2.15
192.168.10.0/24 dev enp0s2 proto kernel scope link src 192.168.10.10
192.168.20.0/24 via 192.168.10.1 dev enp0s2
```

The last line is the static route. It has no `proto kernel`, because you added it, and the kernel found the interface `enp0s2` by itself, because the gateway is on that network. `ip route get` now picks it:

```sh
ip route get 192.168.20.10
```

```text
192.168.20.10 via 192.168.10.1 dev enp0s2 src 192.168.10.10 uid 0
    cache
```

The output came from the root user, so your shell shows your own user ID after `uid`.

Two errors are common. If the gateway is not on a connected network, the kernel cannot reach it and refuses the route. If the same route already exists, it refuses a second copy:

```text
Error: Nexthop has invalid gateway.
```

```text
RTNETLINK answers: File exists
```

`sudo ip route replace` adds the route, or changes it when a route for the same network already exists, so it never fails with `File exists`.

## Switch on IP forwarding

With the route in place, `bridge` sends packets for `scout` to `relay`. `relay` answers for its own addresses, including `192.168.20.1` on its far side:

```sh
ping -c 3 192.168.20.1
```

```text
PING 192.168.20.1 (192.168.20.1) 56(84) bytes of data.
64 bytes from 192.168.20.1: icmp_seq=1 ttl=64 time=0.069 ms
64 bytes from 192.168.20.1: icmp_seq=2 ttl=64 time=0.027 ms
64 bytes from 192.168.20.1: icmp_seq=3 ttl=64 time=0.037 ms

--- 192.168.20.1 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2038ms
rtt min/avg/max/mdev = 0.027/0.044/0.069/0.017 ms
```

`scout` itself still does not answer. By default, a Linux host drops every packet that is not addressed to one of its own addresses. Passing such a packet on to another network is called IP forwarding, and it is switched off by default. The kernel setting `net.ipv4.ip_forward` controls it. Leave `bridge` with `exit`, open a shell on `relay` with `lab-host relay`, and read the setting with `sysctl`:

```sh
sysctl net.ipv4.ip_forward
```

```text
net.ipv4.ip_forward = 0
```

`0` means off. The same value is in the file `/proc/sys/net/ipv4/ip_forward`, which `cat` can read. `sysctl -w` changes the setting:

```sh
sudo sysctl -w net.ipv4.ip_forward=1
```

```text
net.ipv4.ip_forward = 1
```

`relay` is now a router: it passes packets from one of its networks to the other.

## Add the way back

Try again from `bridge`. Leave `relay` with `exit`, open a shell on `bridge` and ping `scout`:

```sh
ping -c 3 192.168.20.10
```

```text
PING 192.168.20.10 (192.168.20.10) 56(84) bytes of data.

--- 192.168.20.10 ping statistics ---
3 packets transmitted, 0 received, 100% packet loss, time 2059ms
```

Still nothing. The request now reaches `scout`, but the reply must travel the other way. `scout` has no route to `192.168.10.0/24`, so it sends the reply to its own default gateway, and the reply is lost. A working path needs a route in both directions.

![Diagram: the request from bridge to scout uses the route on bridge and forwarding on relay; the reply from scout to bridge needs a route on scout to 192.168.10.0/24 via 192.168.20.1](images/two-way-path.svg)

Leave `bridge`, open a shell on `scout` with `lab-host scout`, and add the route back through `relay`:

```sh
sudo ip route add 192.168.10.0/24 via 192.168.20.1
```

```sh
ip route
```

```text
default via 10.0.2.2 dev enp0s1 proto dhcp src 10.0.2.15 metric 100
10.0.2.0/24 dev enp0s1 proto kernel scope link src 10.0.2.15
192.168.10.0/24 via 192.168.20.1 dev enp0s2
192.168.20.0/24 dev enp0s2 proto kernel scope link src 192.168.20.10
```

Go back to `bridge` and ping `scout` once more:

```sh
ping -c 3 192.168.20.10
```

```text
PING 192.168.20.10 (192.168.20.10) 56(84) bytes of data.
64 bytes from 192.168.20.10: icmp_seq=1 ttl=63 time=0.043 ms
64 bytes from 192.168.20.10: icmp_seq=2 ttl=63 time=0.055 ms
64 bytes from 192.168.20.10: icmp_seq=3 ttl=63 time=0.045 ms

--- 192.168.20.10 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2063ms
rtt min/avg/max/mdev = 0.043/0.047/0.055/0.005 ms
```

Every packet comes back. Compare the `ttl` values: `64` from `relay`, `63` from `scout`. TTL (time to live) is a counter in every IP packet. Each router lowers it by one, and a router drops a packet whose TTL reaches zero, so a packet cannot circle between routers forever. The reply from `scout` crossed one router, `relay`.

## See the routers on the path

`tracepath` lists every router between you and a receiver. `-n` prints addresses instead of names:

```sh
tracepath -n 192.168.20.10
```

```text
 1?: [LOCALHOST]                      pmtu 1500
 1:  192.168.10.1                                          0.042ms
 1:  192.168.10.1                                          0.006ms
 2:  192.168.20.10                                         0.009ms reached
     Resume: pmtu 1500 hops 2 back 2
```

Hop 1 is `relay` (the router shows up twice because `tracepath` probes it twice), and hop 2 is `scout`, marked `reached`. `pmtu 1500` is the largest packet size the whole path carries. Many guides use `traceroute` for the same job; Ubuntu 24.04 does not install it by default, and `tracepath` needs no `sudo`.

## Undo the changes

Routes added with `ip route add` and settings changed with `sysctl -w` last until the next reboot. To remove them now, delete each route on the host where you added it. On `bridge`:

```sh
sudo ip route del 192.168.20.0/24 via 192.168.10.1
```

Run the same kind of command on `scout` for `192.168.10.0/24 via 192.168.20.1`. Deleting a route that does not exist prints `RTNETLINK answers: No such process`. On `relay`, switch forwarding off again:

```sh
sudo sysctl -w net.ipv4.ip_forward=0
```

```text
net.ipv4.ip_forward = 0
```

To keep a route or the forwarding setting across reboots, write it to a file. On Ubuntu, a route goes into the netplan file of the interface in `/etc/netplan/`, under `routes:` with `to: 192.168.20.0/24` and `via: 192.168.10.1`, and the forwarding setting goes into a file in `/etc/sysctl.d/`, such as `/etc/sysctl.d/90-ip-forward.conf` with the line `net.ipv4.ip_forward = 1`.

> [!NOTE]
> On Fedora and RHEL, `ip route add` and `sysctl -w` work the same way. NetworkManager keeps routes across reboots: `sudo nmcli connection modify <connection> +ipv4.routes "192.168.20.0/24 192.168.10.1"`, then `sudo nmcli connection up <connection>`. The `/etc/sysctl.d/` files work the same as on Ubuntu.

> [!TIP]
> **Why this matters for Cloud Native:** every Kubernetes node is a router for its pods. The kernel must forward packets between the pod interfaces and the node network, so `net.ipv4.ip_forward` must be `1`, and `kubeadm` refuses to set up a node where it is `0`. Many pod networks also add one static route per node, so that each node knows which node holds which pod network.

You can now add, replace and delete a static route, switch on IP forwarding, and check a path with `ping` and `tracepath`. Most of all, you know that a path works only when both ends have a route to each other and every router in the middle forwards.

## Common pitfalls

> [!WARNING]
> - A route on one end is not enough. If the reply has no way back, the ping still shows 100% packet loss.
> - The gateway after `via` must be on a network the host is directly connected to. Otherwise the kernel answers `Nexthop has invalid gateway`.
> - A router with `net.ipv4.ip_forward = 0` answers for its own addresses but drops packets for other hosts. A ping to the router's far side therefore proves nothing about forwarding.
> - `ip route add` and `sysctl -w` last until the next reboot only.
