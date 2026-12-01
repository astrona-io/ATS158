# Lock Down A Server To SSH And HTTP — Solution

You solve this lab with `ufw`, `curl`, `nc` and `ssh`. Keep `astrona submit --watch` running in a second terminal on `bridge`: it grades the lab again and again while you work and records nothing. Each check passes as you finish its task.

The outputs below were captured on test machines. Times differ in every run.

## Step 1: confirm the problem

On `bridge`, ask the debug console of `relay` for a page:

```sh
curl -sS -m 3 http://10.10.3.10:8080/
```

```text
relay debug console
```

Every host on the network can reach it.

## Step 2: set the default and allow SSH and HTTP

Open a shell on `relay`. Every command up to step 3 runs there:

```sh
ssh relay
```

Drop incoming traffic by default. `ufw` is still off, so nothing changes yet:

```sh
sudo ufw default deny incoming
```

```text
Default incoming policy changed to 'deny'
(be sure to update your rules accordingly)
```

Allow SSH before you switch the firewall on:

```sh
sudo ufw allow 22/tcp
```

```text
Rules updated
Rules updated (v6)
```

```sh
sudo ufw allow 80/tcp
```

```text
Rules updated
Rules updated (v6)
```

## Step 3: switch the firewall on (all checks)

```sh
sudo ufw enable
```

`ufw` warns that the command may disrupt SSH connections and asks to proceed. Port `22` is allowed, so type `y` and press Enter:

```text
Firewall is active and enabled on system startup
```

The words "enabled on system startup" mean `ufw` comes back after a reboot. Check the rules:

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

The debug console still answers on `relay` itself:

```sh
curl -sS -m 3 http://127.0.0.1:8080/
```

```text
relay debug console
```

Type `exit` to come back to `bridge`.

## Step 4: test from bridge

```sh
nc -z -v -w 3 10.10.3.10 22
```

```text
Connection to 10.10.3.10 22 port [tcp/ssh] succeeded!
```

```sh
curl -sS -m 3 http://10.10.3.10/
```

```text
relay web: ready
```

```sh
curl -sS -m 3 http://10.10.3.10:8080/
```

```text
curl: (28) Connection timed out after 3002 milliseconds
```

## Step 5: submit

When `astrona submit --watch` shows every check passing, stop it with Ctrl+C and run `astrona submit`. This grades the lab for real, ends the attempt and removes the lab.

To undo the work, run `sudo ufw disable` on `relay`.

## Common pitfalls

> [!WARNING]
> - Allow port `22` before `sudo ufw enable`. Without that rule, the firewall cuts your SSH session to `relay`.
> - `ufw default deny incoming` and `ufw allow` do nothing until `ufw enable`.
> - Do not stop `relay-debug` to close port `8080`. The task wants the service running and the port closed by the firewall.
