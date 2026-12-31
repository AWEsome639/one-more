# RC797：新游戏 #452 金拉米 Gin Rummy —— 10 张双人拉米 · 最佳分组 DP · 敲牌 / 金拉米 / 反敲（标准口径 a）· 贴牌搜索 · 三档 AI · 提示，451 款 / CLASSIC 65 / MATH 68 / BOARD 52 / 32 语

> 2026-12-31 第 87 轮（承接第 84 轮切片）｜**最终包 `release/onemore-2.1.0-rc797-debug-signed.hap` 1,047,685,984 B（999.15 MiB，较 RC796 +531,709 B）/ SHA-256 `b38dd9ce8205c9959951cf12bda24016dc71e0cbcafdf5db2cddedccbf59956a`**；最终构建 `BUILD SUCCESSFUL in 18 min 10 s 374 ms`（CompileArkTS 17 min 10 s 768 ms；PackageHap 11 s 335 ms；SignHap 12 s 281 ms）；**451 款 / CLASSIC 65 / MATH 68 / BOARD 52 / 32 语 / 100 成就 / 51 门禁**；真机 32 语浅色 32/32 + 深色 32/32。

## 一、规则定稿（金拉米 Gin Rummy，本应用明确边界）

- **牌**：52 张 `card=suit*13+(rank-1)`，suit 0=♣ 1=♦ 2=♥ 3=♠；rank 1..13（A=1,J=11,Q=12,K=13）；标签=花色符+点数；余牌点数 A=1、2–10 面值、J/Q/K=10。
- **开局**：洗牌（`GrRng`：seed 归一 mod 2^32 且 0→1；LCG `(s*1664525+1013904223)%2^32`；Fisher–Yates i=51..1，每 shuffle 51 次 pick）；`deck[0..9]`→你、`deck[10..19]`→电脑；`deck[51]` 为弃牌堆初始顶牌；`deck[20..50]` 为牌堆（`deck[50]` 为堆顶，31 张）。每局新种子；每局轮换先手。
- **回合**：① 摸牌（牌堆顶或弃牌堆顶）；② 手牌 11 张：弃 1 张后轮到对方，或敲牌（弃 1 张后其余 10 张最佳分组余牌 ≤10）。轮到摸牌时牌堆为空 → 本局作平局。
- **成组**：刻子=同点数 3 或 4 张（kind 1）；顺子=同花色连续 ≥3 张（kind 2），A 只能当 1（A-2-3 合法；Q-K-A、K-A-2 非法）。最佳分组使余牌点数和最小（同余牌取成组张数更多）。
- **贴牌与余牌口径（标准口径 a）**：普通敲牌时防守方把能接的牌贴到敲牌者摊开的牌组上（刻子 3 张可补第 4 张；顺子两端逐张延长，A 最低 K 最高；每张只用一次），以最小化贴后自己最佳分组余牌为目标（同余牌取贴出点数更大者）。贴后：敲牌者余牌 < 防守方余牌 → 敲牌者得差值；防守方余牌 ≤ 敲牌者余牌 → 反敲，防守方得差值 + 25。金拉米（敲牌后余牌 0）：防守方不能贴牌，敲牌者得防守方 10 张最佳分组余牌 + 25。
- **胜负**：先到 100 分赢得整场；胜分 `max(20, 100 − 5×提示次数)`，负分 20；提示 3/2/1 次。

## 二、引擎 `entry/src/main/ets/games/GGinRummy.ets`（1005 行原创 ArkTS，含 t8 轻量化后的自测）

- 纯逻辑：`GrRng/grShuffle/grSortCards/grRmCard`；`grEvalHand`（直接枚举刻子/顺子成组 + 位掩码 DP，分数=成组点数×16+张数）；`grKnockInfo`（11 张逐张试弃，余牌最小→弃面值大→card 小）；`grLayoffOptimize`（顺子两端选项 × 刻子第 4 张子集搜索，最小化 `grEvalHand(remaining).dead`，平局取贴出更多）；`grKnockResolve/grDrawEnd/grNewGame/grNextRound/grTake/grDiscard/grKnock`；AI：`grPot`（对子+同花相邻/隔一潜力）、`grQuickKd`、`grExpectedStockKd`、`grAiDrawChoice/grAiAct`；提示 `grHintFor`；整场自对弈 `grPlayAiGame`（仅供离线镜像调参，**不再**在设备端自测里跑）。
- 三档 AI：0 简单随机；1 普通（拿弃牌顶仅当可降低最佳余牌；弃牌取最小余牌；余牌 ≤10 即敲）；2 困难（拿弃牌顶当且仅当估算余牌 < 未见牌期望余牌 + 1.5；不能敲时弃牌按 `−余牌 + 0.3×潜力` 选最优；余牌 ≤10 或金拉米即敲）。仅用公开信息。
- UI：`gico_gin_rummy` + 标题/标语；比分行「你 {0} · 电脑 {1} · 第 {2} 局」；状态行 +「牌堆 {0} · 弃牌堆 {1}」；高 44 消息行；工具行 提示(n)/重开/怎么玩 ▾；电脑牌背行（结算揭示）；摸牌 / 弃牌堆顶「拿弃牌」；「手牌 · 余牌点数 {0}」+ Flex 换行手牌按钮（红 #DC2626 / 黑 #1F2937；象牙 #FFF7E6；选中 #FDE68A + 边 #F59E0B；未到弃牌阶段禁用呈淡色）；弃牌/敲牌（回合结束变「下一局」）；终局重开；规则长文。`LanRace.noteStart()/noteDone()`；`onFinish{gameId:'gin_rummy', solved, score, durationMs}`。
- **GINTEST t1..t8（真机 32 语全部 PASS）**：t1 牌编码/标签/牌值（`♣A/♣K/♥Q/♠A/♠K`、`grVal(8)=9, grVal(9)=10, grVal(12)=10`；**曾把 grVal(9) 误写为 9（card 9 是 ♣10）**）；t2 最佳分组；t3 A-2-3 合法 / Q-K-A 非法 / J-Q-K 合法 / K-A-2 非法；t4 金拉米手/恰 10 可敲/不可敲手；t5 贴牌（laid [♣4,♣8,♣K] 22、余 7）；t6 seed 12345 发牌（你 `♣8 ♦3 ♦6 ♦J ♦K ♥4 ♠3 ♠6 ♠7 ♠J`、电脑 `♣5 ♣10 ♣J ♦4 ♦9 ♥3 ♥9 ♥Q ♠2 ♠8`、弃牌顶 `♣2`、牌堆顶 `♣A`）；t7 五例结算 25/8/34/70/120；**t8 轻量 AI 单步断言**（stA 11 张可敲→三档都 knock & 弃 37；stB 不可敲→普通弃 22、困难弃 37（潜力）；stC 摸牌→普通 1/困难 1；stD→普通 0/困难 1）。

## 三、独立原型 `out/verify/rc797/gr_ref.cjs`（主口径 a，77/77 断言 PASS）

- 断言 77/77；500 随机 10/11 张手牌 DP vs 独立暴力 0 不一致；300 随机敲牌局面贴牌 vs 暴力 0 不一致；150 随机 11 张 auto 弃牌 vs 暴力 0 不一致；确定性重跑核心哈希一致。
- 1000 局随机策略：不变量 4,056,077 次违规 0；平均 23.50 局/场；敲牌 15.32% / 金拉米 0.21% / 反敲 0.0043% / 平局 84.47%；先手 52.00%。
- 三档 AI 600 局：easy vs normal **normal 600:0**；normal vs hard **hard 328:272（54.67%）**，平均 10.27 局/场、金拉米 2.19%、**反敲 4.71%**、先手 54.67%；hard vs easy **600:0**。口径 (a) vs (b) 敏感性：反敲 3.54% vs 0%。
- 引擎镜像 300 局：hard vs normal 54.7%（164:136）、普通 vs 简单 240:0、困难 vs 简单 224:0；调参见原型 I01/I04 与 RC797 切片记录。

## 四、图标与 i18n

- 图标：豆包水彩候选 A（酒红金玫瑰牌背 + 象牙牌面扇形 + 金色光晕）；`gico_gin_rummy.png` **155,021 B / sha256 `af3f4fc155b183e81f73cd26d27532c960d6392910f7850dce3a12b1e0c93b25`**（256 RGBA）；`IconTint #E3C7A3`（451）；`assets/rc797_gin_rummy/`（icon_raw_1024 2,803,344 B、icon_src_1024 2,047,026 B、PROVENANCE round 84/RC797/#452）。
- i18n：30/30 validate errors=0（12 语专名 Gin Rummy 与 en 相同各 2 expected warning：fr/de/es/pt/it/nl/sv/da/nb/fi/tr/vi）；**32 键** = 31 新 DICT 行 + 既有键 `电脑思考中…` 沿用（merge `reuse=1`），各 31 列；GAME_NAME/GAME_TAGLINE 各 1 行 ×31；HowTo `gin_rummy` 31 语 × 3 段 = 93 段（entries 451）。

## 五、构建（共 3 次，含 2 次真机缺陷修复）

| # | 时间 | 耗时 | 产物 | 结果 / 原因 |
|---|---|---|---|---|
| 1 | 12:49:35→13:27:39 | 37m55s410（CompileArkTS 36m41s145） | 1,047,680,062 B | 真机启动 **appfreeze THREAD_BLOCK_6S**：GINTEST t8 在 UI 线程同步跑两局完整 AI 对弈（困难档每步 45 张期望） |
| 2 | 13:42:09→14:07:01 | 24m46s048（CompileArkTS 23m48s633） | 1,047,686,043 B / sha `eccbbd44…` | 真机 `GINTEST self=FAIL t1=false`（`grVal(9)===9` 写错，card 9 是 ♣10） |
| **3（最终）** | 14:28:15→14:46:37 | **18m10s374**（CompileArkTS 17m10s768 / PackageHap 11s335 / SignHap 12s281） | **1,047,685,984 B / sha `b38dd9ce…`** | **成功并真机全过** |

- 修复：① t8 从整局 `grPlayAiGame` 改为 4 组单步 AI 决策断言（stA/stB/stC/stD，期望值由 JS 镜像算出；`grPlayAiGame` 保留仅供离线镜像）；② t1 改为 `grVal(8)===9 && grVal(9)===10`。两次修复均同步更新 `selfcheck` 守卫串；`RC797_GUARDRAIL_SELFCHECK PASS 138/138`（253 s）；`arkts_check` 0 错。
- 构建后删 outputs（2,094,874,482 B）；迷你验证包 `rc797_mini_verify.hap` **97,970,664 B（93.43 MiB）**（保留 624 文件 / 删 290 文件 905.2 MB；验后已删）。

## 六、真机验收（onemore_fold，冷启 92 s；临时 `hw.ramSize=1536` / `hw.cpu.ncore=4` → 已恢复 `3072/4`）

- 三探针（`gin_drive.py`，13 键校验 + 摸牌→提示→选牌/弃牌或敲牌→电脑回应→重开）全部 `missing=[]`、`GINTEST self=PASS t1..t8`、`GIN_START diff=1 seed=… target=100 hints=2`：
  - **zh 浅色**：摸牌 `GIN_DRAW who=you from=stock card=♠8 stock=30`；提示 `GIN_HINT kind=discard_card card=♣10 dead=70 hintsLeft=1`；弃牌 `GIN_DISCARD who=you card=♣10 dead=70 stock=30 waste=2`；电脑 `GIN_DRAW who=ai from=stock card=♣2 stock=29` + `GIN_DISCARD who=ai card=♥10`；重开 → 新 `GIN_START seed=1255985486`。
  - **en 深色**：摸 ♥4；提示 ♥9（余牌 42）；弃 ♥9；电脑 **拿弃牌堆 ♥9**（`from=discard`）再弃 ♣J；重开新 seed。
  - **ar 深色 RTL**：摸 ♥6；提示 ♦J（余牌 50）；弃 ♦J；电脑拿弃牌 ♦J 再弃 ♣K；重开新 seed。
- **32 语矩阵**：浅色 **32/32 全过（457 s）** + 深色 **32/32 全过（476 s）**；每语 13 键命中 + `GINTEST self=PASS` + `GIN_START diff=1 … hints=2`；`nTexts` 最小 38；截图 `mx_*.jpeg` 64 张 12,802,781 B + 探针 `gin_*.jpeg` 6 张 1,156,921 B。Lead 目检 zh 浅色 / en 深色截图：标题/标语/比分行/状态行/消息/工具行/电脑牌背/摸牌·弃牌堆/两行手牌/弃牌·敲牌均无截断、深色可读（未摸牌时手牌为禁用淡色属预期）。
- 事故记录：重装后一次模拟器冷启 234 s 上线但随即掉线（HostFreeMemMonitor 低内存风险 + 残留 Emulator.exe 卡死致 CLI 报 already running）；强杀残留 Emulator/crash-service 后重启 148 s 上线（最终一次 92 s），memwatch 全程 Trim DSH。

## 七、磁盘清理（奥森 2026-12-31 指示「直接清理空间」）

- 删除 `release/` 下 62 个过旧 HAP（RC728–RC793），保留 **RC794/RC795/RC796**；释放 **34.61 GB**（`C:\dsh-work\cleanup-20261231-release-oldhaps.json`）。D 盘 9.13 GiB → **43.74 GiB**，构建/真机顺利完成。
- 构建/验证后收尾：C **12.34 GiB** / D **42.75 GiB**（均 >20GB 线）；模拟器已停、config 恢复 3072/4、mini 与 tmp qcow2 已删、memwatch 脚本已杀。

## 八、遗留

- 困难 vs 普通 54.7%（原型 54.67%）属清晰但非压倒性；简单对普通/困难 0%。
- 敲牌者并列最优拆法：原型确定性规则与实装位掩码 DP 枚举顺序不保证逐位一致（罕见手牌小差异，原型 I04）。
- 30 语未母语审校；12 语专名与 en 相同（各 2 warning）；`电脑思考中…` 沿用旧键译文；GINTEST 启动自测阻塞 ~1.1 s（t1..t8 在 UI 线程，已无冻结风险但略增启动耗时）。
- 规则长文在按钮下方需下滑；手牌/牌堆行钉 Ltr；深浅色/皮肤未做全量实拍（仅抽检 zh 浅色 / en 深色 / ar RTL 探针截图）。
- RC798 端侧 AI 与 RC799 arm64 运行时（8.04 MB）已备好但未接入 App（等后续轮次）；商店单包体积上限未查。
- `onemore_fold` userdata 现为 RC797 迷你验证包；RC798/RC799 切片文档仍以「最新包 RC796、RC797 待构建」的历史表述记录，以本文件与 README 顶部为准。
- 既有遗留不变：GAME_NAME 孤儿行 life/sieve、ur 深色首启底部按钮、Onitama 真机项。
