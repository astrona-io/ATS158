# Routes Between Three Hosts Playground

Author README for the ungraded playground. The guide is in `docs/overview.md`.

The playground runs one QEMU VM from the `24.04-cks` image of
[qcow2-base-image](https://github.com/astrona-io/qcow2-base-image). The image
reference is set once, in `config.yaml`. `bootstrap/setup.sh` runs inside the
VM as the `astrona` user; the helper functions of
`scripts/ci/lab-files/vm-helpers.sh` are inlined, because astrona copies only
this file into the VM.

The setup builds three network namespaces, `bridge`, `relay` and `scout`,
with `/usr/local/sbin/lab-net-up`, run at every boot by the oneshot service
`lab-net`. Each namespace has a dummy `enp0s1` (`10.0.2.15/24`, default route
via `10.0.2.2`), standing in for the user network card of a lab VM. Two veth
pairs join `bridge` and `relay` (`192.168.10.0/24`) and `relay` and `scout`
(`192.168.20.0/24`). IP forwarding is off in every namespace.
`/usr/local/bin/lab-host <host>` opens a shell as `student` inside one
namespace. The start fails when `relay` cannot ping both neighbours.

The learner logs in as `student` with `astrona ssh astro-ats-158-playground-010-01`.
`validate.sh` only checks the example state; the playground grades nothing.

Not run end to end yet: the outputs on the pages were captured with the same
tool versions in an Ubuntu 24.04 container, in a network namespace built like
the VM.
