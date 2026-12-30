# RC790：新游戏 #445 行动线 Lines of Action —— 8×8 抽象连接棋（步数=整线棋子数，先连通者胜），444 款 / BOARD 51 / 32 语

> 2026-12-30 第 77 轮｜最终包 `release/onemore-2.1.0-rc790-debug-signed.hap` **1,044,743,520 B（996.35 MiB，较 RC789 +399,965 B）** / SHA-256 `5ecfd3fa2c13c5483f93c41a427eaf4ab2e727e821e7b9980db705b0f1bc73d3`；最终构建 `BUILD SUCCESSFUL in 28 min 0 s 385 ms`（CompileArkTS ≈27 min 13 s，13:28:42→13:55:55；PackageHap 19 s 284 ms；SignHap 27 s 18 ms）；**444 款 / BOARD 51 / CLASSIC 60 / 32 语 / 100 成就 / 51 门禁**。

## 一、规则（本应用明确边界）

- **棋盘与初始摆子**：8×8。你（黑方）占上、下两行除四角外的 6 格（共 12 子）；电脑（白方，本应用以蓝色圆子显示）占左、右两列除四角外的 6 格（共 12 子）；四角为空。**黑先**（你是黑方，先走）。
- **走法**：每步沿横 / 竖 / 斜直线移动一子，**步数 = 该整条线上的棋子总数**（敌我皆计，含该子自身），必须走满，可在该线上任选方向。可以越过己子；不能越过敌子；不能落在己子上；落到敌子上即吃掉它。
- **胜负**：己方所有棋子 8 邻接（横/竖/斜）连成一个整体即胜；**只剩 1 子也算连通（即胜）**。一步使双方同时连通按现代比赛惯例判和。
- **其他终局**：轮到你时无合法着法判负；同一局面（棋盘 + 行棋方）第三次出现判和；连续 50 回合（双方各 50 步 = 100 步）无吃子判和。
- **难度**（`GameDiff.of('lines_of_action')`；只影响电脑棋力与提示次数，AI 只读棋盘公开信息，不作弊）：简单 = 随机合法走法（能一步胜则走），提示 3 次；普通 = 固定 2 层搜索（同分随机），提示 2 次；困难 = 迭代加深至 3 层（时限 900ms），提示 1 次；提示 = 3 层确定性搜索（500ms）。
- **得分**：胜 100 / 和 40 / 负 20，每提示 −5，最低 20。
- **日志**：`LOA_START / LOA_MOVE / LOA_AI / LOA_NOMOVE / LOA_HINT / LOA_END / LOATEST`。**自测**：`LOATEST t1..t8`（初始 12/12 子 + 四角空 + 线计数 6/2/2/2 + 开局 36 步；走法（0,1）3 步 / 落敌吃子 / 不可越敌 / 不可落己子；连通含斜邻 / 单子 / 两群；胜/和（同时连通）/负（吃后对方单子）/无步负分；提示与得分；AI 立即胜 + 小棋盘确定性；随机自对弈 sim 22、33 全终局；33 可复现）。

## 二、交付数据

| 项 | 值 |
|---|---|
| 新游戏文件 | `entry/src/main/ets/games/GLinesOfAction.ets` 786 行 / 35,517 B（原创引擎 + αβ 搜索三档 + 提示 + 自测；自测已改为 **异步分阶段**：t1..t6 同步 + t7/t8 三个定时时段，避免主线程 >6s 冻结） |
| 注册表 | `GameRegistry.ets` +1 行：`id: 'lines_of_action'`，BOARD 50→51，444 款；icon 🔗，Palette.emerald，Difficulty.NORMAL，baseXp 20 |
| 接线 | `GameIcons.ets` case → `gico_lines_of_action`；`IconTint.ets` case → `#AE9B7C`（cases 443→444）；`GameHost.ets` import + 内容高判定 + 渲染分支 |
| 名称/标语 | `I18n.ets` GAME_NAME / GAME_TAGLINE 各 +1 行 `lines_of_action`（各 31 语列：en + 30 译文含 zh-Hant） |
| 界面字典 | `GameI18n.ets` DICT **+14 新行 × 31 语列**；另 **13 个通用键复用既有 31 语行**（你 / 电脑 / 提示 / 重开 / 怎么玩 / 第 {0} 步 / 你赢了！ / 和棋 / 电脑赢了 / 电脑正在思考… / 吃子 / 电脑赢了，再来一局试试？ / 提示次数用完了，靠你自己啦！） |
| 规则页 | `GameHowTo.ets` 新增 `lines_of_action` 块：31 语种数组 × 3 段 = 93 段 |
| 图标 | `entry/src/main/resources/base/media/gico_lines_of_action.png` 256×256 RGBA 151,512 B sha256 `79713041c1798ce4c51b0eefd3d214074f0e6778eb9b5552d255a81b54ef8c36`；`assets/rc790_lines_of_action/`（icon_raw_1024.png 1,752,765 B sha 33396c0b…；icon_src_1024.png 1,932,109 B sha a79bc8f0…；PROVENANCE.json tint `#AE9B7C` 圆角 224） |
| 翻译 | `out/loa_i18n/`：`source_pack.json`（name/tagline/howto×3/dict×14）→ 6 路翻译子代理 × 5 语 → 30 语 `out/<lang>.json` → `validate.cjs` 全部 0 errors（fr/de 仅 name 与 en 相同 2 warning）→ `merge.cjs` 合并（备份 `before/*.before-rc790`） |

## 三、自检 / 门禁

- 自检新增 **RC790 护栏**：`GLinesOfAction.ets` 引擎/自测/接线断言 35 串（含 `im.length === 36`、`laAfter(bd…)==0` 同时连通判和、`laAfter(bl…)==-1` 吃后对方单子判负、`laScoreOf(1,0)===100 && laScoreOf(1,2)===90 && laScoreOf(3,0)===40`）、`GameRegistry` 444 款 / BOARD 51 / CLASSIC 60、`IconTint` 444 例 + `#AE9B7C`、`GameIcons`/`GameHost` 接线、`I18n` 两行 31 列、`GameI18n` 14 新键各 31 列、`GameHowTo` 31 语 × 93 段、图标字节/sha256/PNG 头/PROVENANCE；旧护栏计数适配（RC784 BOARD ≥50；RC788 443→444、13733→13764；RC789 443→444、BOARD 50→51、tint 443→444）；banner `RC790_GUARDRAIL_SELFCHECK`。
- 结果：**`RC790_GUARDRAIL_SELFCHECK PASS 131/131`**；**`GATES PASS 51/51`**；`arkts_check` 8 个改动文件 0 错误 0 警告。

## 四、参考原型（`out/verify/rc790/loa_ref.py`）

- 复跑：`LOA_TEST fails 0`｜初始合法走法 **36**｜零步/吃子/封锁/连通/胜负/和棋断言全过；随机自对弈 40 局全部终局（均 143.5 步、max 225）。走法计数、连通判定、胜负判据与 ArkTS 侧 `LOATEST` 一致（各实现 RNG 序列独立）。

## 五、构建（3 次，如实记录）与自测冻结问题的修复

- **build 1**：`BUILD SUCCESSFUL in 26 min 49 s 581 ms`（CompileArkTS 25 min 52 s 84 ms）→ HAP 1,044,740,287 B / sha `fff69ed6…`。真机 `LOATEST PASS` 但自测同步耗时 **8.4 s** → 触发系统 `THREAD_BLOCK_6S` appfreeze（`onAbilityDied` 杀进程）。
- **build 2**：压缩自测（小棋盘确定性 + sims 仅 [22,33]）→ `11 min 11 s 933 ms` → HAP 1,044,743,818 B / sha `49097edc…`。真机第一轮 2.6 s 通过，但随后 ar/en 深色运行自测 7–9 s 又触发冻结（模拟器性能浮动）。
- **build 3（最终）**：**自测改异步分阶段**（t1..t6 同步；t7 `sim(22)`、t8 `sim(33)`×2 各自 setTimeout 60ms 分段）→ `BUILD SUCCESSFUL in 28 min 0 s 385 ms` → **最终 HAP 1,044,743,520 B / sha `5ecfd3fa…73d3`**。真机 `LOATEST self=PASS t1..t8（sims 22:0@107 33:0@93）` 耗时 ≈2.4 s，无冻结。
- 同期主机换页严重（页面文件 8GB、空闲内存 1.4–2.5GB），三次 CompileArkTS 分别 25m52s / 10m26s / ≈27m13s；期间用 `memwatch789.ps1`（EmptyWorkingSet Trim DSH 工作集）维持空闲内存；编译期间停模拟器让路。

## 六、真机验证（onemore_fold，最终包 `5ecfd3fa…`）

- 环境事故与恢复（如实）：验证中途模拟器多次因**主机空闲内存 <3GB** 启动极慢（镜像校验 2–8 分钟）→ 被 boot 超时看门狗 `sysrq triggered crash`（Kernel panic）反复杀掉；期间做了：清 Edge 可再生缓存 1.67 GB（`cleanup-20261230k.json`）、清 Doubao CLI 日志/沙箱 1.85 GB（`j`）、清 Doubao 桌面 update/sandbox_runtime/gecko_cache 4.30 GB（`l`）、关掉凌晨遗留的 WindowsTerminal 窗口（529 MB 工作集）、把 `onemore_fold` 的 userdata.img.qcow2 备份到 D 后重置（`m`，全新 userdata 5120MB /data 权限 5.7G）、最后在空闲 4.26 GB + 单一 memwatch 守护下冷启成功（约 6.5 分钟）。原始 userdata 备份验后已删（`n`）。config `hw.ramSize` 曾 2048→1536→2048 调试，验后恢复 **3072**。
- **探针**（`out/verify/rc790/loa_drive.py`）：`zh` 浅色（最终包）：标题/标语命中、`LOATEST self=PASS`、提示 `LOA_HINT from=1 to=7 value=0 depth=1 nodes=288 hintsLeft=1` → 按提示点选走子 `LOA_MOVE who=0 from=1 to=7 cap=0` → AI 应手 `LOA_AI from=55 to=46 ms=1836` → 重开（新 seed）。`en` 深色：同样全通（AI 2313 ms）。`ar` 深色（RTL）：标题/64 格/提示（from=1 to=7）命中；RTL 下 Row 镜像使按视觉坐标落子为 `LOA_MOVE who=0 from=6 to=0`（仍是合法走法）；**发现 5 语标语措辞差异**（见遗留）。
- **32 语浅/深矩阵**（`out/verify/rc790/loa_matrix.py`，每语 11 键：title/tagline/status/you/ai/target/msg/btnHint/btnRestart/howto/step；期望的 13 个复用键取 GameI18n 实际 DICT 值）：**浅色 32/32、深色 32/32**（32×11 键 × 2 全中；63 张截图共 12,789,247 B 最小 185,378 B，`da` 深色一次截图拉取为空 shot=0 但 45 项文本全中）。期间 fi/ro 因误并发启动深色矩阵被干扰而重跑（fi 还遇首次启动被系统吞掉，重跑即过）。
- 遗留：**5 语（ar/fa/he/hi/ur）首页卡标语与游戏内标语译文措辞略不同**（表意一致，例如 ar 一句多/少 “ببعضها”）：GAME_TAGLINE 行取 pack.tagline，游戏内 `TG('让全部棋子连成一片，先连通者胜！')` 取 DICT 行（均由不同语句作业产生）；矩阵按屏上实际 DICT 文案验收通过。下一轮把两者统一（改 GameI18n 5 格后重建即可）。白方在界面上以蓝色圆子显示（文案仍用「黑/白」传统称谓）；RTL 时棋盘按 Row 自然镜像（坐标标签按逻辑格号）。

## 七、磁盘与清理

- 构建期 D 曾 8.64GB（<10GB）→ 回执 + 删 `entry/build` 可再生输出 HAP（`f`、`i`，各 ~2.09 GB）→ 回升；验证期 C 曾 5.7–8.9 GiB（<10GB 多次）→ 回执 + 上列清理（`j/k/l`）；收尾删瘦身副本 887MB 与旧 userdata 备份 3.5GB（`n`）。当前 **C 11.29 GB / D 10.25 GB**（均 <20GB 报告线）。
- `release/` 历年旧包（约 29.74 GB+）未获奥森同意，未删。

## 八、遗留

- 5 语 tagline/dict 标语措辞未统一（见上，下一轮 5 格修正 + 重建）。
- 新译 30 语未母语审校；13 个复用键沿用全局旧译。
- 白子在界面以蓝色圆子呈现（文案称「白方」）；如要字面「白子」可改配色（需另轮）。
- 既有遗留不变：C/D 均 <20GB；release/ 旧包待奥森；GAME_NAME 孤儿行 life/sieve 待定；ur 深色首启底部按钮出屏待定；Onitama 若干真机未触发；完整 1.04GB 包未装设备。