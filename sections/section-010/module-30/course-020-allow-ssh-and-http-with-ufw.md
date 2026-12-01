# Allow SSH And HTTP With ufw

Writing every `nft` rule by hand is exact, but long. Most Ubuntu servers use `ufw`, the uncomplicated firewall, instead. `ufw` turns short commands such as `ufw allow 22/tcp` into a full rule set, including the loopback and connection tracking rules. This page builds the same firewall as the `nft` version: SSH and HTTP open, everything else dropped. Run the `ufw` commands on `relay`, the playground machine itself, and the tests on `bridge`.

If you still have the `inet lab` table from the `nft` practice, delete it first with `sudo nft delete table inet lab`, so that only one tool manages the firewall.

## Check the status

```sh
sudo ufw status
```

```text
Status: inactive
```

`ufw` is installed on Ubuntu but switched off. Every `ufw` command needs root. Without `sudo` it stops with:

```text
ERROR: You need to be root to run this script
```

## Set the default and the rules

The default policy for incoming connections is what happens to a connection that matches no rule. Set it to `deny`:

```sh
sudo ufw default deny incoming
```

```text
Default incoming policy changed to 'deny'
(be sure to update your rules accordingly)
```

Allow SSH. `22/tcp` means TCP port `22`:

```sh
sudo ufw allow 22/tcp
```

```text
Rules updated
Rules updated (v6)
```

`ufw` writes each rule twice, once for IPv4 and once for IPv6. Allow HTTP the same way:

```sh
sudo ufw allow 80/tcp
```

```text
Rules updated
Rules updated (v6)
```

You can also allow an application profile by name. `sudo ufw app list` shows the profiles that installed packages provide:

```text
Available applications:
  OpenSSH
```

`sudo ufw allow OpenSSH` opens the same port as `22/tcp`. Use one of the two, not both.

The firewall is still off. Nothing has changed for the network yet, because the rules only take effect when you enable `ufw`.

## Switch the firewall on

```sh
sudo ufw enable
```

When you run this over SSH, `ufw` asks first:

```text
Command may disrupt existing ssh connections. Proceed with operation (y|n)?
```

Port `22` is allowed, so type `y` and press Enter:

```text
Firewall is active and enabled on system startup
```

`enabled on system startup` means the firewall comes back after a reboot. `ufw` records that as `ENABLED=yes` in `/etc/ufw/ufw.conf`.

## Read the rules

```sh
sudo ufw status verbose
```

```text
Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), disabled (routed)
New profiles: skip

To                         Action      From
--                         ------      ----
22/tcp                     ALLOW IN    Anywhere
80/tcp                     ALLOW IN    Anywhere
22/tcp (v6)                ALLOW IN    Anywhere (v6)
80/tcp (v6)                ALLOW IN    Anywhere (v6)
```

The third line shows the defaults: incoming connections are denied, outgoing connections are allowed, and forwarded traffic (`routed`) is not handled by `ufw`.

## Test the firewall

From `bridge`, SSH and the website answer, and the debug console times out:

```sh
curl -sS -m 3 http://192.168.30.10/
```

```text
relay web: ready
```

```sh
curl -sS -m 3 http://192.168.30.10:8080/
```

```text
curl: (28) Connection timed out after 3002 milliseconds
```

`ufw` writes its rules into nftables, through the `iptables` commands. On `relay`, `sudo nft list chain ip filter INPUT` shows the input chain it built: the policy `drop` and jumps to the chains of `ufw`, such as `ufw-before-input`. The output is long and shortened here. The `ufw` chains also accept ping requests, so `ping` from `bridge` keeps working.

## Change and remove rules

`status numbered` puts a number in front of each rule:

```sh
sudo ufw status numbered
```

```text
Status: active

     To                         Action      From
     --                         ------      ----
[ 1] 22/tcp                     ALLOW IN    Anywhere
[ 2] 80/tcp                     ALLOW IN    Anywhere
[ 3] 22/tcp (v6)                ALLOW IN    Anywhere (v6)
[ 4] 80/tcp (v6)                ALLOW IN    Anywhere (v6)
```

Delete a rule by repeating it after `delete`. This removes both the IPv4 and the IPv6 rule:

```sh
sudo ufw delete allow 80/tcp
```

```text
Rule deleted
Rule deleted (v6)
```

Add it back while the firewall is active, and `ufw` answers differently than before:

```sh
sudo ufw allow 80/tcp
```

```text
Rule added
Rule added (v6)
```

To switch the firewall off and keep it off after a reboot:

```sh
sudo ufw disable
```

```text
Firewall stopped and disabled on system startup
```

`sudo ufw --force reset` removes every rule and switches the firewall off. It first copies the old rule files to backups such as `/etc/ufw/user.rules.20261201_122042`; your names carry your own date and time.

> [!NOTE]
> Fedora and RHEL do not ship `ufw`. They use firewalld, which has the same idea with zones and services: `sudo firewall-cmd --permanent --add-service=ssh --add-service=http`, then `sudo firewall-cmd --reload`. `sudo firewall-cmd --list-all` shows the result.

> [!TIP]
> **Why this matters for cloud native:** the nodes of a Kubernetes cluster often run a host firewall like this one, and a missing rule is a common reason why a node cannot join or a NodePort service does not answer. Container tools also write their own rules: Docker adds forwarding and NAT rules that bypass the input rules of `ufw`, so a published container port can stay open even with `default deny incoming`.

You can now set up `ufw` with a deny default and rules for SSH and HTTP, switch it on safely over SSH, read and number its rules, delete and add rules, and switch it off again.

## Common pitfalls

> [!WARNING]
> - Run `sudo ufw allow 22/tcp` before `sudo ufw enable`. Enabling a deny default without it locks out SSH.
> - Do not mix `ufw` with your own `nft` tables. Both decide about the same packets, and a `drop` in either one wins.
> - `ufw status` shows rules only while the firewall is active. While it is inactive, it prints `Status: inactive` even if rules exist.
> - Without `sudo`, `ufw` stops with `ERROR: You need to be root to run this script`.
