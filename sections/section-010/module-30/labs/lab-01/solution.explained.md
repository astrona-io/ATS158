---
title: Why Each Step Works
order: 1
summary: What each command of the solution changes, and what the checks compare.
---

# Why Each Step Works

This page explains what each command of the solution does and what each check compares. Read it after you finished the lab, or when a check stays red and you want to know why.

## Default deny

`ufw default deny incoming` sets the policy of incoming traffic to drop. Every packet that no rule allows is thrown away without an answer, which is why the request to port `8080` times out instead of being refused. Outgoing traffic stays allowed, and `ufw` always lets the replies of allowed connections back in.

## The allow rules

`ufw allow 22/tcp` and `ufw allow 80/tcp` add one rule each for IPv4 and one for IPv6. Rules stay in files under `/etc/ufw/` and take effect when the firewall is on. Port `8080` gets no rule, so the default drops it. `relay-debug` itself keeps running: traffic on the loopback interface is always allowed, so `curl http://127.0.0.1:8080/` on `relay` still works.

## Enable

`ufw enable` loads the rules into the kernel and writes `ENABLED=yes` to `/etc/ufw/ufw.conf`, so the firewall comes back after every boot. Under the hood, `ufw` builds its rules with the nftables backend of `iptables`: a chain `INPUT` in the table `ip filter` at the `input` hook, with the policy `drop`.

## What the checks compare

Every check first lists the chains of `relay` with `sudo nft -j list chains` and needs an IPv4 or `inet` chain at the `input` hook with the policy `drop`. Without it, every check fails.

- `firewall-on` also needs the firewall to survive a reboot: `ENABLED=yes` in `/etc/ufw/ufw.conf`, or the `nftables` service enabled with `policy drop` in `/etc/nftables.conf`.
- `ssh-allowed` runs `nc -z -w 3 10.10.3.10 22` on `bridge`.
- `http-allowed` runs `curl http://10.10.3.10/` on `bridge` and compares the page with `relay web: ready`.
- `debug-blocked` needs `nc` to port `8080` to fail from `bridge`, and `curl http://127.0.0.1:8080/` on `relay` to still return `relay debug console`.

## The nftables way

A table of your own works too: an `inet` table with an `input` chain at the `input` hook, the rules `iif "lo" accept`, `ct state established,related accept` and `tcp dport { 22, 80 } accept`, then the policy `drop`. Save it to `/etc/nftables.conf` and run `sudo systemctl enable nftables` so it survives a reboot.
