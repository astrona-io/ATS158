# Firewalls

Every server listens on some ports that the world should reach, such as SSH on port `22` and a website on port `80`, and often on others that it should not, such as a debug console. A firewall decides, packet by packet, which connections a host accepts. This module shows how a Linux firewall makes that decision and how to write a small, safe rule set that keeps SSH and HTTP open and closes everything else.

You use two tools. `nft` writes rules for nftables, the packet filter inside the Linux kernel. `ufw`, the uncomplicated firewall of Ubuntu, writes the same kind of rules for you from short commands. You test every rule from a second host with `nc` and `curl`.

## What you will learn

After this module, you can:

- explain the input hook, the policy of a chain, and why the order of rules matters;
- explain stateful filtering and why replies need the rule `ct state established,related accept`;
- write an nftables rule set that allows SSH and HTTP and drops everything else;
- set up the same firewall with `ufw`, keep it across reboots, and change or remove its rules;
- tell a dropped connection from a refused one.

## How the module is laid out

You start with **How A Firewall Decides**, which builds a firewall from single `nft` rules and shows what each rule changes. **Allow SSH And HTTP With ufw** builds the same firewall with `ufw`, the tool most Ubuntu servers use. A graded lab follows: you lock down a server so that only SSH and its website stay reachable.

## Before you start

You should know what a port is, how to list listening ports with `ss -tln`, and how to test a port from another host with `nc -z` or `curl`. Every `nft` and `ufw` command needs `sudo`.

> [!WARNING]
> A firewall can lock you out of a machine you reach over SSH. On every machine you change, make sure port `22` is allowed before you switch on a policy that drops everything else.

## Your playground

Your playground is one Ubuntu 24.04 virtual machine. The machine itself plays the server `relay`. Its interface `lab0` has the address `192.168.30.10`, and it runs three servers: SSH on port `22`, the website `relay-web` on port `80`, which answers `relay web: ready`, and the debug console `relay-debug` on port `8080`, which answers `relay debug console`. It has no firewall rules yet.

The machine also holds a second practice host, `bridge`, a network namespace with the address `192.168.30.20`. Use it to test your rules from outside. Open a shell on it with `lab-host bridge`, and type `exit` to come back to `relay`.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
