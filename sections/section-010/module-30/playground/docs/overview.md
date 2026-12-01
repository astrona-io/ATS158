# Guided Practice: A Firewall For SSH And HTTP

This is a playground, not a lab. Nothing is graded. Use it to follow the commands on the module pages: build a firewall with `nft` and with `ufw`, test it from a second host, and remove it again.

## Starting state

The virtual machine runs Ubuntu 24.04 with the usual network tools. You are logged in as the user `student`. The machine itself plays the server `relay`. Its interface `lab0` has the address `192.168.30.10`, and it runs SSH on port `22`, the website `relay-web` on port `80` (`relay web: ready`) and the debug console `relay-debug` on port `8080` (`relay debug console`). It has no firewall rules, and `ufw` is inactive.

The machine also holds the practice host `bridge`, a network namespace with the address `192.168.30.20`. Open a shell on it with `lab-host bridge` to test your rules from outside, and type `exit` to come back to `relay`.

Your own SSH session reaches the machine on port `22`. Allow that port before you switch on any policy that drops.

## Suggested exercises

1. On `relay`, list the listening ports with `ss -tln`.
2. On `bridge`, test ports `22`, `80`, `8080` and `9999` of `192.168.30.10` with `nc -z -v -w 3`.
3. On `relay`, build the `inet lab` table with the three accept rules, then set the policy to `drop`, and test again from `bridge`.
4. On `relay`, delete the `inet lab` table and build the same firewall with `ufw`.
5. Read the rules with `sudo ufw status numbered`, delete the rule for port `80`, and see the website stop answering on `bridge`.

Nothing you do here can break a lab. If you lock yourself out, end the playground and start it again.
