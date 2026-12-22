# -*- coding: utf-8 -*-
"""RC605→RC606: repeatable, repository-local negative/positive self-check for AI guardrails.
RC606 adds two static regression contracts for the RC603 DotsBoxes hint and RC604 German title.

Zero product/package changes. Imports the real check_ai_explain.py and check_ai_display.py,
runs their normal checks against the actual games directory, then runs filtered copies against
mutated files in a TemporaryDirectory only. No repo game file is edited; no HAP/DICT is touched.

Usage: python -X utf8 tools/selfcheck_ai_guardrails.py
Exit 0 only if positive counts and both fail-closed mutations behave as expected.
"""
import contextlib
import importlib.util
import io
import os
import shutil
import sys
import tempfile

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
GAMES = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'games')


def load(name, filename):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, filename))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def run_captured(fn):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        rc = fn()
    return rc, buf.getvalue()


def main():
    explain = load('rc605_explain', 'check_ai_explain.py')
    display = load('rc605_display', 'check_ai_display.py')
    checks = []

    # Positive: actual repository sources, real full lists, unchanged production checker.
    rc, out = run_captured(explain.main)
    checks.append(('positive explain normal repo', rc == 0 and 'AICHECK 54/54' in out and 'ADVISORY_INLINE 3/3' in out))
    rc2, out2 = run_captured(display.main)
    checks.append(('positive display normal repo', rc2 == 0 and 'AIDISPLAY PASS' in out2 and '55' in out2))

    # RC606: static regression contracts for the recent transparent-hint and title-fit slices.
    # These complement (do not replace) native DOTSHINTTEST/DOTSHINTTEST runtime evidence.
    dots = io.open(os.path.join(GAMES, 'GDotsBoxes.ets'), encoding='utf-8').read()
    checks.append(('RC603 DotsBoxes transparent score hint contract', all(t in dots for t in [
        'private analyzeDotsHint(', 'private whyDotsHint(', 'this.whyDotsHint(facts)',
        'DOTS_HINT_WHY', 'DOTSHINTTEST', "g > 0 ? g * 100 : -gift * factor",
        '0 − {0}×{1} = {2}', "out.split('{0}').join", '.maxLines(10)',
    ])))
    i18n = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'I18n.ets'), encoding='utf-8').read()
    dict_text = io.open(os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core', 'GameI18n.ets'), encoding='utf-8').read()
    checks.append(('RC604 German DotsBoxes short title consistent in both maps', all((
        '"de": "Kästchen"' in i18n,
        '"de": "Kästchen"' in dict_text,
        '"de": "Punkte und Kästen"' not in i18n,
        '"de": "Punkte und Kästen"' not in dict_text,
        '"de": "Linien ziehen, Kästen holen"' in i18n,
    ))))

    # Negative fixtures live only in a temporary directory.
    with tempfile.TemporaryDirectory(prefix='onemore_ai_guard_') as tmp:
        names4 = ['GAmazons.ets', 'GBreakthrough.ets', 'GKonane.ets', 'GTafl.ets']
        for name in names4:
            shutil.copyfile(os.path.join(GAMES, name), os.path.join(tmp, name))

        # 1) Remove the actual explanation call from a copy of GAmazons.
        p = os.path.join(tmp, 'GAmazons.ets')
        s = io.open(p, encoding='utf-8').read()
        assert 'this.whyText(' in s
        io.open(p, 'w', encoding='utf-8', newline='\n').write(s.replace('this.whyText(', 'this.mutatedWhy('))
        explain.GAMES = tmp
        explain.NEED = [x for x in explain.NEED if x[0] in names4]
        rc3, out3 = run_captured(explain.main)
        checks.append(('negative explain missing actual call', rc3 == 1 and 'AICHECK 3/4' in out3 and 'GAmazons.ets' in out3))

        # 2) Remove the visible hint prefix from a copy of GTafl.
        p = os.path.join(tmp, 'GTafl.ets')
        s = io.open(p, encoding='utf-8').read()
        assert "TG('建议：')" in s
        io.open(p, 'w', encoding='utf-8', newline='\n').write(s.replace("TG('建议：')", "TG('提示：')"))
        display.GAMES = tmp
        display.NEED = [('GTafl.ets', 'msg', '建议：')]
        rc4, out4 = run_captured(display.main)
        checks.append(('negative display missing visible prefix', rc4 == 1 and 'AIDISPLAY FAIL 1' in out4 and 'GTafl.ets' in out4))

    ok = all(v for _, v in checks)
    for label, passed in checks:
        print(('PASS ' if passed else 'FAIL ') + label)
    print('RC606_GUARDRAIL_SELFCHECK ' + ('PASS' if ok else 'FAIL') + ' %d/%d; fixtures temporary only; no repo game/DICT/HAP writes' % (sum(1 for _, v in checks if v), len(checks)))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
