# RC797 切片：新游戏 #452 金拉米 Gin Rummy —— 10 张双人拉米 · 最佳分组 DP · 敲牌 / 金拉米 / 反敲 · 贴牌搜索 · 三档 AI · 提示，451 款 / CLASSIC 65 / 32 语（未构建、未真机）

> 2026-12-31 第 84 轮｜**切片状态**：本轮按 AGENTS 红线（**D 盘 9.18 GiB < 10 GB 停重活并告警**）**未执行 38 分钟编译、未生成 RC797 HAP、未上真机**；**最新可安装包仍为 RC796**（`release/onemore-2.1.0-rc796-debug-signed.hap` 1,047,154,275 B / sha256 `5e14f4b8…d106`）。本轮已完成并提交：规则定稿 + 独立原型（77/77 断言）+ ArkTS 引擎/UI（`GGinRummy.ets` 992 行，`arkts_check` 0 错）+ 图标 + 30 语译文 + DICT/名称/标语/HowTo 合并 + Registry/Icons/Tint/Host 接线 + selfcheck 138/138 + 门禁 51/51 + 文档。下轮磁盘解决后直接构建 + 写驱动跑真机矩阵即可。

## 一、规则定稿（金拉米 Gin Rummy，本应用明确边界）

- **牌**：52 张 `card=suit*13+(rank-1)`，suit 0=♣ 1=♦ 2=♥ 3=♠；rank 1..13（A=1,J=11,Q=12,K=13）；标签=花色符+点数；余牌点数 A=1、2–10 面值、J/Q/K=10。
- **开局**：洗牌（`GrRng` 同 PyRng：seed 归一 mod 2^32 且 0→1；LCG `(s*1664525+1013904223)%2^32`；Fisher–Yates i=51..1，每 shuffle 消耗 51 次 pick）；`deck[0..9]`→你、`deck[10..19]`→电脑；`deck[51]` 为弃牌堆初始顶牌；`deck[20..50]` 为牌堆（`deck[50]` 为堆顶，31 张）。每局用新种子；**每局轮换先手**（round 0 你，round 1 电脑，交替）。
- **回合**：① 摸牌（牌堆顶或弃牌堆顶）；② 手牌 11 张：弃 1 张后轮到对方，或敲牌（弃 1 张后其余 10 张最佳分组余牌 ≤10）。**轮到摸牌时牌堆为空 → 本局作平局**（实现为弃牌后若牌堆空即结束，语义等价：摸最后一张牌堆牌后仍可敲牌并正常结算）。
- **成组**：刻子=同点数 3 或 4 张（kind 1）；顺子=同花色连续 ≥3 张（kind 2），**A 只能当 1**（A-2-3 合法；Q-K-A、K-A-2 非法，不绕回）。最佳分组使余牌点数和最小（同余牌取成组张数更多，再按确定性枚举顺序）。
- **贴牌与余牌口径（原型 I01 后定稿，标准口径 a）**：普通敲牌时，防守方把能接的牌贴到敲牌者摊开的牌组上（刻子 3 张可补第 4 张；顺子可在低端/高端逐张延长，A 最低、K 最高；每张牌只用一次）；**以最小化贴后防守方的最佳分组余牌为目标**（同余牌取贴出点数更大者）。贴后防守方余牌 = 剩余手牌最佳分组的未成组点数（防守方自己的牌可成组）。比较：敲牌者余牌 < 防守方余牌 → 敲牌者得 防守方余牌 − 敲牌者余牌；防守方余牌 ≤ 敲牌者余牌 → **反敲**，防守方得 敲牌者余牌 − 防守方余牌 + 25；敲牌者 0 分。**金拉米**（敲牌后余牌 0，即 10 张全部成组）：防守方不能贴牌，敲牌者得 防守方 10 张手牌最佳分组余牌 + 25。
- **胜负**：先达到 100 分者赢得整场；胜分 = `max(20, 100 − 5×提示次数)`，负分 = 20。提示 3/2/1 次（简单/普通/困难）。
- **为何改口径**：原型首先按口径 (b)（防守方余牌 = 未贴出牌面值和）实测 23,697 回合反敲 **0 次**，机制形同虚设；改标准口径 (a) 后原型 600 局 normal-vs-hard 反敲率 **4.71%**、敏感性对照 (a) 3.54% vs (b) 0%。实装与原型主口径统一为 (a)。
- **日志**：`GIN_START diff= seed= target=100 hints=`、`GIN_ROUND n= starter= you= ai=`、`GIN_DRAW who= from= card= stock= waste=`、`GIN_DISCARD who= card= dead=`、`GIN_KNOCK who= card= dead=`、`GIN_GIN who= card= dead=0`、`GIN_LAYOFF n= gained= defenderDead=`、`GIN_ROUNDEND kind=knock|gin|undercut|draw knocker= addYou= addAi= you= ai= round= winner=`、`GIN_HINT kind= card= dead= hintsLeft=`、`GIN_END winner= you= ai= hints= moves= diff=`、`GINTEST self=…`。

## 二、引擎 `entry/src/main/ets/games/GGinRummy.ets`（992 行原创 ArkTS）

- 纯逻辑：`grSuit/grRank/grSuitSym/grRankLabel/grLabel/grIsRed/grVal/grHintsOf`、`class GrRng`、`grShuffle/grSortCards/grRmCard`；`grEvalHand`（直接枚举刻子/顺子成组 + 位掩码 DP，最大化成组点数×16+张数）；`grKnockInfo`（11 张逐张试弃，取余牌最小→弃面值大→card 小）；`grLayoffOptimize`（顺子两端延长选项 × 刻子第 4 张子集搜索，最小化 `grEvalHand(remaining).dead`，平局取贴出更多）；`grKnockResolve/grDrawEnd/grNewGame/grNextRound/grTake/grDiscard/grKnock`；AI：`grPot`（对子+同花相邻/隔一潜力）、`grQuickKd`（单次评估弃最高余牌估算留牌余牌）、`grExpectedStockKd`（未见牌等概率期望）、`grAiDrawChoice/grAiAct`；提示 `grHintFor`；整场自对弈 `grPlayAiGame`。
- **三档 AI**：0 简单=随机摸牌堆/弃牌堆、随机弃牌、能敲且 2/3 概率会敲；1 普通=拿弃牌顶仅当可降低最佳余牌、弃牌取最小余牌、余牌 ≤10 即敲；2 困难=拿弃牌顶当且仅当估算余牌 < 未见牌摸牌堆期望余牌 + **1.5** 容差；不能敲时弃牌按 `−余牌 + 0.3×潜力值` 选最优；余牌 ≤10 或金拉米即敲。**只用公开信息，不偷看对手手牌/牌堆顺序**。
- 组件 `GGinRummy`：`@State hand/aiCount/stockN/discardTop/discardN/turnV/phaseV/sel/scoreYou/scoreAi/roundV/hintsLeft/hintsUsed/over/winnerV/msg/showHelp/tickN/revealMode/aiReveal`；完整状态 `GrState`（hands/stock/discard/turn/phase/round/starter/scoreYou/scoreAi/winner/lastKind）；AI 用 `setTimeout 650ms` 异步落子；`onFinish{gameId:'gin_rummy', solved, score, durationMs}`（testing 跳过）。
- UI：`gico_gin_rummy` + 标题 + 标语 → 比分行「你 {0} · 电脑 {1} · 第 {2} 局」→ 状态行（你的回合：摸一张牌 / 弃牌或敲牌 / 电脑思考中… / 分数 / 你赢了！·你输了）+「牌堆 {0} · 弃牌堆 {1}」→ 高 44 消息行 → 工具行 提示 (n)/重开/怎么玩 ▾ → 电脑牌背行（结算揭示为牌面标签）→ 牌堆「摸牌」/ 弃牌堆顶「拿弃牌」→「手牌 · 余牌点数 {0}」+ 可换行手牌按钮（红 #DC2626 / 黑 #1F2937，象牙 #FFF7E6，选中 #FDE68A + 边 #F59E0B）→ 弃牌/敲牌（回合结束且未终局时变「下一局」）→ 终局「重开」→ 规则长文；手牌/牌堆行 `.direction(Direction.Ltr)` 钉 Ltr；`LanRace.noteStart()/noteDone()`。
- **GINTEST t1..t8（真机未跑，JS 镜像全 true）**：t1 牌编码/标签/牌值；t2 最佳分组（♣5-6-7 顺子 + K 刻子，余 ♠2 ♠9 = 11）；t3 A-2-3 合法 / Q-K-A 非法 / J-Q-K 合法 / K-A-2 非法；t4 金拉米手（弃 ♠K 余 0）、恰 10 点可敲（弃 ♥Q）、不可敲手 `[♣2 ♣5 ♣6 ♦2 ♦10 ♥4 ♥Q ♠3 ♠5 ♠6 ♠7]`（dead 51，弃 ♦10）；t5 贴牌（♣4/♣8 延长 + ♣K 补刻子，贴出 22、余牌 7）；t6 seed 12345 发牌（你 `♣8 ♦3 ♦6 ♦J ♦K ♥4 ♠3 ♠6 ♠7 ♠J`、电脑 `♣5 ♣10 ♣J ♦4 ♦9 ♥3 ♥9 ♥Q ♠2 ♠8`、弃牌顶 `♣2`、牌堆顶 `♣A`）；t7 结算五例（普通敲牌 +25 / 贴牌后 +8 / 反敲 +34 / 金拉米 +70 / 到线 95+25=120 胜）；t8 整场 AI 自对弈（普通 vs 普通 seed 12345：0 胜、13 局、126:68；困难 vs 普通：0 胜、13 局、106:91）。

## 三、独立原型 `out/verify/rc797/gr_ref.cjs`（只读独立实现，主口径 a，77/77 断言 PASS）

- 断言：C 牌/RNG 9 + G 最佳分组 14 + K 敲牌/金拉米 9 + L 贴牌 13 + S 计分 9 + R 随机整局 10 + M AI 对局 10 + X 敏感性 1 + D 确定性 2 = **77/77**；500 个随机 10 张 + 500 个随机 11 张手牌 DP vs 独立暴力划分 0 不一致；300 个随机敲牌局面主口径贴牌 vs 无记忆暴力 0 不一致；150 个随机 11 张 auto 弃牌 vs 暴力 0 不一致；确定性重跑核心哈希一致（`9686214a…`）。
- t6 数值与引擎完全一致（见上）；**1000 局随机策略**：全部完成、不变量检查 4,056,077 次违规 0；平均 23.50 局/场、1336.36 回合/场（56.87 回合/局），最大 85 局；占比 敲牌 15.32% / 金拉米 0.21% / 反敲 0.0043%（1/23497）/ 平局 84.47%；先手胜率 52.00%；普通敲牌平均 dk 7.40 / 防守余牌 51.42?（报告中 dl 为贴前口径）——详见 `gr_ref_report.md`。
- **三档 AI（各 600 局，双方各 300 局先手）**：easy vs normal：**normal 600 胜 / 100.0%**（平均 2.63 局/场、金拉米 1.71%）；normal vs hard：**hard 328 胜 / 54.67%**（average 10.27 局/场、终局均分 80.98:87.43、金拉米 2.19%、**反敲 4.71%**、先手胜率 54.67%）；hard vs easy：**hard 600 胜 / 100.0%**（2.57 局/场、金拉米 2.40%）。
- 口径敏感性（normal vs normal 同种子 200 局）：(a) 1976 回合 knock/gin/undercut/draw = 1864/42/**70**/0，反敲率 **3.54%**，avgDl 21.90；(b) 799 回合 786/13/**0**/0，反敲 0%，avgDl 47.21。

## 四、引擎镜像调参（纯逻辑 Node 镜像）

- 困难 vs 普通 300 局（150+150 双先手）：**54.7%（164:136）**，平均 10.8 局/场，金拉米 65、反敲 120、敲牌 3037；与原型 600 局 54.67% 一致。普通 vs 简单 240:0（100%）；困难 vs 简单 224:0（100%）。
- 调参路径：敲牌阈值 K<10 大幅变差（K=8 39%→K=4 11.5%）→ 定稿能敲就敲；困难摸牌由「普通规则」→「期望余牌点数 + 容差」；困难弃牌加潜力值（0.3）；容差 1.5 优于 0.5/1.0/2.0。

## 五、图标（豆包原创水彩，round 84 / RC797 / #452）

- 3 候选（A/B/C）→ 选 **A**：7 张牌扇形（3 张深酒红金玫瑰牌背 + 4 张象牙牌面：红心/金四瓣花/墨色黑桃），金色放射光晕，暖羊皮纸底与金玫瑰卷草；无文字/字母/数字/水印/IP；Lead 已 `read_image` 目检。
- `entry/src/main/resources/base/media/gico_gin_rummy.png`：**155,021 B**、SHA-256 `af3f4fc155b183e81f73cd26d27532c960d6392910f7850dce3a12b1e0c93b25`、256×256 RGBA（IHDR 256×256、`0806`）；tint **`#E3C7A3`**。
- `assets/rc797_gin_rummy/`：`icon_raw_1024.png` 2,803,344 B `51f618ec…d2fe`、`icon_src_1024.png` 2,047,026 B `ac800291…faf7`（radius 224 圆角透明）、`PROVENANCE.json`（round 84 / RC797 / #452）。

## 六、i18n（30 语，6 路 tr-gr-a..f，validate 30/30 errors=0）

- **32 个键**：31 行新 DICT（每条 31 列）+ 1 个既有键 `电脑思考中…`（旧译文沿用；merge `reuse keys=1 / new=31`，共 32 键）；另 `GAME_NAME`/`GAME_TAGLINE` 各 1 行 ×31；`GameHowTo` `gin_rummy` 31 语 × 3 段 = **93 段**（entries 451）。
- 12 语（fr/de/es/pt/it/nl/sv/da/nb/fi/tr/vi）因当地通行专名即 `Gin Rummy` 与 en 相同各 2 条 warning（`name` 与 `dict[金拉米]` identical to en），其余 0 warning；pl/cs/ro 用 `Gin rummy`（小写 r）消 warning；ms=`Rami Gin`、id=`Gin Remi`、fil=`Gin Rami` 本地化。
- 术语：敲牌（knock）/敲牌按钮（新键，因为旧共用键「停牌」是 blackjack 的 Stand，本游戏不用）/反敲（undercut）/贴牌（layoff）/余牌点数（deadwood）。

## 七、接线、自检与门禁

- Registry：`gin_rummy`（CLASSIC 64→65，**451 款**，`Palette.amber`，♠️，NORMAL，baseXp 14）→ ids 451 / CLASSIC 65 / BOARD 52 / MATH 68；GameIcons `case 'gin_rummy' → gico_gin_rummy`（451）；IconTint `#E3C7A3`（451）；GameHost import + 条件 + 分支。
- selfcheck：旧计数 19 行升级（450→451、13950→13981、CLASSIC 64→65、tint 450→451、how >=450→>=451、rc788 续行）→ 插入 RC797 守卫块（图标 155,021 B/sha/IHDR/PROVENANCE 84/RC797/tint、注册 451/65/52/68、接线、引擎 70+ 串、32 DICT 键×31、I18n 2 行×31、HowTo 31×93）→ **`RC797_GUARDRAIL_SELFCHECK PASS 138/138`（294 s）**。
- `arkts_check`：`GGinRummy.ets` / `GameIcons.ets` / `IconTint.ets` 全部 `ok=true errors=0`（GGinRummy warns=28 为严格模式预期告警）。
- `python tools/check_all.py` → **GATES PASS 51/51**（见收尾实测）。

## 八、磁盘与未做项

- 本轮开工与收尾 D 盘均 **<10 GB（9.18 GiB 左右）**，C 12.33 GiB：按 AGENTS 红线停重活——**未编译（38 分钟级）、未生成/归档 1.05GB HAP、未起模拟器、未真机验收**；已再次写 `C:\dsh-work\回执\_NOW.txt`。构建+归档+迷你包预计需 3GB 级余量。
- 清理：删除 `out/art_rc797_icon`?（见 cleanup 台账）；本轮新增仓库内容约 1.2MB（引擎 56KB + 素材 4.85MB? 见 assets）+ out 工作文件约 40MB；未动 release/ 旧包（37.4GB / 65 个 HAP）。
- **下轮（磁盘解锁后）待办**：① `spawn run_build770_fg.cmd` 构建（约 37 分钟）；② 归档 `release/onemore-2.1.0-rc797-debug-signed.hap` + sha256 + 瘦身/迷你验证包；③ 写 `out/verify/rc797/gin_drive.py`、`gin_matrix.py`、`gin_run_both.py`（探针日志 grep `GINTEST self=`、`GIN_START diff=1 seed=… hints=2`；界面点按：摸牌/选牌/弃牌/敲牌/下一局/提示）；④ 模拟器 `hw.ramSize=1536`/4 核 + memwatch789、装迷你包、zh 浅色 / en 深色 / ar 深色 RTL 探针 + 32 语浅深矩阵；⑤ 恢复配置、停模拟器、汇总证据、把本切片文档升级为正式交付、提交推送。

## 九、遗留

- **切片未构建、未真机验收**（RC797 HAP 尚不存在；UI 仅静态 arkts_check + 逻辑镜像验证，真机布局/主题/长文案/RTL 可能需微调）。
- 困难 vs 普通 54.7%（原型 54.67%）属清晰但非压倒性梯度；简单对普通/困难 0%。
- 敲牌者并列最优分组拆法：原型确定性规则（最大成组张数→签名字典序）与实装位掩码 DP 枚举顺序不保证逐位一致（罕见手牌可能贴牌/得分小差异，已在原型 I04 记录）。
- 30 语新译未母语审校；12 语专名与 en 相同（各 2 warning）；`电脑思考中…` 沿用旧键译文（en「Computer thinking…」非「is thinking」）。
- 规则长文在按钮下方需下滑；手牌/牌堆行钉 Ltr；深浅色/皮肤未在真机实拍。
- 既有遗留：D 9.18GiB / C 12.33GiB <20GB（D <10GB 已告警）、release 旧包 37.4GB 待奥森定夺、GAME_NAME 孤儿行 life/sieve、ur 深色首启底部按钮、Onitama 真机项；onemore_fold userdata 现为 RC796 迷你验证包。
