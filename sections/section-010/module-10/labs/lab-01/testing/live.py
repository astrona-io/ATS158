# The lab's own checks. check.py runs this file on bridge, the grading VM,
# with wants(), on_vm() and ip_json() defined. The names of the network cards
# differ per VM, so every check matches routes by network and gateway.
import json


def remote(vm, script):
    """stdout of a command on another lab VM; a failed check when SSH fails."""
    result = on_vm(vm, script)
    assert result.returncode != 255, 'Cannot reach ' + vm + ' over SSH; keep the 10.30.1.0/24 network as it was'
    return result.stdout


def gateway(routes):
    return [r.get('gateway') for r in routes]


if wants('route-on-scout'):
    routes = json.loads(remote('scout', 'ip -j route show 10.20.1.0/24') or '[]')
    assert '10.10.1.1' in gateway(routes), 'scout has no route to 10.20.1.0/24 through 10.10.1.1'

if wants('route-on-bridge'):
    assert '10.20.1.1' in gateway(ip_json('route', 'show', '10.10.1.0/24')), \
        'bridge has no route to 10.10.1.0/24 through 10.20.1.1'

if wants('forwarding-on-relay'):
    assert remote('relay', 'sysctl -n net.ipv4.ip_forward').strip() == '1', 'relay does not forward IPv4 packets'

if wants('end-to-end'):
    hops = command(['ip', '-j', 'route', 'get', '10.10.1.10']).stdout
    assert '"gateway":"10.20.1.1"' in hops.replace(' ', ''), 'bridge does not send traffic for scout through relay'
    result = command(['ping', '-c', '2', '-W', '2', '10.10.1.10'], success=False)
    assert result.returncode == 0, 'bridge gets no reply from 10.10.1.10'
