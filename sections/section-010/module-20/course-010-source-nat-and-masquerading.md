# Source NAT And Masquerading

Three address ranges are set aside for private networks: `10.0.0.0/8`, `172.16.0.0/12` and `192.168.0.0/16`. RFC 1918 defines them. Anyone may use them inside their own network, so thousands of networks use the same addresses, and routers on the internet do not route them. A host with a private address can still send a packet out, but no reply can find its way back. Source NAT solves that. This page shows the problem and the fix on the three playground hosts.

## The problem: no way back

In the playground, `scout` sits on the private network `192.168.20.0/24` behind `relay`. `bridge` stands for a server on the internet: it has no route to the private network. Open a shell on `scout` with `lab-host scout` and ask the web server on `bridge` for its page. `-sS` hides the progress bar but keeps error messages, and `-m 3` gives up after three seconds:

```sh
curl -sS -m 3 http://192.168.10.10/
```

```text
curl: (28) Connection timed out after 3001 milliseconds
```

The request does reach `bridge`, because `scout` sends it to its default gateway `relay`, and `relay` forwards it. But the request carries the source address `192.168.20.10`, and `bridge` has no route back to that address. The reply is lost, and `curl` waits until it gives up.

## Rewrite the source address

Source NAT (SNAT) means that the router replaces the source address of each packet that leaves through one interface with an address of its own. The receiver then sees the router as the sender and replies to the router. The router remembers each connection it rewrote, so when the reply arrives, it puts the original address back and forwards the reply to the inner host. This memory is called connection tracking (conntrack).

![Diagram: scout sends a packet from 192.168.20.10 to 192.168.10.10; relay rewrites the source to 192.168.10.1 on the way out; bridge replies to 192.168.10.1; relay rewrites the destination back to 192.168.20.10](images/source-nat.svg)

Masquerading is a form of source NAT. With `masquerade`, the router does not need a fixed address in the rule: it uses whatever address the outgoing interface has at that moment. That suits home routers, whose outer address changes from time to time.

## Build a NAT table with nftables

nftables keeps its rules in three levels. A table groups chains and belongs to one address family, such as `ip` for IPv4 or `inet` for IPv4 and IPv6 together. A chain holds rules and is attached to a hook, the point in the packet path where the kernel runs it. A rule is a match followed by an action. Source NAT runs at the `postrouting` hook, after the kernel picked the outgoing interface.

All three steps run on the router. Leave `scout` with `exit`, open a shell on `relay` with `lab-host relay`, and check that it has no rules yet. The command prints nothing:

```sh
sudo nft list ruleset
```

Create a table called `nat` in the `ip` family. Each `nft add` command prints nothing when it works:

```sh
sudo nft add table ip nat
```

Add a chain called `postrouting` to it. The part in braces makes it a NAT chain at the `postrouting` hook, with the standard priority for source NAT, `srcnat`. The quotes keep the shell from reading the semicolons:

```sh
sudo nft add chain ip nat postrouting "{ type nat hook postrouting priority srcnat; }"
```

Add the rule: every packet that leaves through `enp0s2`, the interface towards `bridge`, is masqueraded. The interface name can differ on your machine; use the name of the outer interface of your router:

```sh
sudo nft add rule ip nat postrouting oifname "enp0s2" masquerade
```

List the result:

```sh
sudo nft list ruleset
```

```text
table ip nat {
	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		oifname "enp0s2" masquerade
	}
}
```

`policy accept` is the default of the chain: a packet that matches no rule passes on unchanged.

## Test the rule

Leave `relay`, open a shell on `scout` and send the same request again:

```sh
curl -sS -m 3 http://192.168.10.10/
```

```text
bridge public site
```

The page arrives. Read the last line of the log of the web server on `bridge` to see who it thinks asked:

```sh
sudo tail -n 1 /var/log/bridge-web.log
```

```text
192.168.10.1 - - [01/Dec/2026 12:19:46] "GET / HTTP/1.1" 200 -
```

The first field is the client address: `192.168.10.1`, the outer address of `relay`. `bridge` never saw `192.168.20.10`. Your log shows your own date and time.

## Undo the rule

`nft -a` prints the handle of each rule, a number that names one rule in its chain. On `relay`:

```sh
sudo nft -a list chain ip nat postrouting
```

```text
table ip nat {
	chain postrouting { # handle 1
		type nat hook postrouting priority srcnat; policy accept;
		oifname "enp0s2" masquerade # handle 2
	}
}
```

Delete one rule by its handle. Your handle number can differ:

```sh
sudo nft delete rule ip nat postrouting handle 2
```

To remove the table with every chain and rule in it, delete the table:

```sh
sudo nft delete table ip nat
```

Rules made with `nft` last until the next reboot. On Ubuntu, the `nftables` service loads `/etc/nftables.conf` at boot when it is enabled.

> [!NOTE]
> On Fedora and RHEL, nftables works the same way, but firewalld usually manages the rules. There, masquerading is a zone setting: `sudo firewall-cmd --zone=external --add-masquerade`. Add `--permanent` to keep it across reboots.

> [!TIP]
> **Why this matters for cloud native:** pods in Kubernetes have addresses that exist only inside the cluster. When a pod connects to a server outside the cluster, the node masquerades the packet with its own address, much like the rule on this page. Cloud networks do the same with a NAT gateway, which lets private virtual machines reach the internet through one public address.

You can now explain why private addresses need NAT to reach other networks, build an nftables table with a NAT chain, write a masquerade rule, and remove it again. The next page uses NAT in the other direction, so that a host outside can reach a server inside.

## Common pitfalls

> [!WARNING]
> - Masquerading changes only packets that leave through the named interface. A rule with the wrong interface name matches nothing, and the request still times out.
> - Source NAT needs forwarding. A router with `net.ipv4.ip_forward = 0` drops the packet before any NAT rule sees it.
> - Without the quotes around `{ ... }`, the shell reads the semicolons as the end of a command, and `nft` reports a syntax error.
> - A NAT chain needs a hook. Without `type nat hook postrouting`, the chain exists but the kernel never runs it.
