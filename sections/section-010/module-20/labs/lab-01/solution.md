# Publish An Inner Web Server Through A Linux Router — Solution

You solve this lab with `sysctl`, `nft`, `curl` and `ssh`. Keep `astrona submit --watch` running in a second terminal on `bridge`: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

The outputs below were captured on test machines. Times differ in every run.

## Step 1: confirm the problem

On `bridge`, ask port `8080` of `relay` for a page:

```sh
curl -sS -m 3 http://10.10.2.1:8080/
```

```text
curl: (7) Failed to connect to 10.10.2.1 port 8080 after 0 ms: Couldn't connect to server
```

Nothing listens on port `8080` of `relay`.

## Step 2: switch on forwarding (check `ip-forwarding`)

Open a shell on `relay`. Every command up to step 5 runs there:

```sh
ssh relay
```

```sh
sudo sysctl -w net.ipv4.ip_forward=1
```

```text
net.ipv4.ip_forward = 1
```

## Step 3: add the port forward

Create a NAT table and a chain at the `prerouting` hook:

```sh
sudo nft add table ip nat
```

```sh
sudo nft add chain ip nat prerouting "{ type nat hook prerouting priority dstnat; }"
```

Add the rule. It matches by the address of `relay` on the outer network, so you do not need the name of its network card:

```sh
sudo nft add rule ip nat prerouting ip daddr 10.10.2.1 tcp dport 8080 dnat to 10.20.2.10:80
```

From `bridge`, the request now times out instead of being refused:

```text
curl: (28) Connection timed out after 3002 milliseconds
```

The request reaches `scout`, but `scout` sends its reply to its own default gateway, not to `relay`.

## Step 4: add source NAT for the forwarded traffic

Back on `relay`, add a chain at the `postrouting` hook and a masquerade rule for traffic to the web server of `scout`:

```sh
sudo nft add chain ip nat postrouting "{ type nat hook postrouting priority srcnat; }"
```

```sh
sudo nft add rule ip nat postrouting ip daddr 10.20.2.10 tcp dport 80 masquerade
```

```sh
sudo nft list ruleset
```

```text
table ip nat {
	chain prerouting {
		type nat hook prerouting priority dstnat; policy accept;
		ip daddr 10.10.2.1 tcp dport 8080 dnat to 10.20.2.10:80
	}

	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		ip daddr 10.20.2.10 tcp dport 80 masquerade
	}
}
```

Type `exit` to come back to `bridge`.

## Step 5: test the forward (checks `port-forward` and `source-nat`)

On `bridge`:

```sh
curl -sS -m 3 http://10.10.2.1:8080/
```

```text
scout telemetry: online
```

Read the client address in the log on `scout`:

```sh
ssh scout sudo tail -n 1 /var/log/scout-web.log
```

```text
10.20.2.1 - - [01/Dec/2026 12:34:49] "GET / HTTP/1.1" 200 -
```

`scout` sees `relay` at `10.20.2.1` as the client.

## Step 6: submit

When `astrona submit --watch` shows every check passing, stop it with Ctrl+C and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

To undo the work, run `sudo nft delete table ip nat` and `sudo sysctl -w net.ipv4.ip_forward=0` on `relay`.

## Common pitfalls

> [!WARNING]
> - Test the forward from `bridge`. A `curl` on `relay` itself skips the `prerouting` hook and is refused.
> - Without the masquerade rule, the forward times out, because `scout` replies through its own default gateway.
> - The `dnat` rule belongs in a `prerouting` chain. In a `postrouting` chain, `nft` refuses it with `Operation not supported`.
