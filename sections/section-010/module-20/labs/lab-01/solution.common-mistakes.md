---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one or more checks red. The fix is always one or two commands.

## curl on bridge times out

Two causes give a timeout. Forwarding is off on `relay`: check it with `sysctl net.ipv4.ip_forward`. Or the masquerade rule is missing, so `scout` replies through its own default gateway. List the rules on `relay` with `sudo nft list ruleset` and look for both chains.

## curl on bridge is refused at once

The `dnat` rule does not match. Check that it names `ip daddr 10.10.2.1` and `tcp dport 8080`, the address and port the client uses, and that its chain has `type nat hook prerouting`.

## Error: Could not process rule: No such file or directory

The table or the chain named in `nft add rule` does not exist yet, or its name is spelled differently. Create the table and the chain first, then add the rule.

## The log on scout shows 10.10.2.10

The forward works, but `scout` saw the real client. That happens when `scout` has a route back through `relay`, which the task forbids, and there is no masquerade rule. Remove any route you added on `scout` and add the masquerade rule on `relay`.

## You tested on relay

`curl http://10.10.2.1:8080/` on `relay` itself is refused, because connections that `relay` opens skip the `prerouting` hook. Test from `bridge`.
