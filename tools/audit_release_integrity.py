# -*- coding: utf-8 -*-
"""RC623: zero-dependency release evidence integrity auditor.

Reads a final evidence manifest, then RECOMPUTES SHA-256 and byte sizes of:
  * release/<hap> against manifest sha/hapBytes;
  * every manifest.shots[] file under --verify against sha256/bytes;
  * optional verify/finalGatesSha256 against the named final gates report.
It also checks the named gates report contains GATES PASS 51/51.
Read-only: no product, HAP, DICT, evidence or docs are modified.

Usage:
  python -X utf8 tools/audit_release_integrity.py --manifest <json> [--verify <dir>]
Exit 0 only when every present artifact verifies and gates pass; otherwise 1.
"""
import argparse
import hashlib
import io
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def digest(path):
    h = hashlib.sha256()
    with io.open(path, 'rb') as f:
        while True:
            b = f.read(1024 * 1024)
            if not b:
                break
            h.update(b)
    return h.hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--manifest', required=True)
    ap.add_argument('--verify', default='')
    args = ap.parse_args()
    verify = args.verify or os.path.dirname(os.path.abspath(args.manifest))
    checks = []
    with io.open(args.manifest, encoding='utf-8') as f:
        ev = json.load(f)
    hap = os.path.join(ROOT, 'release', ev['hap'])
    size = os.path.getsize(hap)
    sha = digest(hap)
    checks.append(('HAP ' + ev['sha'], size == ev['hapBytes'] and sha == ev['sha'].lower(),
                   '%d bytes sha256=%s' % (size, sha)))
    shots = ev.get('shots', [])
    checks.append(('screenshots declared nonempty', len(shots) > 0, '%d files' % len(shots)))
    for shot in shots:
        p = os.path.join(verify, shot['name'])
        okfile = os.path.isfile(p)
        sz = os.path.getsize(p) if okfile else -1
        sh = digest(p) if okfile else ''
        checks.append(('shot ' + shot['name'], okfile and sz == shot['bytes'] and sh == shot['sha256'].lower(),
                       '%d bytes sha256=%s' % (sz, sh)))
    gfile = ev.get('finalGatesFile', '')
    gsha = ev.get('finalGatesSha256', '')
    if gfile and gsha:
        gp = os.path.join(verify, gfile)
        okfile = os.path.isfile(gp)
        gs = digest(gp) if okfile else ''
        text = io.open(gp, encoding='utf-8', errors='replace').read() if okfile else ''
        checks.append(('final gates ' + gfile, okfile and gs == gsha.lower() and 'GATES PASS 51/51' in text,
                       'sha256=%s gate51=%s' % (gs, 'GATES PASS 51/51' in text)))
    else:
        checks.append(('final gates manifest fields present', False, 'missing finalGatesFile/finalGatesSha256'))
    ok = all(c[1] for c in checks)
    for name, passed, detail in checks:
        print(('PASS ' if passed else 'FAIL ') + name + (' :: ' + detail if detail else ''))
    print('RC623_RELEASE_INTEGRITY ' + ('PASS' if ok else 'FAIL') + ' %d/%d; read-only SHA-256 recomputation' % (
        sum(1 for c in checks if c[1]), len(checks)))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
