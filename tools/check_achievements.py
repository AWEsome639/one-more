# -*- coding: utf-8 -*-
"""成就名称/点评静态检查：所有成就 id 都有中英名称，GameHost 用 achievementList 查名。"""
import io
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'entry', 'src', 'main', 'ets')
ps = io.open(os.path.join(ROOT, 'core', 'ProgressStore.ets'), encoding='utf-8').read()
gh = io.open(os.path.join(ROOT, 'pages', 'GameHost.ets'), encoding='utf-8').read()

m = re.search(r'static achievementList\(\): string\[\]\[\] \{\s*return \[(.*?)\n    \];', ps, re.S)
body = m.group(1) if m else ''
ids = re.findall(r"\['([a-z0-9_]+)',\s*'[^']*',\s*'([^']*)',\s*'[^']*',\s*'([^']*)'", body)

missing_title = [i for i, zh, en in ids if not zh.strip() or not en.strip()]
has_lookup = 'private achTitle(' in gh and 'achievementList()' in gh
has_comment = 'private achComment(' in gh

print('成就 id 总数:', len(ids))
print('缺中英名称:', len(missing_title), missing_title[:3])
print('GameHost 查名实现:', 'YES' if has_lookup else 'NO')
print('GameHost 点评实现:', 'YES' if has_comment else 'NO')
ok = len(ids) > 0 and not missing_title and has_lookup and has_comment
print('ACHCHECK=' + ('PASS' if ok else 'FAIL'))
sys.exit(0 if ok else 1)
