# RC785：hi 规则页分类胶囊 i18n 缺口修复（EXTRA 补 5 格）+ EXTRA 字典全量审计 + C 盘告警清理（2,873 项 / 1,570.6 MB）

> 2026-12-30 第 71 轮｜最终包 `release/onemore-2.1.0-rc785-debug-signed.hap` **1,043,496,789 B（995.16 MiB，较 RC784 −121 B）** / SHA-256 `29c6e7156a1be5629b37a08a648e79eea02a375c1fce3e77e35e199a9171e53e`；`BUILD SUCCESSFUL in 1 min 29 s 374 ms`（CompileArkTS 45 s 196 ms、PackageHap 12 s 875 ms、SignHap 17 s 658 ms，增量构建仅改 `I18n.ets`）；442 款 / BOARD 50 / 32 语 / 100 成就 / 51 门禁 / 权限 3 条 / LAN 55 不变；瘦身验证副本 886,240,717 B（用后已删）。本轮两件事：① 修复第 70 轮实拍撞见的既有缺陷——hi 规则页分类胶囊退英文 `Board`；② 按 C 盘 <10 GB 告警先做只读盘点与**只清 HP 自有/可再生垃圾**的磁盘整理。

## 一、缺陷与根因

- 第 70 轮 RC784 补记目视复核 `shots_rules/hi.jpeg` 时发现：`कैसे खेलें / ओनितामा` 标题卡下的分类胶囊显示英文 **`Board`**（同页 de 显示 `Brettspiel`、zh `棋类`、ar `لوحية`、he `משחקי לוח`）。
- 根因：`pages/GuidePage.ets` 第 307 行 `L(this.catOf(), catLabelEn(this.catOf()))` → `L()`（`core/I18n.ets`）先查 **EXTRA** 字典（key 为中文分类名，如 `棋类`）→ 命中当前语种列则用译文，缺列则回退 `catLabelEn(...)` 英文。`I18n.ets` EXTRA 表 `棋类` 行有 29 个语种列，**唯独缺 `"hi"`**（zh-Hant 无列是设计：`L()` 对繁体走 `toTrad(zh)` 转换）→ 印地语回退英文 `Board`。

## 二、修复（`entry/src/main/ets/core/I18n.ets` EXTRA 表，+5 格）

| EXTRA 行 | 新增 | 说明 |
|---|---|---|
| `棋类` | `"hi": "बोर्ड"` | 本次缺陷本体；与 hi 其它分类词（क्लासिक / तर्क / संख्या / स्मृति / शब्द / स्थान / सभी）同为短词 |
| `棋牌` | `"hi": "बोर्ड और कार्ड"` | 相邻的分类/设置标签，hi 原来同样回退英文 |
| `联机` | `"hi": "ऑनलाइन"` | 设置页胶囊，hi 缺列 |
| `返回` | `"hi": "वापस"`, `"pl": "Wróć"` | GuidePage 返回按钮的 accessibilityText（`t('返回', 'Back')`），hi/pl 缺列 |

- 其余 7 个分类行（`全部 / 经典 / 逻辑 / 数字 / 记忆 / 文字 / 空间`）逐列核对：除 zh-Hant（toTrad 回退）外 **30 语齐**，无需再补。
- **自检护栏**（`tools/selfcheck_ai_guardrails.py` 新增 RC785 检查）：解析 `I18n.ets` EXTRA 行，断言 8 个分类标签 × 30 语（不含 zh-Hant）全有列，`棋类` 行恰好一个 `"hi"`，且 4 个补译值精确匹配（`"hi": "बोर्ड"` / `"hi": "बोर्ड और कार्ड"` / `"hi": "ऑनलाइन"` / `"hi": "वापस"` / `"pl": "Wróć"`）；banner → `RC785_GUARDRAIL_SELFCHECK`。

## 三、真机验证（onemore_fold，RC785 瘦身副本）

- 模拟器 `--boot-mode reset` 开机 296 s（20:00:23→20:05:19），安装 61 s；临时 `hw.ramSize=2048` + `out/memwatch.ps1`。验证脚本 `out/verify/rc785/rules_verify.cjs`（冷启动 → 等标题 → 点 `hdr-2` 打开规则页 → dumpLayout 比对分类胶囊 → 截图），结果 `rules_verify.json`：

| 语种 | 规则页标题 / 游戏名 | 分类胶囊（期望） | chip 命中 | 英文 `Board` 回退 | 截图 |
|---|---|---|---|---|---|
| **hi** | कैसे खेलें / ओनितामा | **बोर्ड** | ✅ true | **false（已消除）** | `rules_hi_rc785.jpeg` 498,178 B（目视复核：标题卡下胶囊为「बोर्ड」，段落 1–3 正常） |
| pl | Jak grać / Onitama | gry logiczne | ✅ true | false | `rules_pl_rc785.jpeg` 540,168 B |
| zh | 怎么玩 / 鬼手棋 | 棋类 | ✅ true | false | `rules_zh_rc785.jpeg` 537,610 B（回归） |

- 对比：第 70 轮 RC784 `shots_rules/hi.jpeg`（同一页面同一位置）为英文 `Board`；本轮 RC785 变为 `बोर्ड`。`rules_verify.json` 的 `hasBoardFallback=false`（`Board` 文本不再出现在 hi 规则页布局树）。

## 四、EXTRA 字典全量审计（只读；本轮未逐项修，记入遗留）

- `I18n.ets` EXTRA 共 **584 行**（`L(zh,en)` 的第二套界面字典；`GameI18n.ets` DICT 是另一套，本轮不涉）。逐行解析语言列（zh 原文 + en 兜底 + 30 目标语列）：排除 zh-Hant（toTrad 回退）后，**168 行存在缺译，共约 262 格**，另 `en-only` 行 0。
- **按语种缺译行数**：`hi 95`、`ja 55`、`vi 36`、`nl 21`、`pl 21`、`id 12`、`tr 9`、`ru 9`、`fr 4`（其余语言 0）。缺 ≤3 语的行 165 行（多为单语缺一格），典型：hi → `生成中…`、`皮肤`、`棋盘、卡片、背景的整体材质`、`不限时`、`可暂停`、`新纪录！上次 {n}`、`本局用了 {n} 次提示`、`是「{0}」类`、`难度对得上`、`棋牌`、`联机`；ja → `好棋`、`承让`、`快点`、`没有可合并的相邻格` 等。
- 影响：这些行在对应语种没有译文列时 `L()` 退回英文 `en`（非中文，仍可读，但违反「所有界面文案 32 语自足」的口径）。建议下一轮按语种分批补齐（262 格：hi/ja 可用 2 路翻译子代理，vi/nl/pl 一路，id/tr/ru/fr 一路），并把「EXTRA 行全语覆盖（zh-Hant 回退豁免）」升为门禁常设项。

## 五、磁盘整理（C 盘 9.63 GB <10 GB 告警处置）

- 第 70 轮末 C 9.63 GB（已写 `C:\dsh-work\回执\_NOW.txt`）。本轮只读盘点：C 盘大头为 Windows / Program Files / Users(Docker 59 GB、Huawei SDK+模拟器 30 GB、Doubao 7 GB 等)，**非 HP 可动**；HP 自有/可再生垃圾锁定如下并**逐项确认归属后清理**（台账 `C:\dsh-work\cleanup-20261230.json`）：

| 类别 | 项数 | 大小 | 说明 |
|---|---|---|---|
| `C:\work-tmp\` HP 早期轮次产物 | 2,823 | 603.1 MB | rc544–546 等探针截图 + `doubao_rc5xx` 工作目录（12-20/21，One More 验证临时产物） |
| `Temp\DiagOutputDir\RdClientAutoTrace` | 1 | 318.5 MB | 远程桌面诊断跟踪 |
| `.cache\huggingface` | 1 | 495.8 MB | 可再生模型 Hub 缓存（11 月后再未用） |
| `Temp\hdc.log` | 1 | 43.5 MB | 旧 hdc 服务日志 |
| Temp 中 HTTP 旧 DSH/Playwright/浏览器临时目录 + HP raw 探针图 | 41 | 69.6 MB | 均为 HP 工具临时文件（>12h/2d 阈值） |
| 模拟器轮转日志（kernel.N/qemu.N 等） | 6 | 40.1 MB | 旧轮次模拟器日志 |
| **合计** | **2,873** | **1,570.6 MB** | 全部成功删除（fails 0） |

- 清理后 **C 11.17 GB**（脱出 <10 GB 线）。随后 RC785 增量构建（1.5 min）+ 模拟器一轮（~6 min）又使 **C 9.99 GB / D 12.62 GB**（再清 40 MB 轮转日志后；回执 `_NOW.txt` 已追加 04:00 解除与 04:10 再告警）。
- **告警维持**：C 盘仍紧（<10 GB 边缘、远低于 20 GB 报告线），重活前必须先整理；C 盘上面大头（Docker/Huawei/Doubao 等）以及 D:\work\out（HP 产物 5.7 GB）是否归档/迁移，留待奥森定夺（不擅动非 HP 目录）。

## 六、门禁与遗留

- `arkts_check` I18n.ets 0 错误；`GATES PASS 51/51`（`out/rc785_gates.txt`）；`RC785_GUARDRAIL_SELFCHECK PASS 126/126`（`out/rc785_selfcheck.txt`）；HAP 复算 SHA-256 一致。
- 遗留：① **EXTRA 缺译（实测 168 行 / 257 格：hi 91、ja 55、vi 36、nl 21、pl 20、id 12、tr 9、ru 9、fr 4）**——**已于 RC786 全部补齐并真机复核（`docs/RC786-EXTRA界面字典全量补齐-257格9语种-真机设置与成就页验证.md`），EXTRA 584 行 × 30 语零缺口，自检 127/127**；② 真机仍未触发：pass（无子可动换牌）、流之道胜、三次重复/80 半回合和棋、提示用完/和棋文案、简单档 AI；③ 首启引导条 + 两行标语时底部按钮贴底/折叠（模板行为，可滚动）；hi/mr Mantis 音译可打磨；④ 译文未母语审校；完整包未装设备；⑤ **C 9.99 GB / D 12.62 GB 告警**；⑥ 既有大方向遗留不变（真机性能、GRAVITY/LanLobby/StatsCard 真机展示、皮肤/风格包/端侧 AI/周期任务、克里比奇等新游戏）。
