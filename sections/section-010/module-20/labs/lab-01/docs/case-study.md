# Starting Environment

The lab has three Ubuntu 24.04 VMs with nftables 1.0.9. `bridge` has `10.10.2.10/24` on the outer network. `relay` has `10.10.2.1/24` there and `10.20.2.1/24` on the inner network, where `scout` has `10.20.2.10/24`. IP forwarding is off, and `relay` has no NAT rules. `scout` runs the web server `scout-web` on `10.20.2.10:80`, which logs each request to `/var/log/scout-web.log`, and its default route leaves through its first network card, not through `relay`. `scout` and `bridge` also share the network `10.30.2.0/24`, which carries only SSH between them.

Publish the web server of `scout` on port `8080` of `relay`.
