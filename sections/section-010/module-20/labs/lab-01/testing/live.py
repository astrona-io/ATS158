# The lab's own checks. check.py runs this file on bridge, the grading VM,
# with wants(), command() and on_vm() defined.
PAGE = 'scout telemetry: online'


def remote(vm, script):
    """stdout of a command on another lab VM; a failed check when SSH fails."""
    result = on_vm(vm, script)
    assert result.returncode != 255, 'Cannot reach ' + vm + ' over SSH; keep the 10.30.2.0/24 network as it was'
    return result.stdout


def forwarded_page():
    """The page that port 8080 of relay returns to bridge."""
    result = command(['curl', '-sS', '-m', '5', 'http://10.10.2.1:8080/'], success=False, timeout=10)
    assert result.returncode == 0 and result.stdout.strip() == PAGE, \
        'http://10.10.2.1:8080/ does not return the page of scout to bridge'


if wants('ip-forwarding'):
    assert remote('relay', 'sysctl -n net.ipv4.ip_forward').strip() == '1', 'relay does not forward IPv4 packets'

if wants('port-forward'):
    forwarded_page()

if wants('source-nat'):
    forwarded_page()
    last = remote('scout', 'sudo tail -n 1 /var/log/scout-web.log').strip()
    assert last.startswith('10.20.2.1 '), 'scout-web did not see 10.20.2.1 as the client of the forwarded request'
