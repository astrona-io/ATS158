# Summary

A firewall decides which packets a host accepts. On Linux, nftables makes that decision in the kernel. Packets for the host pass the `input` hook, where a chain of type `filter` checks its rules from top to bottom. The first rule that accepts or drops decides, and a packet that matches no rule gets the policy of the chain.

A safe server firewall has a `drop` policy and a short list of accepted traffic: loopback (`iif "lo" accept`), replies to known connections (`ct state established,related accept`) and the services it offers (`tcp dport { 22, 80 } accept`). Build it in a safe order: rules first, the `drop` policy last, so your SSH session survives. A dropped connection times out; a refused one fails at once, either because nothing listens or because a `reject` rule answered.

`ufw` writes such a rule set from short commands. `sudo ufw default deny incoming`, `sudo ufw allow 22/tcp` and `sudo ufw allow 80/tcp` prepare it, and `sudo ufw enable` switches it on and keeps it on after a reboot (`ENABLED=yes` in `/etc/ufw/ufw.conf`). Over SSH, `ufw enable` asks for confirmation. `ufw status verbose` shows the defaults and rules, `ufw status numbered` numbers them, `ufw delete allow 80/tcp` removes a rule, and `ufw disable` switches the firewall off.

Key facts to remember:

- Allow port `22` before you switch on any policy that drops.
- Use one tool per machine: `nft`, `ufw` or firewalld, not a mix.
- `nft` rules last until a reboot unless saved to `/etc/nftables.conf` with the `nftables` service enabled; `ufw enable` persists by itself.
- On Fedora and RHEL, firewalld does the job: `firewall-cmd --permanent --add-service=ssh --add-service=http`, then `--reload`.

<!-- astrona:playground:destroy -->
