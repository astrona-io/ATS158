# NAT And Port Forwarding

Most hosts in homes, offices and clouds have private addresses that the internet does not route. They still reach the internet, and some of them still serve the internet. Both work because a router rewrites the addresses of the packets it passes. This rewriting is called network address translation (NAT). This module shows the two kinds of NAT you meet most often and how to write them on a Linux router.

You use `nft`, the command-line tool of nftables, the packet filter of the Linux kernel. You build a NAT table, add rules that rewrite the source or the destination of packets, list the rules, and remove them again. You test every rule with `curl` and read the log of a web server to see which address it saw.

## What you will learn

After this module, you can:

- name the private address ranges and explain why the internet does not route them;
- explain source NAT and masquerading, and write a masquerade rule with nftables;
- explain destination NAT and port forwarding, and forward a port of a router to a host behind it;
- explain why port forwarding sometimes also needs source NAT;
- read, change and delete nftables tables, chains and rules.

## How the module is laid out

You start with **Source NAT And Masquerading**, which lets the hosts of a private network reach another network through one address of the router. **Port Forwarding With nftables** goes the other way: it lets a host outside reach a web server behind the router. A graded lab follows: you publish an inner web server through a Linux router.

## Before you start

You should know how a host picks a route with `ip route`, what a default gateway is, and that a Linux router needs `net.ipv4.ip_forward` set to `1`. You should also know what a port is: a number that names one program on a host, such as `80` for a web server. Every `nft` command needs `sudo`.

## Your playground

Your playground is one Ubuntu 24.04 virtual machine that holds three small practice hosts, each a network namespace with its own interfaces, addresses and routes. `relay` is a router with IP forwarding switched on. Its interface `enp0s2` (address `192.168.10.1`) faces `bridge` (`192.168.10.10`) on the outer network, and its interface `enp0s3` (address `192.168.20.1`) faces `scout` (`192.168.20.10`) on the inner, private network. `scout` uses `relay` as its default gateway. `bridge` has no route to the inner network, like a host on the internet.

Each of `bridge` and `scout` runs a small web server on port `80`. The server on `scout` answers `scout telemetry: online`, and the server on `bridge` answers `bridge public site`. Each writes one line per request to a log file: `/var/log/scout-web.log` and `/var/log/bridge-web.log`.

To work on one host, open a shell on it with `lab-host`, for example `lab-host relay`. Every command then runs on that host. Type `exit` to leave.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
