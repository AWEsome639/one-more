# RC796：新游戏 #451 金字塔接龙 Pyramid Solitaire —— 28 张 7 行金字塔 + 24 张牌堆/废牌 · 明牌规则 · 凑 13 配对 · K 单拿 · 无限翻牌循环 · 提示/撤销/计分，450 款 / CLASSIC 64 / 32 语

> 2026-12-31 第 83 轮｜最终包 `release/onemore-2.1.0-rc796-debug-signed.hap` **1,047,154,275 B（998.64 MiB，较 RC795 +373,629 B）** / SHA-256 `5e14f4b818bb34750d20491538c316a503dba3bb9a6e178b66ba3fc71687d106`；`BUILD SUCCESSFUL in 37 min 37 s 465 ms`（CompileArkTS 36 min 23 s 961 ms；PackageHap 14 s 3 ms；SignHap 23 s 825 ms）；**450 款 / CLASSIC 64 / MATH 68 / BOARD 52 / 32 语 / 100 成就 / 51 门禁**。

## 一、规则（经典 Pyramid Solitaire 单人纸牌；本应用明确边界）

- **牌编码**：52 张 `card = suit*13 + (rank-1)`，suit 0=♣ 1=♦ 2=♥ 3=♠；rank 1..13（A=1、J=11、Q=12、K=13）；标签=花色符+点数（`♣A`、`♥Q`、`♠10`）。
- **布局**：28 张牌摆成 7 行金字塔（`cell(r,c)=r*(r+1)/2+c`，r=0..6 每行 1→7 张，索引 0..27）；其余 **24 张为牌堆**（末尾为顶）；废牌堆初始为空。
- **明牌**：`pyr[cell]` 未拿走且（r==6 最底行 **或** 下方紧邻两格 `cell(r+1,c)`、`cell(r+1,c+1)` 都已拿走）；废牌堆顶（来源编号 **28**）也是明牌来源。
- **走法**：K（rank 13）可单独拿走；两张**不同**明牌来源点数之和 = 13 可一起拿走（废牌只有顶牌能参与，不能 waste+waste；金字塔内点选顺序任意）。走法枚举顺序固定：K（来源升序 0..27 再 28）→ 废牌顶配对 `{a:28, b:升序格}` → 金字塔内配对 `i<j`。
- **翻牌**：牌堆顶 → 废牌堆顶；若牌堆空且废牌非空，先把废牌堆**反转**回牌堆（`recycled=true`）再翻；两者皆空 no-op。不限次数（抽牌序列是固定环 `cards[51]→…→cards[28]` 循环，回收只是旋转）。
- **撤销**：每次**移除**（K/配对）前压入快照（pyr/stock/waste 全量拷贝）；翻牌不入栈；LIFO；空栈撤销不计数；**撤销不恢复提示次数/撤销次数**。
- **胜利**：金字塔 28 格全部拿走即胜（牌堆/废牌无需清空）；胜利后 UI 以 `over` 锁定全部操作（卡片/提示/撤销/翻牌禁用），仅「重开/怎么玩」可用；`statusLine()` 显示「你赢了！」。
- **计分**：胜 = `max(20, 100 − 5×提示次数 − 10×撤销次数)`；提示 3/2/1 次（简单/普通/困难，`pyHintsOf(diff)` 返回 3/2/1），每次提示取走法[0]；提示用尽报「提示次数用完了，靠你自己啦！」；无走法报「没有可配的牌了，撤销一步或重开吧。」。
- **发牌**：`PyRng` 归一化 `seed % 2^32`（负加回，0→1）；LCG `seed = (seed*1664525 + 1013904223) % 2^32`；`pick(n) = floor(next()/2^32*n)`（夹取 0..n-1）；Fisher–Yates `for i=51..1 { j=pick(i+1); swap(cards[i],cards[j]) }`；`pyr = cards[0..27]`，`stock = cards[28..51]`。
- **日志**：`PY_START diff= seed= hints=`、`PY_DRAW card= stock= waste= recycled=`、`PY_KING src= card=`、`PY_PAIR a= b=`、`PY_HINT a= b= hintsLeft=` / `PY_HINT none`、`PY_UNDO undos= left=`、`PY_END score= hints= undos= moves= diff=`、`PYTEST self=…`。

## 二、引擎 `entry/src/main/ets/games/GPyramid.ets`（543 行原创 ArkTS）

- 纯逻辑：常量 `PY_CELLS=28 / PY_ROWS=7 / PY_WASTE=28 / PY_NONE=-2 / PY_DECK=52`；`interface PyPick{a,b} / PyState{pyr,stock,waste} / PyDrawResult / PySnap / PySolveResult`；函数 `pyHintsOf/pySuit/pyRank/pySuitSym/pyRankLabel/pyLabel/pyIsRed/pyScore`、`class PyRng`、`pyCell/pyRowOf/pyColOf/pyShuffle/pyNewState/pyCopyState/pyIsAvailable/pyAvailableSources/pyRankAt/pyLabelAt/pyLegalMoves/pyApply/pyDraw/pyRemaining/pySolved/pySolve`。
- `pySolve(seed)`：贪心（始终取 `pyLegalMoves[0]`，无走法则翻牌），**最多 500 步**（每步=一次移除或一次翻牌）。
- 组件 `GPyramid`：`@State pyr(28)/stock/waste/sel/hintA/hintB/hintsLeft/hintsUsed/undos/undoCount/over/msg/showHelp/tickN`；`undoStack` 为普通数组（`@State undoCount` 驱动撤销按钮 enable）；`reset()` 输出 `PY_START`；`tapCard(src)` 处理 K 单拿/选牌/配对；`draw()/undo()/hint()/finish()`，`onFinish{gameId:'pyramid', solved:true, score, durationMs}`（testing 跳过）。
- UI：`gico_pyramid` + 标题 + 两行标语 → 状态行「剩余 N 张」（胜后「你赢了！」）·「牌堆 x · 废牌 y」→ 高度 44 的消息行 → 工具行 提示 (n)/撤销/重开/怎么玩 ▾ → 7 行 42×44 金字塔卡牌 Button（红 #DC2626 / 黑 #1F2937；明牌象牙 #FFF7E6、被压 #D5D1C6、选中边 #F59E0B、提示边 #2563EB）→ 底部废牌 Button + 蓝色「翻一张牌」Button（#2563EB）→ 规则长文（在按钮下方）。行内 `.direction(Direction.Ltr)` 钉住金字塔 RTL 排列；`LanRace.noteStart()/noteDone()`；`gameId: 'pyramid'`。
- **PYTEST t1..t8（真机 32–108ms 全 true）**：t1 标签/坐标；t2 明牌规则（含被压、底行、废牌顶）；t3 走法枚举与顺序（m3 4 步、m3b 5 步：2 王 + waste+24、waste+25 + 21+22、m3c 空）；t4 `pyApply(s3b, m3b[2])` 状态（waste 空、pyr24/25 拿走、pyr23 明牌）；t5 翻牌/回收；t6 seed 12345 底行 `♣7,♦7,♠A,♣4,♥J,♣Q,♣9`、牌堆顶 `♣2`、shuffle[0..2]=`♣8,♦3,♦J`；t7 无走法空列表；t8 贪心整局：**12345 胜 25 步/41 翻/剩 0**、**2024 负 15 步/485 翻/剩 9**、**777 负 18 步/482 翻/剩 9**。常量由 JS 镜像先跑后回填（手算 t3b/s4c 已按镜像修正）。

## 三、独立原型 `out/verify/rc796/py_ref.cjs`（只读独立实现，41/41 断言 PASS）

- 数值：① seed 12345 前 8 张 `♣8 ♦3 ♦J ♠7 ♠6 ♠J ♠3 ♥4`，底行 `♣7 ♦7 ♠A ♣4 ♥J ♣Q ♣9`，stock 顶 `♣2`；② 贪心 12345 胜 25 步/41 翻（总 66 步），2024 与 777 因**原型 400 步上限**卡死剩 9（引擎上限 500 步，同种子 draws 485/482、同样剩 9，结论一致）；③ 1000 种子贪心胜率 **31.8%**（318/1000），平均 moves 19.342 / draws 274.565，失败全为步数上限；④ 随机策略 500 种子胜率 **36.0%**；⑤ 底行可 13 配对数均值 **1.551**，≥1 对 80.5%、≥2 对 51.2%。
- 边界假设 I01–I15（原型报告）：seed 归一化、提示用尽返回无走法、胜利后锁定、撤销快照不含提示/撤销计数、双空翻牌保持 recycled、K 优先于配对、废牌顶配对优先级影响最大（kings_last 31.9% / waste_pair_last 34.6%）等——实装按规格顺序（K → 废牌配对 → 金字塔配对），并在 UI 胜利即锁定。

## 四、图标（豆包原创水彩，round 83 / RC796 / #451）

- 3 候选（py_icon A / py_icon_b B / py_icon_c C）→ 选 **C**：正面 7 行 1→7 共 28 张象牙卡片 + 金色细边/卷草 + 玫瑰粉五瓣花徽；底部 5 张扇形牌背（深蓝/酒红交替、金菱格与小莲纹）；顶端金色放射光晕；无文字/水印/签名。
- `entry/src/main/resources/base/media/gico_pyramid.png`：**133,456 B**、SHA-256 `f6f13b2873fddb3a250ef88933541ea3c66883d03fd1531ad62f9ae5a4d1eee2`、256×256 RGBA（IHDR `00000100 00000100`、`0806`）；tint **`#DCC2A0`**（72 角度 × 半径 0.40/0.44/0.47，alpha>180，n=216）。
- `assets/rc796_pyramid/`：`icon_raw_1024.png` 2,677,264 B `35cd5604…0217`、`icon_src_1024.png` 1,852,244 B `05b31c73…01ef`（1024 圆角 radius 224 透明底）、`PROVENANCE.json`（round 83 / RC796 / #451）。Lead 已 `read_image` 目检通过。

## 五、i18n（30 语，6 路 tr6-a..f，validate 30/30 errors=0 warnings=0）

- **13 个新 DICT 键 × 31 列**：`金字塔接龙`、标语、`剩余 {0} 张`、`牌堆 {0} · 废牌 {1}`、`请点选两张明牌，或点一张 K 直接拿走。`、`拿走了一对！`、`拿走一张 K！`、`建议：{0} + {1}`、`建议：拿走 {0}`、`金字塔清空啦！🎉`、`没有可配的牌了，撤销一步或重开吧。`、长规则键、**新增按钮键 `翻一张牌`**（en `Draw card`）。
- 为什么新增按钮键：既有共用键 `翻牌` 的 31 语译法是名词复数（en=Flips、fr=Retours、de=Umdrehungen、es=Volteos…），作按钮不自然；故为 #451 新增 `翻一张牌`（由 6 路译路补译 30 语：ja 一枚めくる / ko 한 장 뽑기 / fr Piocher / de Ziehen / es Robar / it Pesca / pt Comprar / ru Взять карту / ar اسحب ورقة / fa یک کارت برگردان / he הפכו קלף / nl Kaart trekken / sv Dra kort / ms Cabut kad / el Τράβηξε κάρτα / mr एक पत्ता उलटा / fil Bumunot ng card / id Ambil kartu / zh-Hant 翻一張牌 等），并把规则长文及其 30 语键中的「翻牌」统一改为「翻一张牌」。
- **复用 7 个既有键**：`提示`、`撤销`、`重开`、`怎么玩`、`你赢了！`、`已撤销一步。`、`提示次数用完了，靠你自己啦！`。
- 合并（`merge.cjs`，注意保留乌尔都语语言代码 `ur`）→ `GAME_NAME`/`GAME_TAGLINE` 各 1 行 × 31 列；`DICT` 13 行 × 31 列；`GameHowTo` `pyramid` 31 语 × 3 段 = **93 段**（entries 450）。

## 六、自检与门禁

- `RC796_GUARDRAIL_SELFCHECK PASS 137/137`（246 s）：RC788..RC795 旧计数升级（449→450 共 16 行，rc788 续行 `all(v==450)`、arrays 13919→13950、CLASSIC 63→64），新增 RC796 块（图标字节/SHA/IHDR/PROVENANCE 83/RC796/tint/icon_src、注册 450/CLASSIC 64/BOARD 52/MATH 68、接线 icons/tint 450/host 分支/import、引擎 48 串、13 个 DICT 键 ×31、I18n 2 行×31、HowTo 31×93）。
- `arkts_check`：`GPyramid.ets` / `GameIcons.ets` / `IconTint.ets` 全部 `ok=true errors=0`（GPyramid warns=28 为预期的严格模式告警）。
- `python tools/check_all.py` → **GATES PASS 51/51**（见收尾提交记录）。

## 七、构建与包

- 单次构建：10:15:01 启动 → 10:52:46 `BUILD SUCCESSFUL in 37 min 37 s 465 ms`（CompileArkTS 36m23s961 / PackageHap 14s003 / SignHap 23s825）；**无失败重试**。
- 最终包 `release/onemore-2.1.0-rc796-debug-signed.hap` **1,047,154,275 B（998.64 MiB）**，较 RC795（1,046,780,646 B）**+373,629 B**；SHA-256 `5e14f4b818bb34750d20491538c316a503dba3bb9a6e178b66ba3fc71687d106`。
- 构建后删除 outputs（`entry-default-signed.hap` + unsigned）**2,093,812,788 B**；**未生成 889MB 瘦身副本**，直接由最终 HAP 生成迷你验证包 `rc796_mini_verify.hap` **97,552,396 B（93.03 MiB）**（保留 623 文件，删 290 文件 / 905.1MB：`bg_/culture_/style_/skin_` 大图 + sourceMaps + ambient wav）。

## 八、真机验收（onemore_fold，现有 userdata 冷启 148 s；临时 `hw.ramSize=1536` / `hw.cpu.ncore=4` → 已恢复 `3072/4`）

- 三探针（97,552,396 B 迷你包）：**zh 浅色** missing=[]、`PYTEST self=PASS t1..t8`、`PY_START diff=1 seed=1242049332 hints=2`、提示 `♥K` → 点走 `PY_KING src=24 card=♥K`、翻牌 `PY_DRAW card=♦Q stock=23 waste=1 recycled=0`、撤销 `PY_UNDO undos=1 left=28`、重开新 `PY_START`；**en 深色** missing=[]、`PYTEST PASS`、提示 `♥7 + ♥6` → `PY_PAIR a=♥7 b=♥6`、翻牌 `♠8`、撤销、重开；**ar 深色 RTL** missing=[]、`PYTEST PASS`、提示 `♦2 + ♦J` → `PY_PAIR a=♦2 b=♦J`、翻牌 `♠3`、撤销、重开。
- 全语言矩阵：**浅色 32/32 全过（488 s）+ 深色 32/32 全过（459 s）**；每语校验 10 项文案（标题/标语/状态/消息/翻一张牌/提示 (2)/撤销/重开/怎么玩 ▾/牌堆 24 · 废牌 0）+ `PYTEST self=PASS` + `PY_START diff=1 hints=2`；`nTexts` 最小 49。
- 证据（`out/verify/rc796/`）：`py_device.json`（3 探针全记录）、`matrix_light.json` / `matrix_dark.json`（各 32 语 allOk + sec + selftest + start）、`mx_*.jpeg` **64 张 13,551,252 B**、`py_*_start/after.jpeg` **6 张 1,219,518 B**、`py_expected.json`、`py_ref_report.{json,md}`、`py_drive.py` / `py_matrix.py` / `py_run_both.py` / `py_mirror.cjs` / `py_ref.cjs`。

## 九、磁盘清理与收尾状态

- 构建前：`cleanup-20261231r.json` 84 项 97MB（ur_i18n 24MB、art_rc795_icon 20MB、verify/rc793 12MB、`out/*.before_*` 旧备份、C 临时 hdc.log 等）→ C 13.40GiB / D 10.17GiB。
- 构建后 D 一度 **9.10GiB（<10GB 告警，已写 `C:\dsh-work\回执\_NOW.txt`）**（release 新增 1.046GB + 迷你包 93MB）；清 `art_rc796_icon` 21MB（`cleanup-20261231s.json`）；验后删迷你包 97,552,396 B、模拟器无 tmp qcow2 残留、memwatch/trim 脚本已杀。
- 收尾：C **13,244,026,880 B（12.33GiB）** / D **9,879,396,352 B（9.20GiB）**；模拟器已停、config 已恢复 3072/4、`onemore_fold` userdata 现为 RC796 迷你验证包（下轮用前请重置 userdata 或重装完整/瘦身包）。

## 十、遗留

- **D 盘 <10GB（9.20GiB）、C <20GB（12.33GiB）**：release/ 已有 37,437MB（RC796 前 29.74GB+ 旧包），只有奥森定夺删旧包才能恢复；本轮已清完自己确定可删的旧产物。
- 部分发牌无解/贪心卡死（1000 种子贪心胜 31.8%、随机 36.0%）；无死局提示，玩家可撤销或重开换新种子。
- 提示/走法严格按规格顺序（K → 废牌顶配对 → 金字塔配对）；原型敏感性实验显示废牌顶配对优先级对比分影响最大，但未擅改规格。
- 胜利后原型建议锁定——实装已用 `over` 禁用全部操作；`pySolve` 500 步上限（原型 400 步）导致 2024/777 的 draws 数字不同但结论一致（剩 9）。
- 30 语新译（含 30 个按钮补译）未母语审校；规则长文位于按钮下方（长页需下滑）；RTL 布局以 `Direction.Ltr` 钉住金字塔/工具行；真机用 97.55MB 迷你验证包（缺 905MB 背景/风格大图），未以完整包/瘦身包装机。
- 既有遗留不变：release 旧包待奥森、GAME_NAME 孤儿行 life/sieve、ur 深色首启底部按钮、Onitama 真机项、C/D <20GB。
