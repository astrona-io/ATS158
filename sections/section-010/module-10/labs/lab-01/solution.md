# Route Between Two Networks Through A Linux Router — Solution

You solve this lab with `ip route`, `sysctl`, `ping` and `ssh`. Keep `astrona submit --watch` running in a second terminal on `bridge`: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

The outputs below were captured on test machines. The names of the network cards, such as `enp0s2`, differ on your VMs, and times differ in every run.

## Step 1: confirm the problem

On `bridge`, ping `scout`:

```sh
ping -c 2 -W 1 10.10.1.10
```

```text
PING 10.10.1.10 (10.10.1.10) 56(84) bytes of data.

--- 10.10.1.10 ping statistics ---
2 packets transmitted, 0 received, 100% packet loss, time 1050ms
```

Ask the kernel which route it uses:

```sh
ip route get 10.10.1.10
```

```text
10.10.1.10 via 10.0.2.2 dev enp0s1 src 10.0.2.15 uid 0
    cache
```

The packet goes to the default gateway `10.0.2.2`, not to `relay`.

## Step 2: add the route on scout (check `route-on-scout`)

Open a shell on `scout`:

```sh
ssh scout
```

Add the route to the network of `bridge` through the address of `relay` on the network of `scout`:

```sh
sudo ip route add 10.20.1.0/24 via 10.10.1.1
```

```sh
ip route show 10.20.1.0/24
```

```text
10.20.1.0/24 via 10.10.1.1 dev enp0s2
```

Type `exit` to come back to `bridge`.

## Step 3: switch on forwarding on relay (check `forwarding-on-relay`)

```sh
ssh relay
```

```sh
sudo sysctl -w net.ipv4.ip_forward=1
```

```text
net.ipv4.ip_forward = 1
```

Type `exit` to come back to `bridge`.

## Step 4: add the route on bridge (check `route-on-bridge`)

On `bridge`, add the route to the network of `scout` through the address of `relay` on the network of `bridge`:

```sh
sudo ip route add 10.10.1.0/24 via 10.20.1.1
```

```sh
ip route get 10.10.1.10
```

```text
10.10.1.10 via 10.20.1.1 dev enp0s2 src 10.20.1.10 uid 0
    cache
```

## Step 5: test the path (check `end-to-end`)

```sh
ping -c 3 10.10.1.10
```

```text
PING 10.10.1.10 (10.10.1.10) 56(84) bytes of data.
64 bytes from 10.10.1.10: icmp_seq=1 ttl=63 time=0.066 ms
64 bytes from 10.10.1.10: icmp_seq=2 ttl=63 time=0.125 ms
64 bytes from 10.10.1.10: icmp_seq=3 ttl=63 time=0.032 ms

--- 10.10.1.10 ping statistics ---
3 packets transmitted, 3 received, 0% packet loss, time 2054ms
rtt min/avg/max/mdev = 0.032/0.074/0.125/0.038 ms
```

`ttl=63` shows that the replies crossed one router.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it with Ctrl+C and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

To undo the work, run `sudo ip route del 10.10.1.0/24 via 10.20.1.1` on `bridge`, `sudo ip route del 10.20.1.0/24 via 10.10.1.1` on `scout`, and `sudo sysctl -w net.ipv4.ip_forward=0` on `relay`.

## Common pitfalls

> [!WARNING]
> - The gateway must be on a network the VM is directly connected to. On `scout` it is `10.10.1.1`, on `bridge` it is `10.20.1.1`.
> - Without the route on `scout`, the requests arrive but the replies go to the default gateway, and `ping` still shows 100% loss.
> - Do not delete the routes of `10.30.1.0/24` or of the first network card, or SSH between the VMs stops.
