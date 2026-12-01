# Lock Down A Server To SSH And HTTP

`relay` (`10.10.3.10`) has no firewall. It runs SSH on port `22`, its website on port `80`, and the debug console `relay-debug` on port `8080`. You work on `bridge` (`10.10.3.20`); reach `relay` with `ssh relay`.

1. On `relay`, set up a firewall that drops incoming traffic by default. Use `ufw` or nftables.
2. Allow incoming TCP connections to ports `22` and `80`.
3. Close port `8080` to other hosts while `relay-debug` keeps running.
4. Make the firewall come back after a reboot.

You are done when `astrona submit --watch` shows every check passing. Keep port `22` open at every step, and do not stop or change the services on `relay`.
