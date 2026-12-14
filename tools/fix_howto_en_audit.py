# -*- coding: utf-8 -*-
import io
import os

p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'entry', 'src', 'main', 'ets', 'core', 'GameHowTo.ets')
t = io.open(p, encoding='utf-8').read()

PAIRS = [
    # 1 孔明棋
    ('The peg jumps over, and the peg it jumped is removed',
     'The peg hops over the peg next to it, and the peg it hopped over is removed'),
    # 2 弹珠消
    ('three or more touching of the same colour pop together',
     'three or more touching bubbles of the same colour pop together'),
    # 3 d2 注意
    ('Wrong mark count or wrong letter must be left alone',
     'Leave alone any letter with the wrong number of marks or the wrong letter'),
    # 4 计算冲刺
    ('short of that when it does, you fail',
     'if you are short when time runs out, you fail'),
    # 5 元音重建
    ('restore the pass line of 3, 5 or 7 to clear it',
     'restore 3, 5 or 7 of them to clear it'),
    # 6 心理地图
    ('which direction it is from A to B',
     'which direction to go from A to B'),
    # 7 整除冲刺
    ('whether the division comes out exact',
     'whether it divides evenly'),
    # 8 聚焦隧道
    ('the tunnel narrows a ring',
     'the tunnel narrows by one ring'),
    # 9 倒背数字
    ('Clear it with at least 5 rounds right',
     'Get at least 5 rounds right to clear it'),
    # 10 同音词
    ('pick the word from four that shares it',
     'pick the one word of four that shares that sound'),
    # 11 凑十
    ('any left when it does and you fail',
     'if any are left when time runs out, you fail'),
    # 12 明灯
    ('satisfy every number to clear it, eight violations and you fail',
     'satisfy every number to clear it; eight violations and you fail'),
    # 13 西蒙序列
    ('reach a length of 8 to clear it, one wrong tap and you fail',
     'reach a length of 8 to clear it; one wrong tap and you fail'),
]
REPLACE_ALL = [
    ('when it does, you fail', 'when time runs out, you fail'),
]
for old, new in PAIRS:
    c = t.count(old)
    if c != 1:
        print('SKIP(%d): %s' % (c, old[:50]))
        continue
    t = t.replace(old, new, 1)
    print('ok:', old[:40])
for old, new in REPLACE_ALL:
    print('all:', old, t.count(old))
    t = t.replace(old, new)
io.open(p, 'w', encoding='utf-8', newline='\n').write(t)
print('written')
