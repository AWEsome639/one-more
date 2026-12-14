#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""一键跑 One More 的文本类门禁（不编译、不开模拟器）。

用法：
    python tools/check_all.py

退出码 0 = 全部通过；1 = 至少一项失败（打印失败项）。
"""
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PY = sys.executable

# 注：tools/ 下另有 18 个 check_*.py 未接入本门禁（2026-12-15 核对），
# 避免「一键门禁」被误读为全覆盖，特此明示：
# - 只报告、无失败退出码（接入前需先给退出码语义）：
#   check_hardcoded_zh / check_howto_langs（docstring 明示只报告）/
#   check_howto_latin_terms / check_howto_untranslated /
#   check_submission_assets / check_threshold_expr
# - 有退出码、文本类静态检查，尚未接线（接入前需逐个确认当前存量为绿）：
#   check_accent_matrix / check_color_ink / check_content_tables /
#   check_dup_symbol / check_focusable / check_hud_consistency /
#   check_i18n / check_layout_overflow / check_plural_forms /
#   check_reset_leak / check_rtl / check_state_from_text

GATES = [
    ('字典覆盖', ['tools/check_key_coverage.py']),
    ('重复 key', ['tools/check_dup_keys.py']),
    ('规则页', ['工具/check_howto.py']),
    ('成就', ['tools/check_achievements.py']),
    ('目录一致', ['tools/catalog_check.py']),
    ('竞速钩子', ['tools/check_race_coverage.py']),
    ('AI 讲解', ['tools/check_ai_explain.py']),
    ('AI 公平', ['tools/check_ai_fairplay.py']),
    ('审核合规', ['tools/check_review_compliance.py']),
    ('译文中文', ['tools/check_cjk_leftovers.py']),
    ('文档一致', ['tools/check_docs_consistency.py']),
    ('每日个性化', ['tools/check_daily_personal.py']),
    ('讲解显示', ['tools/check_ai_display.py']),
    ('字典语种', ['tools/check_dict_langs.py']),
    ('名称标语', ['tools/check_name_langs.py']),
    ('局域网互动', ['tools/check_lan_ui.py']),
    ('成就分类', ['tools/check_ach_categories.py']),
    ('成就可达', ['tools/check_ach_reach.py']),
    ('人数支持', ['tools/check_players.py']),
    ('联机演示互斥', ['tools/check_demo_lan.py']),
    ('联机接线', ['tools/check_lan_wiring.py']),
    ('联机自测污染', ['tools/check_lan_selftest.py']),
    ('联机悔棋', ['tools/check_lan_undo.py']),
    ('联机复盘', ['tools/check_lan_replay.py']),
    ('联机道具', ['tools/check_lan_item.py']),
    ('联机重开投票', ['tools/check_lan_restart.py']),
    ('联机观战', ['tools/check_lan_watch.py']),
    ('联机矩阵', ['tools/check_lan_matrix.py']),
    ('AI 公平性2', ['tools/check_ai_fairplay2.py']),
    ('包体预算', ['tools/check_package_budget.py']),
    ('图标生图', ['tools/check_icon_images.py']),
    ('CI 白名单', ['tools/check_ci_whitelist.py']),
    ('皮肤对比度', ['tools/check_skin_contrast.py']),
    ('串接审计', ['tools/check_howto_strings.py']),
]


def main() -> int:
    failed = []
    for name, argv in GATES:
        cmd = [PY] + [os.path.join(ROOT, a) for a in argv]
        try:
            r = subprocess.run(cmd, cwd=ROOT, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, timeout=120)
            out = r.stdout.decode('utf-8', errors='replace')
        except Exception as e:  # 超时/启动失败
            failed.append((name, '异常：%s' % e))
            continue
        tail = [ln for ln in out.strip().splitlines() if ln.strip()]
        summary = tail[-1] if tail else '(无输出)'
        ok = r.returncode == 0
        print('%-8s %s  %s' % (name, 'PASS' if ok else 'FAIL', summary[:120]))
        if not ok:
            failed.append((name, summary))
    print('—' * 40)
    if failed:
        print('GATES FAILED %d/%d' % (len(failed), len(GATES)))
        for n, s in failed:
            print('  ✗ %s：%s' % (n, s))
        return 1
    print('GATES PASS %d/%d' % (len(GATES), len(GATES)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
