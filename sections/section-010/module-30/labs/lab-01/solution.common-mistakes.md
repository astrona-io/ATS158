---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one or more checks red, or locks you out of `relay`.

## Every check stays red after ufw allow

`ufw` is still inactive. `sudo ufw status` prints `Status: inactive`. Run `sudo ufw enable`.

## ERROR: You need to be root to run this script

You ran `ufw` without `sudo`. Nothing changed. Run the command again with `sudo`.

## ssh relay hangs after you switched on the firewall

Port `22` is not allowed. If your old session is still open, run `sudo ufw allow 22/tcp` in it. If it is closed, you can no longer reach `relay`; start the lab again and allow port `22` before you enable the firewall.

## firewall-on fails with nftables rules that work

Rules typed with `nft` last only until the next reboot. Save them with `sudo nft list ruleset | sudo tee /etc/nftables.conf`, add the line `flush ruleset` at the top so a reload does not double them, and run `sudo systemctl enable nftables`.

## debug-blocked fails although port 8080 is closed

You stopped or disabled `relay-debug`. The task closes the port with the firewall and keeps the service running. Start it again with `sudo systemctl start relay-debug`.
