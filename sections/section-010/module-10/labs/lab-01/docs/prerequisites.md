# Prerequisites

Use astrona and a terminal. Every command runs in a shell on the lab VM (virtual machine), not on your own computer.

Open a shell on the lab VM and move into the lab folder:

```sh
astrona ssh astro-ats-158-lab-010-01-01-bridge
cd ~/routes-158-010-01-01
```

You are logged in as the `student` user on `bridge`, who can use `sudo`. Reach the other VMs from there with `ssh relay` and `ssh scout`, and type `exit` to come back. Every VM runs Ubuntu 24.04 with iproute2 6.1.0. The names of the network cards differ per VM; find them by their addresses. Never remove the addresses or routes of the `10.30.1.0/24` network or of the first network card, because SSH runs through them.
