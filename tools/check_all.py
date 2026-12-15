#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""一键跑 One More 的文本类门禁（不编译、不开模拟器）。

用法：
    python tools/check_all.py

退出码 0 = 全部通过；1 = 至少一项失败（打印失败项）。
"""
import glob
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PY = sys.executable

# 覆盖面：**由 coverage_report() 在每次运行时现算并核对**，不再手写数字。
#   （2026-12-15 之前这里写的是「仓库里共 52 个 check_*.py（tools 51 + 工具/check_howto.py），
#    本 GATES 接入 51 个，唯一未接入的是 check_submission_assets」—— 那句是错的：
#    `工具/` 下单是 check_*.py 就有 29 个，旧注释只数了 1 个。真实数字见脚本尾部输出。）
# tools/ 那 51 个里已接入 50 个，未接入的只有 check_submission_assets（本地素材 dry-run：
#   它检查的上架截图/图标没入库，干净克隆里必然缺、退出 1，接进来就是永久假红）；
#   `工具/` 那 29 个里已接入 10 个（含原 check_howto.py），其余逐条登记在 NOT_WIRED。
# tools/ 侧「有退出码但存量红」与「只报告、退出码不表达结果」两类均已清零。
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
    # ★ 2026-12-15 第五轮：`工具/` 下另有 29 个 check_*.py 从未被计入覆盖面（顶部旧注释
    #   只数了 check_howto.py 一个）。逐个实跑后，把干净克隆里退出 0 的 9 个接进来；
    #   红着的、有写删副作用的、依赖真机/本地素材的一律不接，逐条登记在 NOT_WIRED。
    ('棋盘可疑元素', ['工具/check_board.py']),
    ('按钮 onClick 完整', ['工具/check_buttons.py']),
    ('emoji 视觉居中', ['工具/check_emoji_centering.py']),
    ('布局上限守卫', ['工具/check_layout_guard.py']),
    ('描边归属', ['工具/check_outline_owner.py']),
    ('占位符合法', ['工具/check_placeholders.py']),
    ('开屏时序', ['工具/check_splash_timeline.py']),
    ('文案挤压', ['工具/check_text_squeeze.py']),
    ('工具自检', ['工具/tool_selfcheck.py']),
]

# ── 覆盖面：算出来，不是注释写出来 ────────────────────────────────────────
# 审计域 = `tools/*check*.py` + `工具/*check*.py`。这个定义同时覆盖 check_*.py、
# *_check.py 与 spotcheck_bottom.py 三种命名（实测 87 个文件；GATES 的 60 项全在域内）。
# 域内每个文件要么接进 GATES，要么在下面登记一条理由；冒出没登记的新脚本 → 退出码 2。
#
# 为什么必须有这段：本文件顶部原先手写「仓库里共 52 个 check_*.py（tools 51 + 工具/check_howto.py）」，
# 并以这个口径写进了 CONTRIBUTING 与 5 篇笔记。2026-12-15 实跑发现 `工具/` 下单是 check_*.py
# 就有 **29** 个（旧注释只数了 1 个），审计域实际 87 个。**手写分母错了 35 个，而且错了很久。**
NOT_WIRED = {
    'tools/check_all.py': '就是本运行器自身，接进去会递归',
    # ── 依赖未入库素材 / 真机，干净克隆里必然红 ────────────────────────────
    'tools/check_submission_assets.py': '上架截图/图标未入库（.gitignore 未放行），干净克隆必退出 1；本机有素材时单独跑',
    'tools/spotcheck_bottom.py': '需已启动的模拟器/真机（默认 127.0.0.1:5555）与已装 HAP，属发布前人工抽样',
    '工具/bpe_crosscheck.py': '需本机 tokenizer.json（未入库），干净克隆里文件不存在',
    '工具/check_maxtxt.py': '写文件 + 起子进程 + 调 hdc，属真机流程',
    '工具/check_round_screen.py': '需命令行传截图路径（无参即退出 1 并打用法），不是自包含检查',
    '工具/check_truncation.py': '需先跑 shot_game.py 生成 /tmp/nodes-*.tsv dump（真机产物）',
    # ── 有写 / 删 / 起进程副作用，不适合无人值守 ────────────────────────────
    '工具/check_cutoff.py': '会写文件（自动生成裁剪基线），不适合每次 push 跑',
    '工具/check_double_padding.py': '会删文件，禁止无人值守执行',
    '工具/check_docs_tracked.py': '起子进程跑 git，输出面向人工排查',
    '工具/check_ledger_freshness.py': '起子进程跑 git log，判据依赖台账时间戳',
    '工具/check_splash.py': '起子进程（截图/设备侧），属真机流程',
    # ── 不是「检查器」而是辅助工具 ──────────────────────────────────────────
    '工具/add_check_entries.py': '往清单里批量追加条目的写操作助手，不是检查器',
    '工具/diff_check.py': '提交前给改动做体检的交互工具；无 sys.exit，退出码不表达结果',
    # ── 干净克隆里实测为红（红着不接线，与第二~四轮同一口径）──────────────────
    '工具/check_bottom_padding.py': '实测退出 1：输出是「先确认最后一项仍可见」的判据提醒，非硬门禁',
    '工具/check_dead_keys.py': '实测退出 1：脚本自己写「3 条里有 1 条是活的 ⇒ 回来改检测，不要删」，检测器待修',
    '工具/check_deliverables.py': '实测退出 1：源码特征串 21 项全在位，只剩「最新包 2.0.1 vs 源码 2.1.0」的出包滞后；本轮已把误判成「被回滚」的措辞改准',
    '工具/check_dict.py': '实测退出 1：字典存量待修',
    '工具/check_overflow.py': '实测退出 1：溢出名单依赖真机 dump，静态跑不完',
    '工具/check_persist_roundtrip.py': '实测退出 1：给出待补的 AppStorage 回写模板，属改造指引',
    '工具/check_regressions.py': '实测退出 1：报 1 项回归，待定位',
    '工具/check_shell_pitfalls.py': '实测退出 1：扫 shell 脚本的静默失效写法，存量待修',
    '工具/check_splash_layout.py': '实测退出 1：开屏布局存量待修',
    '工具/check_stale_numbers.py': '实测退出 1：文档里的陈旧数字，逐条待核',
    '工具/check_t_keys.py': '实测退出 1：标点类（「：」1 处，SettingsTab:742）待定位',
    '工具/check_text_fit.py': '实测退出 2：跳过 161 > 已分析×10%，脚本自判「先改进本工具再下结论」',
    '工具/crosscheck_backlog.py': '实测退出 1：A 档与台账清单对不上，且脚本自述台账可能是旧数据',
}


def coverage_report():
    """核对「审计域内每个脚本都被分类」。返回 (域, 接入, 登记, 未登记, 登记了但文件已不存在)。"""
    universe = sorted(glob.glob(os.path.join(ROOT, 'tools', '*check*.py'))
                      + glob.glob(os.path.join(ROOT, '工具', '*check*.py')))
    rel = [os.path.relpath(p, ROOT).replace(os.sep, '/') for p in universe]
    wired = {argv[0] for _label, argv in GATES}
    unregistered = [p for p in rel if p not in wired and p not in NOT_WIRED]
    stale = [p for p in NOT_WIRED if p not in set(rel)]
    return len(rel), len(wired & set(rel)), len(NOT_WIRED), unregistered, stale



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
    # 覆盖面自检：域内脚本必须「已接入」或「已登记理由」，否则说明冒出了没人分类的新检查器。
    size, wired, reg, unreg, stale = coverage_report()
    print('覆盖面：审计域 %d（tools/ + 工具/ 的 *check*.py）｜GATES 接入 %d｜登记未接入 %d'
          % (size, wired, reg))
    if unreg:
        print('  🔴 有 %d 个 check 脚本既没接入也没登记理由：' % len(unreg))
        for p in unreg:
            print('     · %s' % p)
        print('  ⇒ 接进 GATES，或在 NOT_WIRED 里写清为什么不接（退出码 2）')
        return 2
    if stale:
        print('  ⚠️ NOT_WIRED 里有 %d 条指向已不存在的文件（不影响结论，建议清理）：%s'
              % (len(stale), ', '.join(sorted(stale))))
    if failed:
        print('GATES FAILED %d/%d' % (len(failed), len(GATES)))
        for n, s in failed:
            print('  ✗ %s：%s' % (n, s))
        return 1
    print('GATES PASS %d/%d' % (len(GATES), len(GATES)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
