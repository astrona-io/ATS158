# How A Firewall Decides

A firewall looks at each packet that arrives and decides whether the host accepts it. On Linux, that decision runs inside the kernel, in nftables. This page builds a small firewall from single `nft` rules, so you can see what each part does. Run the `nft` commands on `relay`, the playground machine itself, and the tests on `bridge`.

## The starting point

On `relay`, list the listening TCP ports:

```sh
ss -tln
```

```text
State  Recv-Q Send-Q Local Address:Port Peer Address:PortProcess
LISTEN 0      5            0.0.0.0:80        0.0.0.0:*
LISTEN 0      128          0.0.0.0:22        0.0.0.0:*
LISTEN 0      5            0.0.0.0:8080      0.0.0.0:*
LISTEN 0      128             [::]:22           [::]:*
```

Three servers listen on every address: SSH on `22`, the website on `80` and the debug console on `8080`. Open a shell on `bridge` with `lab-host bridge` and test each port. `nc -z` only opens a connection and closes it again, and `-w 3` gives up after three seconds:

```sh
nc -z -v -w 3 192.168.30.10 8080
```

```text
Connection to 192.168.30.10 8080 port [tcp/http-alt] succeeded!
```

Ports `22` and `80` give the same kind of line. A port where nothing listens is refused at once:

```sh
nc -z -v -w 3 192.168.30.10 9999
```

```text
nc: connect to 192.168.30.10 port 9999 (tcp) failed: Connection refused
```

The debug console should not be reachable from other hosts. A firewall can close it while the console keeps running.

## Hooks, chains and policies

Packets for the host itself pass the `input` hook. A chain of type `filter` attached to that hook sees every such packet and checks its rules from top to bottom. The first rule that says `accept` or `drop` decides. A packet that matches no rule gets the policy of the chain: `accept` lets it in, `drop` throws it away without an answer.

![Diagram: a packet for relay enters the input chain; rule 1 accepts loopback traffic, rule 2 accepts replies to known connections, rule 3 accepts new connections to ports 22 and 80; a packet that matches no rule meets the policy drop](images/input-chain.svg)

A safe firewall for a server therefore has a `drop` policy and a few `accept` rules. Three rules are enough here:

- `iif "lo" accept` lets in traffic on the loopback interface `lo`, so programs on the host can still talk to each other.
- `ct state established,related accept` lets in packets of connections that are already known, such as the replies to connections the host opened itself. `ct` stands for connection tracking.
- `tcp dport { 22, 80 } accept` lets in new connections to SSH and the website. The braces hold a set of ports.

## Build the firewall in a safe order

Your own SSH session uses port `22`. If you set the policy to `drop` first, the next packet of your session is dropped and you are locked out. So add the rules first and change the policy last.

On `relay`, create a table in the `inet` family, which covers IPv4 and IPv6 at once:

```sh
sudo nft add table inet lab
```

Add the input chain with the policy `accept` for now:

```sh
sudo nft add chain inet lab input "{ type filter hook input priority filter; policy accept; }"
```

Add the three rules, one command each:

```sh
sudo nft add rule inet lab input iif lo accept
```

```sh
sudo nft add rule inet lab input ct state established,related accept
```

```sh
sudo nft add rule inet lab input tcp dport { 22, 80 } accept
```

Now switch the policy to `drop`:

```sh
sudo nft add chain inet lab input "{ policy drop; }"
```

```sh
sudo nft list ruleset
```

```text
table inet lab {
	chain input {
		type filter hook input priority filter; policy drop;
		iif "lo" accept
		ct state established,related accept
		tcp dport { 22, 80 } accept
	}
}
```

## Test the firewall

From `bridge`, SSH and the website still work:

```sh
nc -z -v -w 3 192.168.30.10 22
```

```text
Connection to 192.168.30.10 22 port [tcp/ssh] succeeded!
```

```sh
curl -sS -m 3 http://192.168.30.10/
```

```text
relay web: ready
```

The debug console no longer answers:

```sh
curl -sS -m 3 http://192.168.30.10:8080/
```

```text
curl: (28) Connection timed out after 3002 milliseconds
```

This is a timeout, not a refusal. With `drop`, the firewall sends no answer at all, so the client waits until it gives up. Compare it with port `9999` before the firewall, which was refused at once. `ping` also stops working, because no rule accepts ICMP packets:

```sh
ping -c 2 192.168.30.10
```

```text
PING 192.168.30.10 (192.168.30.10) 56(84) bytes of data.

--- 192.168.30.10 ping statistics ---
2 packets transmitted, 0 received, 100% packet loss, time 1037ms
```

The console itself still runs. Back on `relay`, it answers on the loopback address, because of the `iif "lo" accept` rule:

```sh
curl -sS -m 3 http://127.0.0.1:8080/
```

```text
relay debug console
```

## Drop or reject

A rule can also refuse a connection with an answer. On `relay`, add a rule that rejects port `8080` with a TCP reset:

```sh
sudo nft add rule inet lab input tcp dport 8080 reject with tcp reset
```

From `bridge`, the client now fails at once:

```text
curl: (7) Failed to connect to 192.168.30.10 port 8080 after 0 ms: Couldn't connect to server
```

`reject` is friendlier to your own users, who get a fast error. `drop` tells a scanner less, because it cannot tell a closed port from a missing host.

## Undo the firewall

List the rules with their handles:

```sh
sudo nft -a list chain inet lab input
```

The output shows `# handle <number>` after each rule. Delete one rule with `sudo nft delete rule inet lab input handle <number>`. To remove the whole firewall, delete the table:

```sh
sudo nft delete table inet lab
```

Rules made with `nft` last until the next reboot. To keep them, write them into `/etc/nftables.conf` and enable the service that loads that file at boot: `sudo systemctl enable nftables`.

> [!NOTE]
> On Fedora and RHEL, firewalld manages nftables for you. A server that should allow only SSH and HTTP gets them with `sudo firewall-cmd --permanent --add-service=ssh --add-service=http` and `sudo firewall-cmd --reload`. Do not mix your own `nft` rules with firewalld rules on the same machine.

> [!TIP]
> **Why this matters for Cloud Native:** a Kubernetes node is a Linux host, and its firewall must keep the ports of the cluster open, such as `6443` for the API server and `10250` for the kubelet. Cloud security groups and Kubernetes NetworkPolicies follow the same idea as this page: a default that blocks, and a short list of allowed ports.

You can now explain how the input chain, its rules and its policy decide about each packet, build a stateful firewall in an order that keeps your SSH session, tell a dropped connection from a refused one, and remove the firewall again.

## Common pitfalls

> [!WARNING]
> - Setting the policy to `drop` before port `22` is allowed locks out every SSH session, including your own.
> - Without `ct state established,related accept`, replies to the connections the host opens itself are dropped, so downloads and DNS lookups fail.
> - Without `iif "lo" accept`, programs on the host cannot reach each other over `127.0.0.1`.
> - A timeout usually means a firewall dropped the packet. A refusal means the packet arrived and nothing listens, or a `reject` rule answered.
