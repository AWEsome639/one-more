# RC781：苏拉卡尔塔棋 + 达拉棋 AI 重复局面规避 —— 把 RC780 动物将棋验证过的同一机制推广到另外两款新游戏

> 2026-12-29 第 59 轮｜只改 `GSurakarta.ets`、`GDara.ets`（+ 自检/文档），零 i18n / 界面 / 注册表改动。
>
> 背景：RC780 在动物将棋上新增了「AI 档根节点对将第 2/3 次重现的着法施加和棋惩罚」：真机自动对弈从 26 手三次重复和棋变为两局均在 18 手被 AI 将死（AI 连续给出 100000+ 杀棋分）。苏拉卡尔塔棋与达拉棋同样有「同一局面第三次出现判和」的规则（`SURA_END`/`DARA_END ... repeat`），其 AI 档只按评估选步、不关心是否把局面拖回旧状态——存在同样的无谓循环和棋风险。本轮把同一机制推广到这两款游戏。

## 一、改动（2 个文件，对称补丁）

| 文件 | 位置 | 改动 |
|---|---|---|
| `GSurakarta.ets`（1,007→1,024 行） | 模块级 | `let skRepKeys: string[] = [];` + `function skPosKey(b: number[], turn: number): string`（`b.join('') + '|' + String(turn)`，与 `recordDraw` 原键格式逐字一致） |
| | `skIterDeep` 根循环 | `const v` → `let v`；在精确值 `v` 算出后对 `jitterTie && skRepKeys.length > 0 && v < SK_MATE - 1000` 的着法：`childKey = skPosKey(nb, 3 - who)`，统计在 `skRepKeys` 中 `seen` 次 → `seen >= 2`：`v = -250`（走完即第 3 次重现 → 立即和棋）；`seen === 1`：`v = v - 50`（第 2 次重现） |
| | `aiTurn` | `skChooseAi(...)` 前 `skRepKeys = this.posSeen.slice();`，返回后立刻 `skRepKeys = [];` |
| | `recordDraw` | `const key = skPosKey(this.board, this.turn);`（UI 判重与 AI 判重共用同一函数） |
| `GDara.ets`（922→939 行） | 模块级 | `let drRepKeys: string[] = [];` + `function drPosKey(b: number[], phase: number, turn: number): string`（`b.join('') + '|' + String(phase) + '|' + String(turn)`，与 `recordDraw` 原键一致） |
| | `drIterDeep` 根循环 | 同上：`childKey = drPosKey(nb, np, 3 - who)`，`seen >= 2 → v = -250`、`seen === 1 → v = v - 50`；条件 `jitterTie && drRepKeys.length > 0 && v < DR_MATE - 1000` |
| | `aiTurn` | `drChooseAi(...)` 前 `drRepKeys = this.posSeen.slice();`，返回后 `drRepKeys = [];` |
| | `recordDraw` | `const key = drPosKey(this.board, this.phase, this.turn);` |

- 仅 AI 档生效：`jitterTie = limitMs > 700` —— 普通 `skIterDeep(…, 2, 800)` / 困难 `(…, 4, 1500)`（达拉 `drIterDeep(…, 2, 800)` / `(…, 4, 1500)`）触发；**提示档（`depth, 700`，`jitterTie=false`）与简单档不读重复表**（提示保持确定性、简单档保持原行为）；胜分着法（≥ MATE−1000，含吃光/入阵等）不受罚。
- 与 RC779 全窗口精确值、RC777 同分随机叠加顺序：先精确求值 → 对真同分 50% 随机 → 对重复局面着法施加惩罚；`-250 / -50` 与 RC780 动物将棋完全一致，三款新游戏口径统一。
- 边界：若人类一方执意重复、AI 无论怎么走都只能回到第 3 次重现，仍按规则判和（和棋判据未改）；`noCap` / 40 轮规则（达拉 80 半回合、苏拉卡尔塔 80 半回合无吃子按子数判）未改。

## 二、自检与门禁

- `tools/selfcheck_ai_guardrails.py`：新增 **RC781 护栏**（两文件 `skRepKeys/drRepKeys` 各 6 处、`skPosKey/drPosKey` 各 3 处、声明/函数/注入/清除/惩罚行/共用键、`jitterTie ? SK_INF/DR_INF : -alpha` 与提示 700ms 调用点仍在）；RC779 旧护栏的 `jitterTie` 计数断言由「恰 4 处」改为「≥5 处」（RC781 新增第 5 处代码引用 + 注释字样，实际 6 处）；banner → `RC781_GUARDRAIL_SELFCHECK`。
- 实测：`RC781_GUARDRAIL_SELFCHECK PASS 122/122`（原 121 + RC781）；`GATES PASS 51/51`。

## 三、构建与最终包

- 构建（hvigor `--no-daemon --max-workers=1 assembleHap`，改 2 个 `.ets`）：`BUILD SUCCESSFUL in 10 min 32 s 701 ms`（CompileArkTS 9 min 52 s 345 ms、PackageHap 12 s 147 ms、SignHap 15 s 786 ms；0 错误）；`arkts_check` 两文件 0 错误；构建日志 `out/build781_run.log`。

- 最终包：`release/onemore-2.1.0-rc781-debug-signed.hap`，**1,042,347,632 B ≈ 994.06 MiB**（较 RC780 **−1,757 B**），SHA-256 `5d5e1adc09a309c3437b55a013656d0094e9bb9de444703d057471d0d29b3752`；版本 2.1.0 / versionCode 2100001、权限 3 条、440 款 / BOARD 48 / 32 语 / 100 成就 / 51 门禁不变。
- 验证瘦身副本 `out/rc781_slim_verify.hap` 885,312,328 B（去 33 文件 156,580,536 B；用后已删）。

## 四、真机验证（onemore_fold，RC781 瘦身验证副本）

- 设备：onemore_fold（2224×2496）安装 RC781 瘦身验证副本（先卸载旧装后 `hdc install` 54 秒；开机前关闭豆包桌面 / 残留 Edge）。
- **苏拉卡尔塔棋**（`--ps gameId surakarta` zh 浅色普通档；人走 26→20，3 次全新冷启动；`out/verify/rc781/tiebreak_rc781.json`）：

| run | SURA_AI 首应 | depth / nodes / value / ms | 自测 |
|---|---|---|---|
| 0 | step 10→15 | 2 / 375 / −2 / 31 | `SURAKARTATEST PASS` 10/10 |
| 1 | step 7→14 | 2 / 375 / −2 / 40 | `SURAKARTATEST PASS` 10/10 |
| 2 | step 7→14 | 2 / 375 / −2 / 44 | `SURAKARTATEST PASS` 10/10 |

  → 3 次出现 2 个不同应手（10→15、7→14，与 RC779 抽样一致）→ 补丁未改变全窗口精确值 / 同分随机行为；双方尚未形成重复局面的开局，偏向第 2 次重现的轻罚（−50）也未干扰正常选步。
- **达拉棋**（`--ps gameId dara` zh 浅色普通档；人首手中心 14 落子，3 次全新冷启动）：

| run | DARA_AI 首应 | depth / nodes / value / ms | 自测 |
|---|---|---|---|
| 0 | drop to=9 | 2 / 870 / −102 / 151 | `DARATEST PASS` 11/11 |
| 1 | drop to=17 | 2 / 870 / −102 / 191 | `DARATEST PASS` 11/11 |
| 2 | drop to=28 | 2 / 870 / −102 / 93 | `DARATEST PASS` 11/11 |

  → 3 次 3 个不同落点（9、17、28）；`depth=2 nodes=870 value=−102` 与 RC779 / RC780 抽样同值，自测 11 项全过。
- 说明：本轮真机验证覆盖「补丁后内置自测 + 普通档抽样行为正常」；**重复规避惩罚路径在该两游戏上的行为级前后对照未做**（没有苏拉卡尔塔棋 / 达拉棋的自动对弈驱动）——同一机制的设备行为级证据来自 RC780 动物将棋自动对弈（修复前 26 手三次重复和棋 → 修复后两局 18 手被 AI 将死）。
- 本轮无界面 / 文案 / 注册表改动，未重跑 32 语矩阵；模拟器已停、瘦身副本与临时 dump 已清。

## 五、文档与提交

- 提交并推送 `backup/hp-main-20261218`（`HEAD` 与 `git ls-remote` 一致、工作树干净；提交短哈希见 `out/rc781_round59_meta.json`）。改动：`GSurakarta.ets`（1,007→1,024 行）、`GDara.ets`（922→939 行）、`tools/selfcheck_ai_guardrails.py`（RC781 护栏 + RC779 旧护栏 `jitterTie` 计数放宽 + banner）、新增 RC781 文档、README / 交付总览 / 最终验收 / 交接同步。
- 证据：`out/verify/rc781/tiebreak_rc781.py`、`tiebreak_rc781.json`、`rc781_meta.json`；`out/rc781_round59_meta.json`、`out/rc781_hap_info.json`、`out/rc781_gates.txt`、`out/rc781_selfcheck.txt`。

## 六、遗留

- **行为级前后对照缺口**：苏拉卡尔塔棋 / 达拉棋没有像动物将棋 `rc778_autoplay.py` 那样的自动对弈驱动，本轮未能在真机上复现「AI 原本会走向三次重复和棋 → 补丁后主动求变」的对局；机制与动物将棋完全相同（同 `-250 / -50` 惩罚、`jitterTie` 门控、共用键函数），自检 122/122、自测通过、普通档抽样正常。
- 惩罚强度启发式（第 3 次重现 −250、第 2 次重现 −50）同 RC780，未按各自评估尺度单独标定；两游戏评估分值量级与动物将棋不同（动物将棋子力 150–430，苏拉卡尔塔 / 达拉 100–1600），−50 轻罚的相对权重需实战观察。
- 仅 AI 档（普通 800ms / 困难 1500ms）生效；提示档（700ms）与简单档不读重复表；人类执意重复仍按规则判和；`noCap` / 40 轮规则未改。
- 完整 1.04GB RC781 包未在设备安装（仅瘦身副本 885,312,328 B）；未重跑 32 语矩阵（无 i18n / 界面改动）；更小分辨率、翻译母语审校、三款新游戏接 LAN / 风格包、RC780 补验所列其它遗留不变。
- 既有大方向遗留不变：真机（非模拟器）性能、真实 GRAVITY 方向实机、LanLobby 房间行 / StatsCard 桌件真机展示、皮肤 / 风格包 / 端侧 AI / 周期任务、其余候选新游戏（法诺罗纳 / 鬼手棋 / 克里比奇等）。
- 磁盘：C 14.86 GB / D 16.64 GB（C 低于 20 GB 报告线；D 因构建继续回落，后续构建前请先清 `entry/build` 旧产物）。
