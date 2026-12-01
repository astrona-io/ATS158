# Starting Environment

The lab has two Ubuntu 24.04 VMs on the network `10.10.3.0/24`: `relay` (`10.10.3.10`) and `bridge` (`10.10.3.20`). `relay` runs SSH on port `22`, the website `relay-web` on port `80` and the debug console `relay-debug` on port `8080`, all on every address. `ufw` is installed but inactive, and the `nftables` service is disabled, so `relay` accepts every connection.

Lock `relay` down so that only SSH and the website answer other hosts.
