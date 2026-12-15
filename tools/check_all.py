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

# 覆盖面（2026-12-15 在 main 的浅克隆上逐个实跑核对）：
# 仓库里共 52 个 check_*.py（tools/ 下 51 个 + 工具/check_howto.py），
# 本 GATES 接入 51 个，唯一未接入的是 check_submission_assets：
#   —— 本地素材 dry-run。它检查的上架截图/图标没入库（.gitignore 白名单未放行），
#      干净克隆里必然缺、退出 1，接进来就是永久假红；不进 CI，本机有素材时
#      单独跑 `python3 tools/check_submission_assets.py`（0 ALL PASS / 1 HAS FAIL）。
# 「有退出码但存量红」与「只报告、退出码不表达结果」两类均已清零。
#
# 2026-12-15 第二轮：check_rtl / check_reset_leak / check_hud_consistency /
# check_state_from_text 四把原先存量是红的，定位并修完代码（state_from_text 余下
# 1 处是仅写 console.log 的自检断言，已按白名单登记理由）实跑转绿，接入 GATES
# （40 -> 44）。红着的时候不接线，转绿了才接。
#
# 2026-12-15 第三轮：原先 2 把红的定位修完，接入 GATES（44 -> 46）——
#   check_focusable：4 处可点非交互组件补焦点三件套（SettingsTab 试一句 S696 /
#     皮肤色块 S1217-<id>、GameHost 新手提示行接 focusIdx=5、LanLobby 表情 LL200-<emoji>）；
#     白名单仍放行 2 处。
#   check_i18n：I18n.ets 的 EXTRA 补齐 58 条缺项（共 70 个译文槽：ja 57 / ru 9 / fr 4，
#     译名对齐 GameRegistry 的日文/俄文游戏名），573 条 × 9 语言无缺；
#     余下「裸中文 12 处 / @Builder 传变量 1 处」是警告，不参与退出码。
#
# 2026-12-15 第四轮：6 个「只报告」补上退出码语义与反证自检后接入（46 -> 51）——
#   check_hardcoded_zh：原正则只认单引号，补双引号与模板串；0 命中，退出 0；
#   check_howto_langs：394 款 HowTo 全部 >=12 语，退出 0；
#   check_howto_latin_terms：9 个正当拉丁 token（AEIOU/GOAL/brunch/emoji/tihs/
#     Enter/minimax/Spoonerism/anagram）进白名单，29 处命中全在白名单，退出 0；
#   check_howto_untranslated：旧判据把日文汉字全算漏译（1191/1193 假阳性），改按语言判——
#     ja 看假名（1193 条 0 条无假名）、ko 汉字白名单 3 处（萬/筒/三方）、
#     其余 7 语仍按 CJK 汉字；9 语 bad 全 0，退出 0；
#   check_threshold_expr：88 文件 153 条表达式 0 违反，退出 0；
#   check_submission_assets：去顶层 PIL（改标准库读 PNG IHDR）、退出码 0/1、精确包名
#     缺失时兜底 release/ 下最新 onemore-2.0.1-release-signed-*.app —— 但素材没入库，
#     仍不接入（见顶部覆盖面注释）。
#
# 退出码约定不统一：check_plural_forms / check_rtl / check_focusable /
# check_reset_leak / check_dup_symbol / check_hud_consistency /
# check_layout_overflow / check_state_from_text 用三态（0 干净 / 1 有违规 /
# 2 用法错误或自检失败）；check_i18n / check_accent_matrix / check_color_ink /
# check_content_tables 只用 0 / 1。本脚本一律按「returncode != 0 即 FAIL」
# 处理，退出码 2 不会被当成通过。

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
    ('复数形式', ['tools/check_plural_forms.py']),
    ('双符号', ['tools/check_dup_symbol.py']),
    ('布局溢出', ['tools/check_layout_overflow.py']),
    ('主题色矩阵', ['tools/check_accent_matrix.py']),
    ('颜色墨色', ['tools/check_color_ink.py']),
    ('内容双语表', ['tools/check_content_tables.py']),
    ('RTL 陷阱', ['tools/check_rtl.py']),
    ('跨局残留', ['tools/check_reset_leak.py']),
    ('HUD 一致', ['tools/check_hud_consistency.py']),
    ('译文当状态', ['tools/check_state_from_text.py']),
    ('可点焦点', ['tools/check_focusable.py']),
    ('多语言完整性', ['tools/check_i18n.py']),
    ('硬编码中文 UI', ['tools/check_hardcoded_zh.py']),
    ('规则页语种', ['tools/check_howto_langs.py']),
    ('规则页拉丁词', ['tools/check_howto_latin_terms.py']),
    ('规则页漏译', ['tools/check_howto_untranslated.py']),
    ('门槛表达式', ['tools/check_threshold_expr.py']),
]


def main() -> int:
    failed = []
    for name, argv in GATES:
        cmd = [PY] + [os.path.join(ROOT, a) for a in argv]
        try:
            # 单项超时 300 s：check_i18n 要解析 GameI18n（5238 条 × 10 语言）并全仓扫裸中文，
            # 本机实测 ~79 s（别的门禁大多 < 5 s）—— 120 s 余量太薄，换成 300 s。
            r = subprocess.run(cmd, cwd=ROOT, stdout=subprocess.PIPE,
                               stderr=subprocess.STDOUT, timeout=300)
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
