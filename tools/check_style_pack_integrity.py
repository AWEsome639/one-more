# -*- coding: utf-8 -*-
"""Style-pack integrity gate (RC561 follow-up audit).

Checks every non-standard style table of every style-enabled game against the
shipped GameI18n.DICT:
  * picker IDS <-> style table consts <-> table(pack) branches (and returned const);
  * uniform field schema (JUNGLE may carry the redundant extra `desc` field);
  * every localized zh template is a DICT key with all 17 stored locales
    (zh is the key, zh-Hant + 16 translations are stored);
  * translations are non-empty strings without control characters;
  * placeholder multisets match the template in every locale;
  * no Han characters outside ja / zh-Hant.

This is read-only. It does not touch rules/AI/scoring/logs or the package.
"""
import io, os, re, sys, json
from collections import Counter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CORE = os.path.join(ROOT, 'entry', 'src', 'main', 'ets', 'core')
EXPECT_LANGS = ['en', 'ja', 'ko', 'fr', 'de', 'es', 'ru', 'ar', 'pt', 'it', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'zh-Hant', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr']
GAMES = [('memory', 'MemoryStyle.ets'), ('whac', 'WhacStyle.ets'), ('bagh_chal', 'BaghStyle.ets'), ('one_line', 'OneLineStyle.ets'), ('beat_track', 'BeatTrackStyle.ets')]
PH = re.compile(r'\{\d+\}')
HAN = re.compile(r'[\u3400-\u9fff]')
CTRL = re.compile(r'[\x00-\x09\x0b-\x1f\x7f]')


def load_dict():
    gi = io.open(os.path.join(CORE, 'GameI18n.ets'), encoding='utf-8').read()
    rows, bad, candidates = {}, [], 0
    for line in gi.split('\n'):
        if not line.startswith('  "') or not line.rstrip().endswith(','):
            continue
        k = line.find('": ')
        if k < 0:
            continue
        candidates += 1
        key = json.loads(line[2:k + 1])
        raw = line[k + 3:-1]
        try:
            val = json.loads(raw)
        except ValueError:
            # Four legacy game-name rows carry JS-style \' escapes.
            val = json.loads(raw.replace("\\'", "'"))
        rows[key] = val
    if len(rows) != candidates or candidates == 0:
        bad.append('DICT row parsing: candidates=%d parsed=%d' % (candidates, len(rows)))
    return rows, bad, candidates


def parse_tables(fn):
    t = io.open(os.path.join(CORE, fn), encoding='utf-8').read()
    out = {}
    for m in re.finditer(r'const ([A-Z][A-Z0-9_]*)\s*:\s*Record<string, string>\s*=\s*\{', t):
        name = m.group(1)
        start, end = m.end(), t.find('\n};', m.end())
        if end < 0:
            out[name] = {'rows': {}, 'errs': ['unterminated table']}
            continue
        rows, errs = {}, []
        for raw in t[start:end].split('\n'):
            s = raw.strip()
            if not s or s.startswith('//'):
                continue
            mm = re.match(r'^([\'"])(.+?)\1\s*:\s*([\'"])(.*)\3,?\s*$', s)
            if not mm:
                errs.append(s[:90])
                continue
            key, val = mm.group(2), mm.group(4)
            if mm.group(1) == '"':
                key = json.loads('"' + key + '"')
            if mm.group(3) == '"':
                val = json.loads('"' + val + '"')
            rows[key] = val
        out[name] = {'rows': rows, 'errs': errs}
    return out, t


def main():
    dict_rows, bad, candidates = load_dict()
    issues = list(bad)
    stats = []
    total_fields = total_cells = total_tables = 0
    for game, fn in GAMES:
        tables, text = parse_tables(fn)
        ids_match = re.search(r'static readonly IDS: string\[\] = \[([^\]]*)\];', text)
        ids = re.findall(r"'([^']+)'", ids_match.group(1)) if ids_match else []
        if not ids or ids[0] != 'standard' or len(ids) != len(set(ids)):
            issues.append('%s: IDS missing/duplicate/does-not-start-with-standard' % game)
        names = [n for n in tables if n != 'STD']
        lower = {n.lower(): n for n in names}
        nonstd = [i for i in ids if i != 'standard']
        if sorted(nonstd) != sorted(lower):
            issues.append('%s: IDS nonstandard %s != tables %s' % (game, sorted(nonstd), sorted(lower)))
        branches = dict(re.findall(r"if \(pack === ['\"]([^'\"]+)['\"]\) \{ return ([A-Z0-9_]+); \}", text))
        for pid in nonstd:
            if pid not in branches:
                issues.append('%s: table() has no branch for %s' % (game, pid))
            elif branches[pid] != lower.get(pid):
                issues.append('%s: table(%s) returns %s, expected %s' % (game, pid, branches[pid], lower.get(pid)))
        # Field schema: all legacy tables share one canonical schema; new packs may
        # only add the redundant `desc` field already audited by packDesc gates.
        schemas = {}
        for n in names:
            schemas.setdefault(tuple(sorted(tables[n]['rows'].keys())), []).append(n)
        if len(schemas) > 2 or (len(schemas) == 2 and 'JUNGLE' not in tables):
            issues.append('%s: unexpected schema groups %s' % (game, [(len(k), v[:4]) for k, v in schemas.items()]))
        if schemas:
            canonical = max(schemas.keys(), key=len)
            # Prefer the legacy schema (the one shared by most tables) as canonical.
            most = max(schemas.items(), key=lambda kv: len(kv[1]))[0]
            canonical = most
            for fields, ns in schemas.items():
                missing = set(canonical) - set(fields)
                extra = set(fields) - set(canonical)
                # Modern packs (JUNGLE RC560+, TIDE RC563+, DINER RC565+, CHUUNI RC570+, CYBER RC571) may carry the redundant
                # desc field (already audited by packDesc gates); legacy tables may not.
                if missing or (extra and not (set(ns) <= {'JUNGLE', 'TIDE', 'DINER', 'CHUUNI', 'CYBER'} and extra <= {'desc'})):
                    issues.append('%s: schema mismatch %s missing=%s extra=%s' % (game, ns, sorted(missing), sorted(extra)))
        for n in names:
            tab = tables[n]
            if tab['errs']:
                issues.append('%s/%s: unparsed table rows %s' % (game, n, tab['errs'][:2]))
            if not tab['rows']:
                issues.append('%s/%s: empty table' % (game, n))
            for field, tpl in tab['rows'].items():
                where = '%s/%s.%s' % (game, n, field)
                if not isinstance(tpl, str) or not tpl.strip():
                    issues.append(where + ': empty local template')
                    continue
                row = dict_rows.get(tpl)
                if row is None:
                    issues.append(where + ': template missing from DICT: ' + tpl[:38])
                    continue
                if set(row.keys()) != set(EXPECT_LANGS):
                    issues.append('%s: locale keys mismatch %s' % (where, sorted(set(EXPECT_LANGS) ^ set(row.keys()))))
                exp_ph = Counter(PH.findall(tpl))
                for lg in EXPECT_LANGS:
                    v = row.get(lg)
                    if not isinstance(v, str) or not v.strip():
                        issues.append('%s/%s: empty translation' % (where, lg))
                        continue
                    if CTRL.search(v):
                        issues.append('%s/%s: control character' % (where, lg))
                    if Counter(PH.findall(v)) != exp_ph:
                        issues.append('%s/%s: placeholder mismatch %s != %s' % (where, lg, dict(Counter(PH.findall(v))), dict(exp_ph)))
                    if lg not in ('ja', 'zh-Hant') and HAN.search(v):
                        issues.append('%s/%s: Han leak %r' % (where, lg, HAN.search(v).group(0)))
        fields_n = sum(len(tables[n]['rows']) for n in names)
        cells = fields_n * len(EXPECT_LANGS)
        total_tables += len(names); total_fields += fields_n; total_cells += cells
        stats.append('%s=%d tables/%d fields/%d cells' % (game, len(names), fields_n, cells))
    if issues:
        print('STYLEPACK_INTEGRITY FAIL issues=%d parsedDICT=%d' % (len(issues), len(dict_rows)))
        for s in issues[:20]:
            print('  - ' + s)
        return 1
    print('STYLEPACK_INTEGRITY PASS %s; total=%d tables/%d fields/%d localized cells; DICT rows parsed=%d/%d; issues=0' %
          ('; '.join(stats), total_tables, total_fields, total_cells, len(dict_rows), candidates))
    return 0


if __name__ == '__main__':
    sys.exit(main())
