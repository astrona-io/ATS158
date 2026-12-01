# Prerequisites

Use astrona and a terminal. Every command runs in a shell on the lab VM (virtual machine), not on your own computer.

Open a shell on the lab VM and move into the lab folder:

```sh
astrona ssh astro-ats-158-lab-010-03-01-bridge
cd ~/firewall-158-010-03-01
```

You are logged in as the `student` user on `bridge`, who can use `sudo`. Reach `relay` from there with `ssh relay`, and type `exit` to come back. Both VMs run Ubuntu 24.04 with nftables 1.0.9, ufw 0.36.2, curl 8.5.0 and netcat-openbsd 1.226. Keep port `22` open on `relay` at every step, because the lab and your own work reach it over SSH.
