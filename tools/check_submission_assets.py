#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""提审材料 dry-run：核对清单里引用到的本地文件是否齐、尺寸/模式是否合规。

★ 这是**本地素材** dry-run，不进 CI / check_all：
   - 截图目录（上架材料/截图-1080x2340）与 1024/512/216 图标没有入库
     （.gitignore 白名单没放行它们），干净克隆里必然缺，退出 1 是如实结果；
   - 正式包只入库了带日期的 `release/onemore-2.0.1-release-signed-*.app`，
     这里在精确名不存在时兜底取最新的那一个（2026-12-15 时是 20261122-2255）。

★ 2026-12-15 改了两处：
   1) 去掉 Pillow 依赖：原脚本顶层 `from PIL import Image`，没装 Pillow 的
      机器直接 ImportError 退出 1 —— 退出码看环境不看结果。现在只用标准库
      读 PNG 的 IHDR（宽高 + color type → 模式），模式映射：2→RGB / 6→RGBA /
      0→L / 4→LA / 3→P。
   2) 退出码表达结果：0 = ALL PASS ｜ 1 = HAS FAIL ｜ 2 = 自检失败。

用法：
  python3 tools/check_submission_assets.py              # 需本机有上架素材
  python3 tools/check_submission_assets.py --self-test  # 反证尺子（合成 PNG）
"""
import glob
import io
import os
import struct
import sys

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP_EXACT = os.path.join(BASE, 'release', 'onemore-2.0.1-release-signed-20261202-2500.app')
APP_GLOB = os.path.join(BASE, 'release', 'onemore-2.0.1-release-signed-*.app')
SHOTS = os.path.join(BASE, '上架材料', '截图-1080x2340')
ICON1024 = os.path.join(BASE, '上架材料', '图标与截图', 'One More-图标-1024.png')
ICON512 = os.path.join(BASE, '上架材料', 'app-icon-512.png')
ICON216 = os.path.join(BASE, '上架材料', 'app-icon-216.png')

PNG_SIG = b'\x89PNG\r\n\x1a\n'
COLOR_TYPE = {0: 'L', 2: 'RGB', 3: 'P', 4: 'LA', 6: 'RGBA'}


def png_info(path):
    """只读前 26 字节：签名 + IHDR 的宽高/位深/color type。非 PNG 抛 ValueError。"""
    with open(path, 'rb') as f:
        head = f.read(26)
    if len(head) < 26 or head[:8] != PNG_SIG:
        raise ValueError('not a PNG: %s' % path)
    if head[12:16] != b'IHDR':
        raise ValueError('first chunk is not IHDR: %s' % path)
    w, h = struct.unpack('>II', head[16:24])
    bit_depth, color_type = head[24], head[25]
    mode = COLOR_TYPE.get(color_type, '?%d' % color_type)
    if bit_depth == 16 and mode in ('RGB', 'RGBA', 'L', 'LA'):
        mode = mode  # Pillow 对 16 位 PNG 的 mode 仍报 RGB/RGBA/L/LA，保持一致
    return (w, h, mode)


def resolve_app():
    if os.path.exists(APP_EXACT):
        return APP_EXACT, False
    cands = sorted(glob.glob(APP_GLOB))
    if cands:
        return cands[-1], True
    return APP_EXACT, False


def _png_bytes(w, h, color_type=2, bit=8):
    import zlib
    bpp = {0: 1, 2: 3, 4: 2, 6: 4}.get(color_type, 1)
    raw = b''.join(b'\x00' + b'\x00' * (w * bpp) for _ in range(h))

    def chunk(tag, data):
        return (struct.pack('>I', len(data)) + tag + data +
                struct.pack('>I', zlib.crc32(tag + data) & 0xffffffff))

    ihdr = struct.pack('>IIBBBBB', w, h, bit, color_type, 0, 0, 0)
    return PNG_SIG + chunk(b'IHDR', ihdr) + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b'')


def run_checks(check):
    """全部 PASS/FAIL 判定；check(name, cond, detail) 收集结果。self-test 用假 check。"""
    app, fell_back = resolve_app()
    check('正式包存在', os.path.exists(app), '%s %d B' % (
        ('最新兜底 ' if fell_back else '') + os.path.basename(app),
        os.path.getsize(app) if os.path.exists(app) else 0))
    shots = []
    if os.path.isdir(SHOTS):
        shots = sorted(f for f in os.listdir(SHOTS)
                       if f.lower().endswith('.png') and not f.startswith('旧'))
        check('五张截图', len(shots) == 5, str(shots))
        for s in shots:
            try:
                w, h, mode = png_info(os.path.join(SHOTS, s))
                check('  ' + s, (w, h) == (1080, 2340) and mode == 'RGB', '(%d, %d) %s' % (w, h, mode))
            except (ValueError, OSError) as e:
                check('  ' + s, False, 'unreadable: %s' % e)
    else:
        check('截图目录存在', False, 'missing ' + os.path.relpath(SHOTS, BASE))
    for name, path, size in [('icon1024', ICON1024, (1024, 1024)),
                             ('icon512', ICON512, (512, 512)),
                             ('icon216', ICON216, (216, 216))]:
        if os.path.exists(path):
            try:
                w, h, mode = png_info(path)
                check(name, (w, h) == size and mode == 'RGB', '(%d, %d) %s' % (w, h, mode))
            except (ValueError, OSError) as e:
                check(name, False, 'unreadable: %s' % e)
        else:
            check(name, False, 'missing')


def self_test():
    import tempfile
    ok = True
    d = tempfile.mkdtemp(prefix='subasset_')
    try:
        p = os.path.join(d, 'rgb.png')
        io.open(p, 'wb').write(_png_bytes(4, 3, 2))
        ok = ok and png_info(p) == (4, 3, 'RGB')
        p6 = os.path.join(d, 'rgba.png')
        io.open(p6, 'wb').write(_png_bytes(2, 2, 6))
        ok = ok and png_info(p6) == (2, 2, 'RGBA')
        pg = os.path.join(d, 'gray.png')
        io.open(pg, 'wb').write(_png_bytes(5, 7, 0))
        ok = ok and png_info(pg) == (5, 7, 'L')
        bad = os.path.join(d, 'notpng.png')
        io.open(bad, 'wb').write(b'hello world, definitely not a png file')
        try:
            png_info(bad)
            ok = False
        except ValueError:
            pass
        # 尺寸/模式不对必须判 FAIL（铁律：负例也要红）
        got = {}

        def fake(name, cond, detail=''):
            got[name] = cond

        keep = (SHOTS, ICON1024, ICON512, ICON216)
        try:
            globals()['SHOTS'] = d
            globals()['ICON1024'] = p6
            globals()['ICON512'] = p
            globals()['ICON216'] = pg
            run_checks(fake)
        finally:
            globals()['SHOTS'], globals()['ICON1024'], globals()['ICON512'], globals()['ICON216'] = keep
        # d 里 3 个 png（不是 5 张截图）→ 五张截图必 FAIL；icon1024 拿到 RGBA 2x2 必 FAIL
        ok = ok and (got.get('五张截图') is False) and (got.get('icon1024') is False)
    finally:
        for f in os.listdir(d):
            os.remove(os.path.join(d, f))
        os.rmdir(d)
    return ok, 5


def main():
    if '--self-test' in sys.argv:
        ok, n = self_test()
        print('  %s（%d 条反证）' % ('✅ 通过' if ok else '❌ 失败', n))
        return 0 if ok else 2
    state = {'ok': True}

    def check(name, cond, detail=''):
        print(('PASS' if cond else 'FAIL'), name, detail)
        state['ok'] = state['ok'] and bool(cond)

    run_checks(check)
    print('ALL PASS' if state['ok'] else 'HAS FAIL')
    return 0 if state['ok'] else 1


if __name__ == '__main__':
    sys.exit(main())
