# Port Forwarding With nftables

Source NAT lets inner hosts reach out. The opposite job is just as common: a web server runs on a host with a private address, and people outside must reach it. They cannot send packets to a private address, but they can reach the router. Port forwarding tells the router to pass every connection to one of its ports on to the inner server. This page builds that forward with an nftables destination NAT rule.

## The starting point

In the playground, `scout` runs a web server on port `80` on the inner network. Open a shell on `scout` with `lab-host scout` and list the listening TCP sockets. `-t` shows TCP, `-l` shows listening sockets only, and `-n` prints numbers instead of names:

```sh
ss -tln
```

```text
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
LISTEN 0      5            0.0.0.0:80        0.0.0.0:*
```

`0.0.0.0:80` means the server accepts connections on port `80` on every address of `scout`. From the outside, `bridge` can reach only `relay` at `192.168.10.1`. Leave `scout`, open a shell on `bridge` with `lab-host bridge`, and try port `8080` of `relay`:

```sh
curl -sS -m 3 http://192.168.10.1:8080/
```

```text
curl: (7) Failed to connect to 192.168.10.1 port 8080 after 0 ms: Couldn't connect to server
```

Nothing listens on port `8080` of `relay`, so `relay` refuses the connection at once.

## Rewrite the destination address

Destination NAT (DNAT) means that the router replaces the destination address, and here also the port, of each packet that arrives. A connection to `192.168.10.1:8080` becomes a connection to `192.168.20.10:80`. Connection tracking remembers the change, so the replies of `scout` get the router address and port `8080` back as their source before they leave towards `bridge`.

![Diagram: bridge connects to 192.168.10.1 port 8080; relay rewrites the destination to 192.168.20.10 port 80 at the prerouting hook and forwards the packet to scout](images/port-forward.svg)

Destination NAT must happen before the kernel picks a route, because the new address decides where the packet goes. Its hook is therefore `prerouting`, with the standard priority `dstnat`.

Leave `bridge`, open a shell on `relay` with `lab-host relay`, and create the table and the chain:

```sh
sudo nft add table ip nat
```

```sh
sudo nft add chain ip nat prerouting "{ type nat hook prerouting priority dstnat; }"
```

Add the rule. It matches TCP packets that arrive on `enp0s2`, the outer interface, for port `8080`, and sends them to port `80` of `scout`:

```sh
sudo nft add rule ip nat prerouting iifname "enp0s2" tcp dport 8080 dnat to 192.168.20.10:80
```

```sh
sudo nft list ruleset
```

```text
table ip nat {
	chain prerouting {
		type nat hook prerouting priority dstnat; policy accept;
		iifname "enp0s2" tcp dport 8080 dnat to 192.168.20.10:80
	}
}
```

## Test the forward

Leave `relay`, open a shell on `bridge` and ask for the same address again:

```sh
curl -sS -m 3 http://192.168.10.1:8080/
```

```text
scout telemetry: online
```

The page of `scout` arrives through port `8080` of `relay`. Read the last line of the log of the web server on `scout`:

```sh
sudo tail -n 1 /var/log/scout-web.log
```

```text
192.168.10.10 - - [01/Dec/2026 12:19:47] "GET / HTTP/1.1" 200 -
```

`scout` saw the real client, `bridge` at `192.168.10.10`. That works here because `scout` sends its replies to its default gateway, `relay`, which undoes the translation on the way back.

## When the inner host replies another way

Port forwarding breaks when the inner host does not send its replies through the router. Its replies then leave with the wrong source address, or not at all, and the client never gets an answer. You can see this in the playground. On `scout`, remove the default route through `relay`:

```sh
sudo ip route del default via 192.168.20.1
```

From `bridge`, the same request now times out:

```sh
curl -sS -m 3 http://192.168.10.1:8080/
```

```text
curl: (28) Connection timed out after 3002 milliseconds
```

The fix is source NAT for the forwarded connections. Then `scout` sees `relay` as the client, and replies to it on its own network. On `relay`, add a `postrouting` chain and a masquerade rule that matches only traffic to the web server of `scout`:

```sh
sudo nft add chain ip nat postrouting "{ type nat hook postrouting priority srcnat; }"
```

```sh
sudo nft add rule ip nat postrouting ip daddr 192.168.20.10 tcp dport 80 masquerade
```

The request from `bridge` works again, and the log on `scout` shows the address of `relay` on the inner network:

```text
scout telemetry: online
```

```text
192.168.20.1 - - [01/Dec/2026 12:19:50] "GET / HTTP/1.1" 200 -
```

The full rule set of `relay` now has both chains:

```text
table ip nat {
	chain prerouting {
		type nat hook prerouting priority dstnat; policy accept;
		iifname "enp0s2" tcp dport 8080 dnat to 192.168.20.10:80
	}

	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		ip daddr 192.168.20.10 tcp dport 80 masquerade
	}
}
```

The cost of this fix is that the inner server no longer sees the real client address.

## Undo the changes

On `relay`, delete the whole table:

```sh
sudo nft delete table ip nat
```

On `scout`, put the default route back:

```sh
sudo ip route add default via 192.168.20.1
```

## Two things that look like a bug

The forward works only for packets that arrive through the `prerouting` hook. A connection that `relay` opens to itself does not pass that hook, so `curl http://192.168.10.1:8080/` run on `relay` still fails with `Couldn't connect to server`. Test a port forward from another host.

The forward also needs IP forwarding on the router. With `net.ipv4.ip_forward = 0`, the rewritten packet is not passed on to `scout`, and the request from `bridge` times out.

> [!NOTE]
> On Fedora and RHEL, firewalld writes such rules for you: `sudo firewall-cmd --zone=external --add-forward-port=port=8080:proto=tcp:toport=80:toaddr=192.168.20.10`. Add `--permanent` to keep it across reboots.

> [!TIP]
> **Why this matters for cloud native:** `docker run -p 8080:80 nginx` publishes port `80` of a container on port `8080` of the host. Docker does it with a destination NAT rule much like the one on this page, because the container has a private address on a bridge network inside the host. Kubernetes uses destination NAT too: kube-proxy rewrites connections to a Service address into connections to one of its pods.

You can now forward a port of a router to an inner host with a destination NAT rule, test it from outside, explain why the inner host must reply through the router, and add source NAT when it does not. You also know how to remove the rules again.

## Common pitfalls

> [!WARNING]
> - Test a port forward from another host. Connections that the router opens itself skip the `prerouting` hook.
> - Destination NAT belongs to the `prerouting` hook and source NAT to the `postrouting` hook. A `dnat` rule in a `postrouting` chain is refused with `Error: Could not process rule: Operation not supported`.
> - If the inner host replies through another gateway, the client times out. Add a masquerade rule for the forwarded traffic, or give the inner host a route through the router.
> - The rule matches the port the client uses (`8080`), and `dnat to` names the port of the server (`80`). Mixing them up forwards nothing.
