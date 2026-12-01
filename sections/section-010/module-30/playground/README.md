# A Firewall For SSH And HTTP Playground

Author README for the ungraded playground. The guide is in `docs/overview.md`.

The playground runs one QEMU VM from the `24.04-cks` image of
[qcow2-base-image](https://github.com/astrona-io/qcow2-base-image). The image
reference is set once, in `config.yaml`. `bootstrap/setup.sh` runs inside the
VM as the `astrona` user; the helper functions of
`scripts/ci/lab-files/vm-helpers.sh` are inlined, because astrona copies only
this file into the VM.

The VM itself plays `relay`: the setup adds the veth `lab0`
(`192.168.30.10/24`) in the root namespace, with its peer `enp0s2`
(`192.168.30.20/24`) in the network namespace `bridge`, built by
`/usr/local/sbin/lab-net-up` from the oneshot service `lab-net` at every boot.
Two systemd services run `python3 -m http.server`: `relay-web` on port `80`
(`relay web: ready`) and `relay-debug` on port `8080`
(`relay debug console`). `/usr/local/bin/lab-host bridge` opens a shell as
`student` inside `bridge`. No firewall rules are set, and `ufw` stays
inactive. The start fails when `bridge` cannot reach both pages.

The learner logs in as `student` with `astrona ssh astro-ats-158-playground-010-03`.
`validate.sh` only checks the example state; the playground grades nothing.

Not run end to end yet: the outputs on the pages were captured with the same
tool versions in an Ubuntu 24.04 container, in a network namespace built like
the VM.
