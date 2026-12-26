"""Reject private node material in working files, the index and all local Git objects."""
import argparse
from collections import Counter
import ipaddress
from pathlib import Path
import re
import subprocess

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--root', type=Path, default=Path(__file__).resolve().parents[1])
ROOT = parser.parse_args().root.resolve()
GIT = ['git', '-c', f'safe.directory={ROOT}']
allowed_dns = {'1.1.1.1', '8.8.8.8', '9.9.9.9'}
# Former site-local range and six non-public IPv4 networks under RFC 6052.
nonpublic_deny_cidrs = {
    b'fec0::/10',
    b'64:ff9b::a00:0/104', b'64:ff9b::6440:0/106', b'64:ff9b::7f00:0/104',
    b'64:ff9b::a9fe:0/112', b'64:ff9b::ac10:0/108', b'64:ff9b::c0a8:0/112',
}
allowed_uuid = {'00000000-0000-4000-8000-000000000000', '01234567-89ab-cdef-0123-456789abcdef'}
private_suffixes = {'.uri', '.pem', '.key', '.pub', '.p12', '.pfx'}
failures = set()


def git(*args):
    return subprocess.check_output([*GIT, *args], cwd=ROOT)


def inspect_bytes(data, location):
    # Patterns use bytes so a binary file cannot bypass the credential checks.
    categories = set()
    for match in re.finditer(rb'(?<![\d.])(?:\d{1,3}\.){3}\d{1,3}(?![\d.])', data):
        try:
            address = ipaddress.ip_address(match[0].decode('ascii'))
        except ValueError:
            continue
        if address.is_global and not address.is_multicast and str(address) not in allowed_dns:
            categories.add('public IPv4 literal')
    for match in re.finditer(rb'(?<![0-9A-Za-z:])(?:[0-9A-Fa-f]{0,4}:){2,}[0-9A-Fa-f:.]*', data):
        try:
            address = ipaddress.ip_address(match[0].decode('ascii'))
        except ValueError:
            continue
        if address.version == 6 and address.is_global and not address.is_multicast:
            prefix = re.match(rb'/[0-9]{1,3}(?![0-9])', data[match.end():match.end()+5])
            if prefix and match[0] + prefix[0] in nonpublic_deny_cidrs:
                continue
            categories.add('public IPv6 literal')
    for match in re.finditer(rb'[A-Za-z0-9_.+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}', data):
        literal = match[0].decode('ascii')
        if not (literal.endswith('@users.noreply.github.com') or literal in {'noreply@github.com', 'support@github.com'} or literal.endswith('@example.com')):
            categories.add('nonexample email literal')
    for match in re.finditer(rb'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b', data):
        if match[0].decode('ascii').lower() not in allowed_uuid:
            categories.add('unexplained UUID literal')
    patterns = [
        (rb'[A-Za-z]:[\\/]Users[\\/][A-Za-z0-9_. -]+[\\/]', 'personal Windows profile path'),
        (rb'vless://[0-9a-fA-F-]{36}@', 'populated share URI'),
        (rb'[A-Za-z0-9_-]{1000,}', 'generated key material'),
        (rb'-----BEGIN (?:OPENSSH |RSA |EC )?PRIVATE KEY-----', 'private key file'),
        (rb'["\']privateKey["\']\s*:\s*["\'][A-Za-z0-9_-]{43}["\']', 'populated private key'),
    ]
    for pattern, label in patterns:
        if re.search(pattern, data):
            categories.add(label)
    for category in categories:
        failures.add(f'{location}: {category}; value withheld')


def inspect_path(name, location):
    path = Path(name)
    if path.suffix.lower() in private_suffixes or path.name.startswith(('id_rsa', 'id_ed25519')):
        failures.add(f'{location}: private operational file type')
    if any(part in {'private', 'secrets', 'node-data', 'node-exports'} for part in path.parts):
        failures.add(f'{location}: private operational directory')


# Untracked source/documents must pass before they can accidentally enter an archive.
paths = set(filter(None, git('ls-files', '--cached', '--others', '--exclude-standard', '-z').decode('utf-8').split('\0')))
for name in sorted(paths):
    location = f'working file {name}'
    inspect_path(name, location)
    path = ROOT / name
    if path.is_file():
        inspect_bytes(path.read_bytes(), location)

# Inspect index blobs rather than assuming they match the current working files.
for item in filter(None, git('ls-files', '--stage', '-z').split(b'\0')):
    meta, raw_name = item.split(b'\t', 1)
    mode, oid, stage = meta.decode('ascii').split()
    name = raw_name.decode('utf-8')
    inspect_path(name, f'index file {name}')
    if mode != '160000':
        inspect_bytes(git('cat-file', 'blob', oid), f'index file {name}')

# Include branches, tags, reflogs, tool snapshots and even unreachable objects.
proc = subprocess.Popen([*GIT, 'cat-file', '--batch-all-objects', '--batch'], cwd=ROOT, stdout=subprocess.PIPE)
counts = Counter()
while header := proc.stdout.readline():
    oid, kind, length = header.decode('ascii').split()
    data = proc.stdout.read(int(length))
    if proc.stdout.read(1) != b'\n':
        raise SystemExit('Git object stream was truncated')
    counts[kind] += 1
    if kind in {'blob', 'commit', 'tag'}:
        inspect_bytes(data, f'Git {kind} {oid}')
if proc.wait() != 0:
    raise SystemExit('Git object scan failed')
if failures:
    raise SystemExit('\n'.join(sorted(failures)))
print(f'PASS privacy: {len(paths)} working paths, index blobs and {sum(counts.values())} Git objects; sensitive values withheld')
