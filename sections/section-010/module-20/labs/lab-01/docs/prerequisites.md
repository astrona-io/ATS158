# Prerequisites

Use astrona and a terminal. Every command runs in a shell on the lab VM (virtual machine), not on your own computer.

Open a shell on the lab VM and move into the lab folder:

```sh
astrona ssh astro-ats-158-lab-010-02-01-bridge
cd ~/nat-158-010-02-01
```

You are logged in as the `student` user on `bridge`, who can use `sudo`. Reach the other VMs from there with `ssh relay` and `ssh scout`, and type `exit` to come back. Every VM runs Ubuntu 24.04 with iproute2 6.1.0, nftables 1.0.9 and curl 8.5.0. The names of the network cards differ per VM; find them by their addresses. Never remove the addresses or routes of the `10.30.2.0/24` network or of the first network card, because SSH runs through them.
