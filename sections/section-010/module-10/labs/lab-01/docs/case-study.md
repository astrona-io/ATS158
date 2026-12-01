# Starting Environment

The lab has three Ubuntu 24.04 VMs with iproute2 6.1.0. `scout` has `10.10.1.10/24`, `bridge` has `10.20.1.10/24`, and `relay` has `10.10.1.1/24` and `10.20.1.1/24`. IP forwarding is off on every VM, and no VM has a route to the network it is not connected to. `scout` and `bridge` also share the network `10.30.1.0/24`, which carries only SSH between them.

Add the two routes and switch on forwarding, so that `bridge` reaches `scout` through `relay`.
