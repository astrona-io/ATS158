# NAT On A Linux Router Playground

Author README for the ungraded playground. The guide is in `docs/overview.md`.

The playground runs one QEMU VM from the `24.04-cks` image of
[qcow2-base-image](https://github.com/astrona-io/qcow2-base-image). The image
reference is set once, in `config.yaml`. `bootstrap/setup.sh` runs inside the
VM as the `astrona` user; the helper functions of
`scripts/ci/lab-files/vm-helpers.sh` are inlined, because astrona copies only
this file into the VM.

The setup builds three network namespaces, `bridge`, `relay` and `scout`,
with `/usr/local/sbin/lab-net-up`, run at every boot by the oneshot service
`lab-net`. Two veth pairs join `bridge` and `relay` (`192.168.10.0/24`) and
`relay` and `scout` (`192.168.20.0/24`). `relay` forwards, `scout` routes
through `192.168.20.1`, and `bridge` has only its connected route. Two
systemd services run `python3 -m http.server 80` inside a namespace
(`NetworkNamespacePath`): `scout-web` (`scout telemetry: online`, log
`/var/log/scout-web.log`) and `bridge-web` (`bridge public site`, log
`/var/log/bridge-web.log`). `/usr/local/bin/lab-host <host>` opens a shell as
`student` inside one namespace. The start fails when either page does not
answer.

The learner logs in as `student` with `astrona ssh astro-ats-158-playground-010-02`.
`validate.sh` only checks the example state; the playground grades nothing.

Not run end to end yet: the outputs on the pages were captured with the same
tool versions in an Ubuntu 24.04 container, in a network namespace built like
the VM.
