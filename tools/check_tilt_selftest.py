#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""RC807 门禁：陀螺仪 TiltPhysics 纯 TS 自测（tools/tilt_selftest.cjs）。"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def main() -> int:
    try:
        r = subprocess.run(['node', os.path.join(ROOT, 'tools', 'tilt_selftest.cjs')], cwd=ROOT,
                           stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=180)
        out = r.stdout.decode('utf-8', 'replace')
        rc = r.returncode
    except Exception as e:
        print('TILTPHYS FAIL runner ' + str(e))
        return 1
    lines = [x for x in out.strip().splitlines() if x.strip()]
    tail = lines[-1] if lines else ''
    ok = rc == 0 and 'TILT_SELFTEST PASS' in out
    print('TILTPHYS ' + ('PASS' if ok else 'FAIL') + ' ' + tail)
    if not ok:
        for ln in lines:
            if ln.startswith('FAIL') or 'Error' in ln:
                print('  ' + ln[:220])
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
