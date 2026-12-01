# The lab's own checks. check.py runs this file on bridge, the grading VM,
# with wants(), command() and on_vm() defined. Every outcome first needs an
# active firewall on relay, so an untouched lab fails every check.
import json

RELAY = '10.10.3.10'


def remote(script):
    """stdout of a command on relay; a failed check when SSH fails."""
    result = on_vm('relay', script)
    assert result.returncode != 255, 'Cannot reach relay over SSH; port 22 must stay open'
    return result.stdout


def firewall_active():
    """relay has an IPv4 input chain whose policy is drop (nft or ufw)."""
    chains = json.loads(remote('sudo nft -j list chains') or '{}').get('nftables', [])
    assert any(entry.get('chain', {}).get('hook') == 'input' and entry['chain'].get('policy') == 'drop'
               and entry['chain'].get('family') in ('ip', 'inet') for entry in chains), \
        'relay has no input chain that drops unmatched traffic'


def port_open(port):
    return command(['nc', '-z', '-w', '3', RELAY, str(port)], success=False, timeout=10).returncode == 0


if wants('firewall-on'):
    firewall_active()
    state = remote('grep -x ENABLED=yes /etc/ufw/ufw.conf; systemctl is-enabled nftables; '
                   'sudo grep -c "policy drop" /etc/nftables.conf').split()
    kept = 'ENABLED=yes' in state or ('enabled' in state and state[-1] not in ('0', 'enabled', 'disabled'))
    assert kept, 'The firewall of relay is not set to come back after a reboot'

if wants('ssh-allowed'):
    firewall_active()
    assert port_open(22), 'Port 22 of relay does not answer bridge'

if wants('http-allowed'):
    firewall_active()
    page = command(['curl', '-sS', '-m', '5', 'http://' + RELAY + '/'], success=False, timeout=10).stdout.strip()
    assert page == 'relay web: ready', 'The website of relay does not answer bridge'

if wants('debug-blocked'):
    firewall_active()
    assert not port_open(8080), 'Port 8080 of relay still answers bridge'
    local = remote('curl -fsS -m 3 http://127.0.0.1:8080/').strip()
    assert local == 'relay debug console', 'relay-debug no longer runs on relay; keep the service running'
