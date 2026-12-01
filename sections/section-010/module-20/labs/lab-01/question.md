# Publish An Inner Web Server Through A Linux Router

`scout` runs a web server on `10.20.2.10:80`. Clients on `10.10.2.0/24`, such as `bridge`, can reach only `relay` at `10.10.2.1`. `scout` must keep its current routes. You work on `bridge`; reach the other VMs with `ssh relay` and `ssh scout`.

1. Make `relay` forward IPv4 packets.
2. On `relay`, forward TCP port `8080` of `10.10.2.1` to `10.20.2.10:80` with nftables.
3. On `relay`, make the web server of `scout` see `10.20.2.1` as the client of forwarded requests.

You are done when `curl http://10.10.2.1:8080/` on `bridge` returns `scout telemetry: online` and `astrona submit --watch` shows every check passing. Do not change routes on `scout`, and do not change the `10.30.2.0/24` network or the first network card of any VM.
