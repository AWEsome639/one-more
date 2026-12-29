# RC777：AI 同分最优步随机化（苏拉卡尔塔棋 + 达拉棋）—— 打破普通/困难档确定性来回和棋

> 2026-12-29 第 52 轮｜RC776 真机自动对弈暴露：普通档 AI 完全确定，人类若也按同一确定性策略走子，双方会 18→24 / 24→18、20→26 / 26→20 来回走到**三次重复和棋**（`DARA_END outcome=draw reason=repeat score=35 my=12 ai=12 hintsUsed=1 moves=32 noCap=8`，全程 0 吃子）。本轮对两款新游戏（#439 苏拉卡尔塔棋、#440 达拉棋）的 AI 搜索做**根节点同分最优步随机化**：只改变「多个走法同为最优时选哪一个」，不改变搜索深度、限时、评估函数、计分、日志与任何界面/文案。
>
> 最终包：`release/onemore-2.1.0-rc777-debug-signed.hap`，**1,041,772,636 B ≈ 993.51 MiB**（较 RC776 **+7,074 B**），SHA-256 `fb7f1c12d7ed74ff3896cb2551a0b5be41e82c2e1c2628ff5395c493e44dc9e2`；`BUILD SUCCESSFUL in 19 min 12 s 43 ms`（CompileArkTS 18 min 1 s 527 ms、PackageHap 13 s 388 ms、SignHap 17 s 109 ms；0 错误）。439 款 / BOARD 47 / 100 成就 / 51 门禁 / 32 语 / 权限 3 条均不变；**零 i18n、零注册表、零 HUD 改动**。

## 一、改动（2 个文件，各约 12 行）
- `entry/src/main/ets/games/GSurakarta.ets` 的 `skIterDeep` 与 `entry/src/main/ets/games/GDara.ets` 的 `drIterDeep`：
  - 新增 `const jitterTie: boolean = limitMs > 700;` —— AI 档为普通 `skIterDeep(..., 2, 800)` / 困难 `(..., 4, 1500)`，提示 `skHint/drHint(..., 700)` 不触发 → **提示保持确定性**；
  - 每层迭代在 `orderFirst(prevBest)` 之后，对 `ordered[1..]` 做 Fisher–Yates 随机打乱（保留上一层最优步优先）；
  - 根节点遍历更新最优时：`if (v > localV || (jitterTie && v === localV && v > -INF && Math.random() < 0.5)) { localV = v; localBest = ordered[i]; }` —— 仅当新走法与当前最优**值完全相等**时以 50% 概率替换，因此返回步仍是该层 αβ 记录下的最优/并列最优步；
  - `depthMax`、`limitMs`、`skOrderFirst`、`skEasyPick/drEasyPick`、`skChooseAi/drChooseAi`、评估、日志、计分一行未改。
- 设计要点：随机性只落在「同值并列」上——任何严格更优的走法仍会被选中（`v > localV`）；节点数/值不变（见真机：同局面各次 `nodes=334–335 value=-102`、`nodes=148 value=-2`）。
- `tools/selfcheck_ai_guardrails.py`：新增 RC777 护栏（两文件含 `const jitterTie: boolean = limitMs > 700;`、`if (jitterTie) {`、`v === localV`、`Math.random() < 0.5`；AI 调用 800/1500 与提示 700 的调用点原样）→ **`RC777_GUARDRAIL_SELFCHECK PASS 118/118`**。

## 二、构建与最终包
- 起点 HEAD `bca12373`（第 51 轮补验，HAP=RC776）。
- WMI `out/run_build777.cmd` → `out/run_build770_fg.cmd`（hvigor `--no-daemon --max-workers=1 assembleHap`，01:33:25 启动）：**`BUILD SUCCESSFUL in 19 min 12 s 43 ms`**；0 错误，WARN 仅既有风格/弃用提示。
- 最终包 `release/onemore-2.1.0-rc777-debug-signed.hap` **1,041,772,636 B（993.51 MiB）**，SHA-256 `fb7f1c12d7ed74ff3896cb2551a0b5be41e82c2e1c2628ff5395c493e44dc9e2`；较 RC776 +7,074 B。瘦身验证副本 `out/rc777_slim_verify.hap` 884,845,341 B（去 33 文件 156,470,238 B：`ets/sourceMaps.map` + 3 个可选环境音 + 29 张非 zh/en 深色语言文化背景；与 RC776 同口径；**完整 1.04GB 包未设备安装**）。

## 三、真机验证（onemore_fold，RC777 验证瘦身副本，zh 浅色，普通档）
- **内置自测**（hilog）：`DARATEST PASS t1=true t1b=true t2=true … t10=true ms=513 nodes=4012 hintDepth=2 hardDepth=4`；`SURAKARTATEST PASS t1=true … t10=true ms=556 nodes=6678 hintDepth=2 hardDepth=3`；初始界面 9 条 zh 本地化串命中（标题/标语/胶囊/状态/消息/按钮不变）。
- **达拉棋：同一初始局面 6 次冷启动**（每次全新对局，人类第一步都点中央 14 号格，电脑普通档应手；日志 `out/verify/rc777/dara_tiebreak_log.txt`）：

| 次数 | 电脑首手落点 | 深度 | 节点 | 耗时 | 值 |
|---|---|---|---|---|---|
| 0 | **11** | 2 | 335 | 45ms | -102 |
| 1 | **10** | 2 | 335 | 42ms | -102 |
| 2 | **19** | 2 | 334 | 37ms | -102 |
| 3 | **23** | 2 | 334 | 57ms | -102 |
| 4 | **25** | 2 | 334 | 38ms | -102 |
| 5 | **10** | 2 | 334 | 21ms | -102 |

  → **6 次出现 5 个不同落点 {10,11,19,23,25}**，全部为同一极小极大值 −102、同深度 2、同量级节点数；**RC776 同局面固定 `to=0`**（确定性）。
- **苏拉卡尔塔棋：同一开局 5 次冷启动**（人类都走 `26→20`，电脑普通档应手；`out/verify/rc777/surakarta_tiebreak_log.txt`）：

| 次数 | 电脑应手 | 深度 | 节点 | 耗时 | 值 |
|---|---|---|---|---|---|
| 0 | **11→16** | 2 | 148 | 15ms | -2 |
| 1 | **6→12** | 2 | 148 | 16ms | -2 |
| 2 | **9→14** | 2 | 148 | 7ms | -2 |
| 3 | **8→14** | 2 | 148 | 17ms | -2 |
| 4 | **8→15** | 2 | 148 | 17ms | -2 |

  → **5 次出现 5 个不同应手**（11→16、6→12、9→14、8→14、8→15），全部深度 2、148 节点、值 −2；**RC776 同局面固定 `7→14`**。
- 结论：两款新游戏在普通档下已能对同一局面给出多个并列最优的不同走法，双方不再因同一确定性策略轻易陷入两次来回即三次重复的和棋；自测、启动、初始文案与提示路径（700ms 确定性）均正常。

## 四、边界与遗留
- 随机化只解决「同值并列」；若某局面存在唯一严格最优步，双方仍可能重复走向和棋（规则上正常）；困难档（1500ms）走同一代码路径但未做多次抽样统计；简单档本就随机（前三名 60/25/15）未改；提示保持确定性（代码路径 700ms，不触发 jitterTie）。
- 本轮未改界面/文案/DICT/HowTo，因此第 51 轮的 32 语浅/深色矩阵与规则页实拍结论对 RC777 仍成立（本地化串与布局未变）；但未在 RC777 上重跑 32 语矩阵（仅 zh 验证初始 9 串与自测）。
- 完整 1.04GB RC777 包未在设备安装（仅瘦身验证副本）；两款新游戏仍建议上线前母语审校；未接 LAN（白名单 55 款）与风格包；成就走全局体系。
- **磁盘：C 15.00 GB / D 10.58 GB 可用，均低于 20 GB 报告线，D 已接近 10 GB 硬停线（后续应避免继续出包/清理自有旧产物后再推进）**。
- 其它既有遗留不变：真实 GRAVITY 方向实机、游戏内语义符号 emoji、LanLobby/StatsCard 真机展示、皮肤/风格包/端侧 AI/周期任务、其余候选新游戏。
