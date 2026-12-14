# -*- coding: utf-8 -*-
"""提审材料 dry-run：核对清单里引用到的本地文件是否齐、尺寸/模式是否合规。"""
import io
import os

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP = os.path.join(BASE, 'release', 'onemore-2.0.1-release-signed-20261202-2500.app')
SHOTS = os.path.join(BASE, '上架材料', '截图-1080x2340')
ICON1024 = os.path.join(BASE, '上架材料', '图标与截图', 'One More-图标-1024.png')
ICON512 = os.path.join(BASE, '上架材料', 'app-icon-512.png')
ICON216 = os.path.join(BASE, '上架材料', 'app-icon-216.png')

from PIL import Image

ok = True


def check(name, cond, detail=''):
    global ok
    print(('PASS' if cond else 'FAIL'), name, detail)
    ok = ok and cond


check('正式包存在', os.path.exists(APP), f'{os.path.getsize(APP) if os.path.exists(APP) else 0} B')
shots = sorted(f for f in os.listdir(SHOTS) if f.endswith('.png') and not f.startswith('旧'))
check('五张截图', len(shots) == 5, str(shots))
for s in shots:
    im = Image.open(os.path.join(SHOTS, s))
    check('  ' + s, im.size == (1080, 2340) and im.mode == 'RGB', f'{im.size} {im.mode}')
for name, path, size in [('icon1024', ICON1024, (1024, 1024)),
                         ('icon512', ICON512, (512, 512)),
                         ('icon216', ICON216, (216, 216))]:
    if os.path.exists(path):
        im = Image.open(path)
        check(name, im.size == size and im.mode == 'RGB', f'{im.size} {im.mode}')
    else:
        check(name, False, 'missing')
print('ALL PASS' if ok else 'HAS FAIL')
