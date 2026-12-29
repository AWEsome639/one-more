# RC778：新游戏 #441 动物将棋 Dobutsu Shogi —— 3×4 迷你动物将棋（吃子入持驹 · 升变 · 入阵胜 · 32 语 · 440 款 / BOARD 48）

> 2026-12-29 第 53 轮｜连续第三轮推进游戏扩容：继 #439 苏拉卡尔塔棋（RC775）、#440 达拉棋（RC776）之后，新增日本 3 列 × 4 行迷你将棋 **#441 动物将棋 Dobutsu Shogi**（どうぶつしょうぎ）。规则依据 Moddable Rules「Dobutsu Shogi」规则页、Vancouver Shogi Club「Animal Shogi」页面与本项目选品调研（`out/artscale/candidate_games.md`）核实，在本应用内明确升变 / 持驹 / 入阵胜 / 重复和棋边界并写入 32 语 HowTo。新游戏自带原创 ArkTS 规则引擎、三档公平 AI、可解释提示、11 项自测、豆包原创图标与随包 **32 语**名称 / 标语 / 四段规则 / 界面；上线即自动进入首页、分类计数、规则页与游戏徽章墙。同时落地两项 AI 修正：普通 / 困难档根节点全窗口求精确值 + 同分随机（改进 RC777），叶子末端检查修复地平线漏杀（Python 原型自对弈中普通档曾因此在 6 手内输给简单档）。
>
> 另：本轮开工时 D 盘仅剩 10.58 GB（逼近 10 GB 硬停线），先清理了可再生的 `entry/build`（hvigor 构建缓存，内含 rc693 以来累积的旧 `.bak` HAP 副本，11.26 GB）与 `out/` 下 15 个自有旧失败诊断 HAP 副本（1.92 GB），合计释放 **13.18 GB**（D → 23.77 GB），清理台账 `C:\dsh-work\cleanup-20261229.json`；`release/` 46 个正式包与全部证据保留。
>
> 最终包与构建结果见第七节；真机验证、门禁与遗留见第八至十节。

## 一、规则与边界

- **棋盘与棋子**：3 列 × 4 行 = 12 格（内部编号 `idx = r*3 + c`，r=0 为电脑（后手）底线，r=3 为你的底线）；你先手。每方 4 枚：狮子（王，横、竖、斜八个方向各走 1 格）、长颈鹿（上、下、左、右各走 1 格）、大象（四个斜方向各走 1 格）、小鸡（只能向前走 1 格）。
- **开局**：你的底线（r=3）从左到右为大象—狮子—长颈鹿，小鸡在狮子正前方（r=2,c=1）；电脑底线（r=0）镜像为长颈鹿—狮子—大象，电脑小鸡在狮子正前方（r=1,c=1）；双方持驹为空。
- **走子与吃子**：每回合把一枚己子按各自走法走到相邻 1 格，目标格为空或为敌子（吃掉它）；任何走法都不得让己方狮子处于被对方下一步吃掉的状态（送将非法）；被将军时必须解将。引擎对每个候选着法在落子后的棋盘上校验己方狮子是否被攻击，吃对方狮子的着法直接终局合法，己方狮子入阵胜的落点必须安全。
- **持驹与打入**：吃掉的敌子进入己方「持驹」（母鸡被吃后降回小鸡）；之后可花一手把持驹打到任意空格。**本作不设二雏同列、底线禁打雏等限制**：小鸡可以直接打在对方底线，但不升变，且因无法前进而永远不能再动。
- **升变**：小鸡走到对方底线（你到 r=0、电脑到 r=3）**必须**升变为母鸡；母鸡可走除斜后方以外的任意相邻 1 格（6 个方向）；母鸡被吃回持驹时降回小鸡。
- **胜负（两条胜利 + 无子可动）**：① 吃掉对方的狮子；② 己方狮子**安全**走到对方底线（你到 r=0、电脑到 r=3）——即「入阵胜」。轮到某方却没有任何合法着法（将死或困毙），该方判负。
- **和棋（本应用约定）**：同一局面（棋盘 + 双方持驹 + 行棋方）第三次出现判和（含循环将军）；不设无吃子步数和棋。**初始局面计入计数**（`reset` 时 `posSeen = [posKey()]`），因此「回到开局局面 → 再回到 → 第三次出现」即判和，不漏判一轮。
- **难度 / 提示 / 计分**：只影响电脑搜索与提示次数，AI 只从合法着法里选，不作弊。
  - 简单 = 1 层静态评估，有立即获胜步必走（多个胜步随机取一），评分最高前三按 60 / 25 / 15 权重随机，提示 3 次；
  - 普通 = 迭代加深 αβ 至多 6 层（限时 800ms），提示 2 次；困难 = 迭代加深至多 10 层（限时 1500ms），提示 1 次；
  - 提示搜索 2 / 3 层（限时 700ms，确定性）。走子提示用青框标起点、绿框标落点；打入提示用绿框标落点并高亮你持驹里对应的那枚筹码；下方理由「为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。」。提示不替你走棋。
  - 计分：胜 100 / 和 40 / 负 20，每提示 −5，最低 20。

## 二、规则引擎与界面实现

- **文件**：`entry/src/main/ets/games/GDobutsu.ets`（1208 行，纯原创原生 ArkTS，规则 / 搜索 / 绘制 / 提示 / 自测均为原创实现）。
- **数据与规则函数**：`dbMk / dbOwner / dbKind`（棋子编码 `(who << 3) | kind`，你 9–13、电脑 17–21）、`dbDirs`（五兵种方向表，双方方向镜像：小鸡仅向前 1 格、母鸡 6 方向、狮子 8 方向、长颈鹿 4 正交、大象 4 斜）、`dbInitBoard`（开局 8 子坐标）、`dbCount / dbLionSq / dbAttacked / dbInCheck`、`dbPseudo`（己子一步走子 + 持驹 3 种棋 × 空格打入）、`dbApply`（吃子入持驹、母鸡降回小鸡、小鸡到对方底线升变、打入扣持驹且不升变）、`dbWinMove`（吃对方狮子；己方狮子走到对方底线）、`dbLegal`（过滤走后己方狮子被吃；入阵胜落点须安全）、`dbEval / dbSideEval`（子力：长颈鹿 400、大象 350、小鸡 150、母鸡 430，持驹同值；狮子推进 r=1 +30 / r=2 +8（电脑镜像）、小鸡推进 r=1 +24 / r=2 +8、母鸡中路 +8）。
- **AI**：`dbNegamax`（负极大值 αβ，`DB_MATE=100000`，`DB_INF=10^9`；每 128 节点查限时；对方 / 己方狮子缺失即取 ±(MATE+depth)；无合法着法取 −(MATE+depth)）；`dbOrderFirst`（上一层最优步优先）；`dbIterDeep`（根迭代加深、超时丢弃未完成层并保留上一层最优合法步）；`dbEasyPick`（1 层静态评估前三加权随机 + 立即获胜步必走）；`dbChooseAi`（0/1/2 → easy / 6 层 800ms / 10 层 1500ms）；`dbHint`（玩家视角 2–3 层 700ms）。搜索细节与 RC778 两项改进见第三节。
- **Python 原型先行校验**（`out/verify/rc778/dobutsu_ref.py` + `dobutsu_probe.py`，输出 `out/verify/rc778/dobutsu_probe_out.txt`）：探针 **21/21 PASS** —— t1 开局 12 格 / 双方 4 子 / 各 4 合法着法 / 无将军；t2、t2b 你与电脑的小鸡到对方底线升变为母鸡；t3、t3b 底线打入小鸡合法、不升变且不能再动；t3c 底线母鸡可走 3 方向；t4、t4b、t4c 吃子入持驹（长颈鹿吃母鸡 → 母鸡降回小鸡入持驹；大象斜吃长颈鹿 3→1 → 长颈鹿入持驹）；t5 吃对方狮子为合法立即胜着；t6、t6b、t6c 入阵胜安全合法 / 落点被守护非法 / 电脑入阵胜；t7 被将军时只有吃回将军子的着法（9→7、10→7）合法；t8 将死；t9 困毙；t10、t10b 被将军时不解将的打入非法、安全时 2 种持驹 × 10 空格 = 20 种打入（总 23 合法着法）；t11、t11b 搜索找到吃狮与入阵立即胜；t12 自对弈 8 局（4 种子 × 双向 easy / normal）全部合法终局，普通档 4:0 / 4:0 完胜简单档。ArkTS 自测 `DOBUTSUTEST` 与原型逐项一致。
- **界面**：Canvas **270×348**（`DB_W=270, DB_H=348, DB_M=18, DB_CELL=78`；初版 306×392 在真机上因非中文标语/消息换行把底部按钮挤出首屏，见第八节，最终版已压缩）：圆角底板（皮肤 `altBg`）+ 12 个圆角方格（`cellColor` + 1px 描边）；56×60 圆角棋子牌（你 = 暖金底 #FFF7E6 / 边 #D97706 / 墨 #B45309，电脑 = 靛蓝底 #EEF2FF / 边 #6366F1 / 墨 #4338CA，深色主题自动换深底），`drawAnimal` 纯 Canvas 原创动物图形：狮子（鬃毛环 + 脸 + 双耳 + 三角鼻）、长颈鹿（长颈 + 双角 + 头）、大象（大耳 + 头 + 鼻）、小鸡 / 母鸡（圆身 + 头 + 喙，母鸡额红鸡冠 + 尾羽）；选中棋子绿框 + 合法落点天蓝框（含可吃敌子）；选中持驹时天蓝框只标出**合法**打入空格（被将军时打入不能解将 → 不亮任何空格，避免误导）；提示框（起点青框 / 落点绿框）；被将军一方狮子外加玫红框；标题行 `gico_dobutsu_shogi` 24vp 小图标 + 标题；绿色标语；三胶囊（你 N 子 / 电脑 N 子 / 提示 N/M）；状态行「你的回合 / 电脑思考中… / 对局结束」；持驹行「你的持驹：」+ 可点击的长颈鹿 / 大象 / 小鸡筹码（选中或提示该手驹时高亮），下方「电脑的持驹：{0}」；消息区、理由区、提示 / 重开按钮；六套皮肤 + 深 / 浅色自动配色，整页接入 `GameHost.skinPageOn()`；`maxWidth 420` 居中 + Scroll。
- **交互**：点己子选中（绿框 + 天蓝落点框），点高亮落点走子；点持驹筹码选中后点高亮空格打入；非法目标 → 「这里不能走。」；未选子点空格 → 「先点自己的棋子。」；再点同一子 / 筹码取消选中。消息覆盖走子、打入、吃子、升变、将军与胜负（「打入了{0}。」「吃掉了对方的{0}！」「小鸡升变为母鸡！」「将军！」「你被将军了！」「你抓住了对手的狮子，赢了！」「你的狮子冲到对方底线，赢了！」「电脑无子可走，你赢了！」「三次重复局面：和棋。」「你的狮子被抓住了，输了。」「电脑的狮子冲到你的底线，你输了。」「你无子可走，输了。」等）；**升变与将军 / 吃子同时发生时两条消息都会显示**（第二后缀 `msgSuffix2`）；电脑落子延迟 380ms，过期回合用 `seq` 丢弃；结束后 `onFinish` 上报 `{ gameId: 'dobutsu_shogi', solved: 你胜, score, durationMs }`。
- **日志**：`DOBUTSU_START diff= hints= turn=me`、`DOBUTSU_MOVE who=me kind=move|drop|capture|capture_promote|promote|lion|try from= to= drop= my= ai= hm= ha=`、`DOBUTSU_AI kind=… from= to= drop= depth= nodes= ms= value= my= ai= hm= ha=`、`DOBUTSU_HINT kind=move|drop from= to= drop= depth= nodes= ms= value= hintsLeft= my= ai= score=`、`DOBUTSU_END outcome=win|draw|lose reason=lion|try|stuck_ai|stuck_me|repeat score= my= ai= hintsUsed= moves= hm= ha=`、`DOBUTSUTEST PASS|FAIL t1 … t11 ms= nodes= hintDepth= hardDepth=`。
- **布局紧凑化（真机反馈修复，第二轮构建）**：初版在 onemore_fold 实拍时发现：首次提示行存在或标语/消息换行为两行（en、ja 等绝大多数语言）时，原纵向排布把「提示 / 重开」按钮挤出首屏（未滚动不可见、dumpLayout 中缺失，`results_layout_before_fix_partial.json` 记录 zh/zh-Hant 通过、en 起 7 语仅缺 btnHint/btnRestart）。修复：根 Column `space` 8→4；Canvas 306×392→**270×348**（`DB_CELL` 86→78、`DB_M` 24→18，高亮框半径 39/40/42→35/35/36、触摸判定 43→39、格圆角 11→10）；棋子牌 64×70→**56×60**（圆角 13→12；`drawAnimal` 全部动物图形坐标不变——狮子 ±18.5、长颈鹿角尖 −25.2、大象耳 ±23、母鸡尾 +21 均在 ±28/±30 内）；按钮高 38→34。重编后 32 语浅色矩阵 **32/32 语 9/9 串全过**（含两行标语的长文案语言与 RTL）。
- **自测 `DOBUTSUTEST`（11 项断言：t1–t11，aboutToAppear 后 80ms 自动运行，纯函数、不改存档 / 对局；定时器带 `seq` 守卫，挂载后 80ms 内退出页面则跳过）**：t1 开局 12 格 / 双方 4 子 / 各 4 合法着法 / 无将军 / 8 子开局坐标；t2 双方小鸡升变（你 4→1、电脑 7→10 变母鸡且合法）；t3 你的小鸡打入底线合法、留小鸡、持驹扣 1 且此小鸡无着法；t4 吃子入持驹（长颈鹿吃母鸡 → 持驹得小鸡；大象斜吃长颈鹿 3→1（合法着法）→ 持驹得长颈鹿）；t5 吃对方狮子为立即获胜着法且合法；t6 入阵胜（4→1 安全胜且合法；0 号被电脑狮子守护则非法；电脑狮子 7→10 胜且合法）；t7 被将军只有吃回将军子 9→7、10→7 合法；t8 将死（被将军且无合法着法）；t9 困毙（未被将军且无合法着法）；t10 AI 三档 + 提示冒烟（合法着法、节点 >0、深度达标：2 层搜索 depth=2、提示 depth=2、4 层搜索 depth≥1，4 层搜索找到吃狮立即胜）；t11 计分 100 / 40 / 20、−5 / 提示、下限 20。

## 三、AI 与搜索（含 RC778 改进与原型校验）

- **三档与限时**：简单 `dbEasyPick`：对每个合法着法做 1 层静态评估（走后局面行棋方视角），按评分从高到低排序，前三名按 60 / 25 / 15 权重随机（不足三名时两名 75 / 25、一名直接取）；存在立即获胜步（吃狮 / 入阵胜）必走，多个胜步随机取一；提示 3 次。普通 `dbChooseAi → dbIterDeep(st, AI, 6, 800)`：迭代加深 αβ 至多 6 层、限时 800ms，提示 2 次。困难 `dbIterDeep(st, AI, 10, 1500)`：至多 10 层、限时 1500ms，提示 1 次。搜索每 128 节点检查 `Date.now() - t0 > limit`，超时中止并丢弃未完成层、保留上一层最优合法步。
- **RC778 改进 ① 根节点全窗口精确值 + 同分随机**：普通 / 困难档（`limitMs > 700` → `jitterTie = true`）每层迭代在 `dbOrderFirst` 把上一层最优步留在首位后，对非首选着法 `ordered[1..]` 做 Fisher–Yates 打乱；根节点对每个着法用**全窗口** `(-DB_INF, +DB_INF)`（子节点调用参数 `-DB_INF, jitterTie ? DB_INF : -alpha`）递归求**精确值**，仅当新着法与当前最优值**完全相等**时以 50% 概率替换（`v > localV || (jitterTie && v === localV && v > -DB_INF && Math.random() < 0.5)`）——严格更优的走法始终会被选中。这是对 RC777（苏拉卡尔塔棋 / 达拉棋）同分随机化的改进：RC777 在根节点用收窄窗口 `-alpha`，alpha 上调后子节点返回值只是上界，可能被误当同分并列；本作改为全窗口求精确值后再比较同分。**提示档（700ms）`jitterTie = false`**，仍走窄窗 αβ，保持确定性。
- **RC778 改进 ② 叶子末端检查（修复地平线漏杀）**：`dbNegamax` 在 `depth <= 0` 时先做末端检查再静态评估：无合法着法 → `-(DB_MATE + depth)` 判负；存在立即获胜着法（吃对方狮子 / 己方狮子安全入阵）→ `+(DB_MATE + depth)` 直接取胜分；否则才 `dbEval`。搜索内部（depth > 0）对每个立即获胜着法同样直接记 `DB_MATE + depth` 不再递归。该修正消除地平线效应漏看一步杀：Python 原型自对弈中普通档曾因此在 6 手内输给简单档，修正后自对弈 8 局普通档 4:0 / 4:0 完胜简单档；同时另一处根节点收窄窗口把上界误当同分的缺陷已由改进 ① 根除。
- **原型校验**：`out/verify/rc778/dobutsu_ref.py`（Python 参考模型）+ `dobutsu_probe.py` 探针 **21/21 PASS**（逐项见第二节），含升变、打入底线不升变、母鸡降回小鸡、入阵胜合法性、被将只能吃回将军子、将死、困毙、根节点同分、AI 冒烟；自对弈 4 种子 × 双向（easy 执你 vs normal 执电脑、normal 执你 vs easy 执电脑）普通档 4:0 / 4:0，全部合法终局。探针输出 `out/verify/rc778/dobutsu_probe_out.txt`。
- **独立只读审计（免费子代理，只读不改仓）**：把 `GDobutsu.ets` 纯函数转写成 Python 与参考模型做差分对比——16,000 个局面、79,213 次 `dbApply` **0 差异**；提示 144/144 与参考模型 move/value/nodes/depth 完全一致；AI 档 144/144 返回值等于根节点精确最大值且返回步合法；easy 144/144；t1–t11 全部成立；Canvas 坐标 / 触摸命中 / 图形范围正确。报告 `out/verify/rc778/audit_report.md`。
- **审计发现并当场修复的缺陷**：① `GameI18n.ets` 新增块里 `狮子` `长颈鹿` `大象` `将军！` 4 个键与既有 DICT 行重复（重复键会触发 TS1117 并覆盖旧译文）→ 删除新增的 4 行、复用既有 31 语译文（Lion / Giraffe / Elephant / Check!），DICT 净增 **21 行**；② 初始局面未入三重复计数 → `reset` 改为 `posSeen = [posKey()]`；③ `hintKind` 只写不读 → 持驹提示时高亮对应筹码；④ 被将时选中持驹把全部空格画成可打入 → 改为按 `dbLegal` 只画合法打入空格；⑤ 升变 + 将军时 `msgSuffix` 被覆盖丢文案 → 增加第二后缀 `msgSuffix2`；⑥ 自测 t4c 原先用大象直走（3→0 非法）→ 改为合法斜吃 3→1（AI 长颈鹿在 1、AI 狮子在 2）；t2 冗余三元式简化；⑦ 自测 80ms 定时器加 `seq` 守卫。

## 四、接线与计数

| 文件 | 变更 |
|---|---|
| `entry/src/main/ets/games/GDobutsu.ets` | **新增**（1208 行：规则引擎 + 三档 AI + 提示与理由 + 11 项自测 + Canvas 270×348 界面 + 日志） |
| `entry/src/main/ets/core/GameRegistry.ets` | +1 条 `dobutsu_shogi`（BOARD，Palette.emerald，icon 🦁 兜底，baseXp 20，15 tags）→ **440 条 / BOARD 48** |
| `entry/src/main/ets/core/GameIcons.ets` | +`case 'dobutsu_shogi': return $r('app.media.gico_dobutsu_shogi');` → 440 case |
| `entry/src/main/ets/core/IconTint.ets` | +`case 'dobutsu_shogi': return '#E3E1C9';` → 440 case |
| `entry/src/main/ets/pages/GameHost.ets` | `skinPageOn()` +`\|\| this.gameId === 'dobutsu_shogi'`；import `GDobutsu`；+渲染分支 |
| `entry/src/main/ets/core/I18n.ets` | +2 行（GAME_NAME / GAME_TAGLINE 的 `dobutsu_shogi`，各 31 语） |
| `entry/src/main/ets/core/GameI18n.ets` | +21 行新 DICT（各 31 语）；另 4 个键（狮子 / 长颈鹿 / 大象 / 将军！）复用既有 31 语行 → DICT 行首 `"` 计 7229→**7250** 行 |
| `entry/src/main/ets/core/GameHowTo.ets` | +`'dobutsu_shogi'` 四段 × 31 语（124 段）；HOW_TO 439→**440 块** |
| `entry/src/main/resources/base/media/gico_dobutsu_shogi.png`、`assets/rc778_dobutsu/` | 新图标 + 源图 + PROVENANCE |
| `tools/selfcheck_ai_guardrails.py` | 全局计数升级（440 款 / BOARD 48 / IconTint 440 case / DICT 7250 行 / HowTo 440 块）；新增 RC778 护栏（图标 137,500 B + SHA + tint + PNG 256×256、注册表完整条目、GameIcons/IconTint/GameHost 接线、引擎函数与全窗口 `jitterTie`、6/800・10/1500・700 限时、I18n 两行 31 语、DICT 行 31 语、HowTo 440 块 × 31 语 × 4 段＝124 段）；通过数见第九节 |

> 计数：注册表 439→**440 款**，BOARD 47→**48**（CLASSIC 59、LOGIC 57、SPATIAL 81、MATH 67、MEMORY 75、WORD 53 不变）；32 语不变；版本 2.1.0 / versionCode 2100001 不变；权限 3 条不变；100 成就不变；51 门禁不变。LAN 白名单维持 55 款、风格包未接（同 RC777）；成就走全局体系（游戏徽章 439→440 款 ×4 档自动计入）。

## 五、原创图标

- 生成 `out/art_rc778_icon/`（豆包 CLI 2.40.2，单任务 `dobutsu_icon`，02:12:54 启动 → 02:14:12 完成，约 1 分 18 秒）：提示词要求 1024×1024 满幅原创插画图标——奶油白 + 薄荷绿 + 琥珀金水彩底、3 列 × 4 行木纹象牙色将棋棋盘（圆角、细金线描边）、棋盘上原创手绘动物将棋子（鬃毛蓬松的琥珀金小狮子、长颈鹿、大耳朵小象、圆滚滚的黄色小鸡，木质棋子质感与柔和立体高光）、右上方一枚跃起的发光金狮与星芒和动感金弧线（象征狮子冲向对方底线获胜）、小叶子与星点；禁止文字 / 字母 / 数字 / 汉字 / 假名 / 印章 / 签名 / logo / 水印 / 边框 / 人物 / 知名 IP，不含暴力或赌博内容。
- 目视复核：`out/art_rc778_icon/jobs/dobutsu_icon/dobutsu_shogi_icon.png`（1024×1024，**2,582,462 B**，SHA-256 `549a83fe69953432b4b4662b2e70bcf3e2e3e8161f2c31df8b02734ef58c1a18`）——水彩质感：3×4 木棋盘上原创小狮子、长颈鹿、大象、小鸡四枚动物棋子，右上方跃起的金狮与金色弧线星芒；无任何可见文字、字母、数字、水印、logo、边框、人物或第三方 IP；奶油白 + 薄荷绿 + 琥珀金与合集水彩手绘风格统一。
- 入包：圆角蒙版 r=224/1024 → LANCZOS 缩至 **256×256 RGBA** → `entry/src/main/resources/base/media/gico_dobutsu_shogi.png` **137,500 B**，SHA-256 `edb6d5760d155e6b812de6976935d1620a8706043915e94fba6b5041520f9889`；源图 + `assets/rc778_dobutsu/PROVENANCE.json`（count=2，含源图 bytes/SHA、生成器、复核结论）。`IconTint` 环形采样得 `case 'dobutsu_shogi': return '#E3E1C9';`，case 数 439→**440**。门禁 `check_game_icons` 要求位图名严格为 `gico_<id>.png`，故最终文件名带 `_shogi` 后缀。

## 六、32 语本地化

- 延续 RC776 的 6 路并行子代理流程（分组见 `out/i18n_rc778/source_pack.json`：A ja/ko/zh-Hant、B fr/de/es/pt/it/nl、C ru/uk/el/pl/cs、D ar/fa/ur/he/hi/mr、E tr/id/ms/fil/vi、F sv/da/nb/fi/ro，共 30 译语 + 英文 en = 31 存储语列，连同 zh 源文共 32 语）：`source_pack.json` → `group_A..F.json` → `rc778_i18n_merge.cjs` 机器校验（31 语 × 25 条界面键的键集合与占位符集合、4 段 HowTo、非 ja / zh-Hant 无汉字 / 假名残留、zh-Hant 无简体字与假名、各语种原生文字系统、无空串与多余键）**0 错误**（`langs present: 31/32, errors: 0`）→ `merged.json` → `rc778_i18n_apply.cjs` 合入 `I18n.ets` / `GameI18n.ets` / `GameHowTo.ets`（HowTo 块 111,295 字符）。
- **新增内容**：`core/I18n.ets` `GAME_NAME["dobutsu_shogi"]` / `GAME_TAGLINE["dobutsu_shogi"]` 各 **31 语**（en: Dobutsu Shogi / Mini shogi on a 3×4 board — drop captured pieces and catch your rival's lion!；zh-Hant 名「動物將棋」；ja「どうぶつしょうぎ」）；`core/GameI18n.ets` **+21 行新 DICT**（各 31 语：动物将棋 / 标语 / 小鸡 / 母鸡 / 你的持驹： / 电脑的持驹：{0} / 点你的棋子，或点持驹打入。/ 已选中，点高亮空格打入。/ 打入了{0}。/ 电脑打入了{0}。/ 吃掉了对方的{0}！/ 电脑吃掉了你的{0}。/ 小鸡升变为母鸡！/ 电脑的小鸡升变为母鸡！/ 你被将军了！/ 你抓住了对手的狮子，赢了！/ 你的狮子冲到对方底线，赢了！/ 你的狮子被抓住了，输了。/ 电脑的狮子冲到你的底线，你输了。/ 提示：移动青圈的棋子到绿圈。/ 提示：从持驹把{0}打入绿圈。）；`core/GameHowTo.ets` `'dobutsu_shogi'` 四段规则 × **31 语**（zh、en + 29 译语；124 段），HOW_TO 439→**440 块**；`GDobutsu.ets` 内中文字符串字面量全部在 DICT 命中。
- **沿用既有 31 语译文（22 个界面键）**：提示、重开、你 {0} 子、电脑 {0} 子、提示 {0}/{1}、提示已用完、你的回合、电脑思考中…、对局结束、走了一步。、电脑走了一步。、先点自己的棋子。、这里不能走。、三次重复局面：和棋。、电脑无子可走，你赢了！、你无子可走，输了。、已选中，点天蓝圈走一步。、为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。，以及本轮查重后确认复用的 4 个键：狮子（Lion）、长颈鹿（Giraffe）、大象（Elephant）、将军！（Check!）。
- 校验（结果见第九节）：`check_dict_langs`（31 语全列）、`check_i18n_placeholders`、`check_i18n_coverage`（games=440 / howto12min3=440 / name15=440 / tag15=440）、`check_i18n_orphans`、`check_i18n_language_hygiene`、`check_i18n_titles_hygiene`、`check_cjk_leftovers`、`check_name_langs`（440 款 ≥29 语）、`check_howto`（100%）、`check_howto_strings`（games=440 / arrays_over5=0）、`catalog_check`。

## 七、构建与最终包

- 构建（hvigor `--no-daemon --max-workers=1 assembleHap`；本轮开编前已清空 `entry/build`，为全量冷编译）：

- 首次冷编译（`entry/build` 已清空）：`BUILD SUCCESSFUL in 46 min 30 s 81 ms`（CompileArkTS 45 min 15 s 519 ms、PackageHap 12 s 144 ms、SignHap 17 s 390 ms；0 错误）→ 候选包 1,042,342,203 B。
- 布局压缩重编（仅改 `GDobutsu.ets` 布局/绘制常量）：`BUILD SUCCESSFUL in 37 min 32 s 323 ms`（CompileArkTS 36 min 8 s 979 ms、PackageHap 17 s 346 ms、SignHap 22 s 215 ms；0 错误）→ **最终包**。
- 构建环境：8 GB 主机、`--no-daemon --max-workers=1`；两次构建的 ArkTS 编译阶段各约 36–45 分钟。

- 最终包（`release/onemore-2.1.0-rc778-debug-signed.hap`；版本 2.1.0 / versionCode 2100001，权限 3 条）：

- **最终包**（重排版）：`release/onemore-2.1.0-rc778-debug-signed.hap`，**1,042,342,195 B ≈ 994.05 MiB**（较 RC777 **+569,559 B**），SHA-256 `9404b5c0817b164be4be41a27d6185b834665766dab339e579b9f976d2048f64`。
- 首建（Canvas 306×392）为 1,042,342,203 B / SHA-256 `bf71981b4706c46f2a054a36c049df6d76d17cd513eb6298a3a87ac3f1ba291a`，随后被重排版覆盖（-8 B）；两版差异仅在 `GDobutsu.ets` 布局常量与对应绘制半径。
- 验证瘦身副本 `out/rc778_slim_verify.hap` 885,306,898 B（去 33 文件 156,577,945 B：`ets/sourceMaps.map` + 3 个可选环境音 + 29 张非 zh/en 深色语言文化背景）。

- 不变项：440 款 / BOARD 48 / 32 语 / 100 成就 / 51 门禁。

## 八、真机验证

- **设备**：onemore_fold（折叠屏 2224×2496，HarmonyOS 7.0 / API 26，RAM 3072）安装**验证瘦身副本** `out/rc778_slim_verify.hap` 885,306,898 B（最终包去掉 33 个文件共 156,577,945 B：`ets/sourceMaps.map`、3 个可选环境音、29 张非 zh/en 深色语言文化背景；代码 / i18n / HowTo / 图标与最终包一致）；先卸载旧装后 `hdc install` 49 秒成功。完整 1.04GB 包本身未设备安装。
- **环境备注（如实记录）**：构建清空 `entry/build` 后首次冷编译 46m30s；模拟器在 8 GB 主机上与 DSH 争内存，先后出现 3 次 `Emulator Freeze` / guest `sysrq triggered crash` 重启（`Emulator/log/crash_server.log`「memory is low, freeMem 653」）；关闭豆包桌面与残留 Edge 释放约 500 MB 后以 3072 配置成功开机（125 秒）。期间曾把实例 RAM 降到 2048 试验，因镜像校验拖到 6 分钟且 hdc 未上报而回退（`config.ini` 已还原 `hw.ramSize=3072`，备份 `config.ini.bak-before-rc778-3072`）。
- **内置自测（aboutToAppear 后 80ms 自动运行，hilog）**：
  - 最终重排版（en 启动）：`DOBUTSUTEST PASS t1=true … t11=true ms=91 nodes=286 hintDepth=2 hardDepth=4`（11/11）
  - 初版（zh 启动）：`DOBUTSUTEST PASS t1=true … t11=true ms=1091 nodes=286 hintDepth=2 hardDepth=4`（11/11）
- **首屏与布局修复（真机反馈）**：
  - 初版 zh：首次提示行可见时 9 条期望串命中 7 条（`提示 / 重开` 在首屏外）；点「去看看」进规则页（21 个文本节点：类别「棋类」、标语、四段 HowTo 完整渲染）返回后提示行消失、9/9 命中。
  - 修复前 32 语矩阵部分结果（`results_layout_before_fix_partial.json`）：zh、zh-Hant 9/9；en、ja、ko、fr、de、es、pt 仅缺 `btnHint, btnRestart`（两行标语/消息把按钮挤出首屏）。
  - 压缩布局重编后：en 在**首次提示行仍显示**的情况下 9/9 命中（含 `Hint` / `Restart`）；设备实测 Canvas `[690,865][1534,1953]` = 844×1088px = **270×348vp × 3.126**。
- **实拍（`out/verify/rc778/`，均目视复核）**：

| 文件（png / 原始 jpeg） | 字节（png / jpeg） | 场景 |
|---|---|---|
| `zh_initial_final` | 769,376 / 208,664 | 最终版 zh 浅色首屏：标题行 + `gico_dobutsu_shogi` 24vp 图标、绿色标语、三胶囊「你 4 子 / 电脑 4 子 / 提示 2/2」、「你的回合」、270×348 棋盘（上排电脑长颈鹿/狮子/大象、电脑小鸡、你的小鸡、下排你的大象/狮子/长颈鹿；你琥珀金、电脑靛蓝）、「你的持驹：—」「电脑的持驹：—」「点你的棋子，或点持驹打入。」、按钮「提示 / 重开」全在首屏（首次提示行也在） |
| `ar_initial_final` | 825,385 / 213,794 | 最终版 ar RTL 首屏：整页镜像（顶栏 / 胶囊 / 状态「دورك」/ 持驹行 / 按钮「إعادة اللعب / تلميح」），阿拉伯文标语与消息正常、数字 3×4 显示正确、9/9 命中 |
| `zh_dark_final` | 792,585 / 218,139 | 最终版 zh 深色首屏：深蓝底、暖金棋子牌（你）/ 淡紫棋子牌（电脑）、白描边胶囊与按钮，9/9 命中 |
| `zh_hint`（初版） | 777,053 / 211,181 | 提示：`DOBUTSU_HINT kind=move from=7 to=4 drop=0 depth=2 nodes=20 ms=469 value=-8 hintsLeft=1 my=4 ai=3 score=95`；胶囊 1/2、消息「提示：移动青圈的棋子到绿圈。」、理由「为什么：往后看 2 层，这步最稳；走完你 4 子、电脑 3 子。」 |
| `zh_after_move`（初版） | 641,289 / 187,228 | 你 7→4 吃电脑小鸡（`DOBUTSU_MOVE kind=capture from=7 to=4 my=4 ai=3 hm=001 ha=000`），电脑大象 2→4 反吃（`DOBUTSU_AI kind=capture from=2 to=4 depth=3 nodes=768 ms=888 value=16 my=3 ai=3 hm=001 ha=001`）；界面「你 3 子 / 电脑 3 子 / 提示 1/2 / 你的持驹：小鸡 ×1 / 电脑的持驹：小鸡 ×1 / 电脑吃掉了你的小鸡。」 |
| `zh_end`（初版） | 543,624 / 177,071 | 终局：26 手后 `DOBUTSU_END outcome=draw reason=repeat score=35 my=3 ai=3 hintsUsed=1 moves=26 hm=000 ha=101`；界面「对局结束」「三次重复局面：和棋。」「电脑的持驹：长颈鹿 ×1  小鸡 ×1」，score 35 = 40 − 5×1 提示 |

- **自动对弈（Python 参考模型驱动 + hdc 点击 + 逐手日志校验；`out/verify/rc778/autoplay_log.txt`）**：26 手（13 个人类回合）全部 `logmatch=true`，覆盖：人类 `drop chick@7`（手驹 001→000）、人类 5→2 吃大象入持驹 `hm=010` 再 `drop elephant@4`、电脑 2→4 / 1→2 吃子入持驹 `ha=002→101`、电脑 `drop chick@6`；最终三次重复和棋。普通档 800ms 达 3–5 层、1152–2048 节点（ms 813–897），日志 `value`/`my`/`ai`/`hm`/`ha` 与模型逐手一致。
- **32 语浅色真机矩阵（最终版，`results.json` / `progress.log`）**：zh、zh-Hant、en、ja、ko、fr、de、es、pt、it、nl、ru、uk、el、pl、cs、ar、fa、ur、he、hi、mr、tr、id、ms、fil、vi、sv、da、nb、fi、ro → **32/32 语言 `allOk=true`、288/288 串命中**（每语 16–20 秒，0 语重试）。
- 规则页 HowTo：zh 四段在「怎么玩」页真机渲染（文本 dump 21 节点，逐段 >40 字符）；规则页截图未取到（`guide_dobutsu_zh.jpeg` 实为其他页面，不作证据）；ar 规则页仅以 32 语 HowTo 文本与 RTL 矩阵为据。
- 模拟器已停、`out/rc778_slim_verify.hap` 已删、临时 dump 已清。

## 九、门禁、自检与文档

- 门禁与自检（`python tools/selfcheck_ai_guardrails.py` 新增 RC778 护栏；`python tools/check_all.py` 51 项门禁）：

- `python tools/check_all.py` → **`GATES PASS 51/51`**（`check_game_icons` 440 款全 `gico_<id>.png`；`check_dict_langs` 7250 行全 31 语；`check_i18n_placeholders` keys=7250 / 0 不一致；`check_i18n_coverage` games=440 / howto12min3=440 / name15=440 / tag15=440；`check_i18n_orphans`、`check_i18n_language_hygiene` 0 违规、`check_i18n_titles_hygiene` 0 违规、`check_cjk_leftovers` 0 违规、`check_name_langs` 440 款 ≥29 语、`check_howto` 100%、`check_howto_strings` games=440、`check_game_dupes`、`catalog_check` 等）。
- `python tools/selfcheck_ai_guardrails.py` → **`RC778_GUARDRAIL_SELFCHECK PASS 119/119`**（原 118 项 + 新增 RC778 护栏：图标 137,500 B / SHA / 256×256 / tint #E3E1C9 / PROVENANCE count=2、注册表完整条目、GameIcons / IconTint / GameHost 接线、引擎函数与全窗口 `jitterTie`、6 层·800ms 与 10 层·1500ms 与提示 700ms 调用点、I18n 两行 31 语、DICT 行 31 语、HowTo 440 块 × 31 语 × 4 段 = 124 段）。
- 过程记录：自检初跑 118/119 —— 护栏把 GameHost 中 `dobutsu_shogi` 出现次数写成 ≥3（实际 2 处：皮肤启用列表 + 渲染分支），改 ≥2 后通过；门禁初跑仅 `check_game_icons` 失败（位图名须为 `gico_<id>.png`，即 `gico_dobutsu_shogi.png`，修正命名与全部引用后 51/51）；布局压缩与文档同步后复跑均为 51/51 与 119/119。
- 文档同步：README 计数 439→440 款 / 531→532 个 `.ets` / 顶部 RC778 块；`docs/2.1.0-交付总览-20261214.md` 最新包与 RC778 行；`docs/2.1.0-最终验收-20261209.md` 最新补记；`交接-当前状态.md` 第 53 轮小节。

- 提交与推送核验：

已提交并推送 `backup/hp-main-20261218`（`HEAD` 与 `git ls-remote` 一致、工作树干净；提交短哈希与推送核验记录在 `out/rc778_round53_meta.json`）。提交内容：新增 `GDobutsu.ets`、`gico_dobutsu_shogi.png`、`assets/rc778_dobutsu/`、RC778 文档；修改 `GameRegistry/GameIcons/IconTint/I18n/GameI18n/GameHowTo/GameHost`、`tools/selfcheck_ai_guardrails.py`、README、交付总览、最终验收、交接。

## 十、遗留

- ~~深色 32 语矩阵未逐语重跑~~ → **第 54 轮已补齐**：深色 32/32 语言 `allOk=true`（288/288 串），规则页 `guide_dobutsu_zh.png` / `guide_dobutsu_ar.png` 与 `ar_dark_final.png` 实拍（见 [RC778 补记](RC778-补记-动物将棋32语深色真机矩阵与规则页zh-ar实拍.md)）。
- 设备实拍基于**瘦身验证副本** 885,306,898 B；完整 1.04GB 最终包未在设备安装（设备 /data 可用 3.75 GB）。
- 截图证据混有两版：`zh_hint` / `zh_after_move` / `zh_end` 来自**初版**（Canvas 306×392），`zh_initial_final` / `ar_initial_final` / `zh_dark_final` 与 32 语矩阵来自**重排版最终包**；两版规则/搜索/日志/文案相同，仅布局常量与绘制半径不同。
- 布局压缩后，带首次提示行的首屏在 2224×2496 折叠屏刚好放下全部元素（含按钮）；更小分辨率手机（如 1080×2340）未实测，放不下时仍可在 Scroll 内滑动。
- 模拟器稳定性风险：8 GB 主机同时跑 DSH 与 3072 MB 模拟器出现 3 次 `Emulator Freeze` / guest panic；需先释放主机内存（本轮关闭豆包桌面与残留 Edge 约 500 MB）再开模拟器；`config.ini` 已还原 `hw.ramSize=3072`。
- 32 语翻译由子代理产出并过机器校验，建议上线前母语审校；`小鸡 / 母鸡` 为本轮新增译文，`狮子 / 长颈鹿 / 大象 / 将军！` 复用既有 31 语行。
- `dobutsu_shogi` 未接入 LAN 白名单（仍 55 款）与风格包；成就走全局体系自动计入。
- 过程教训：曾误用 `set_member_model`（target 留空）试图批量切模型 —— 回执显示 10 个成员被写入 `amd-tokenfactory/…` 选择（其中 5 个事件写入失败仅同步视图）；随后逐个恢复因「名册为空，无法定位 Lead」失败。此后只用 `subagent(provider, model)` 给自有子代理指定免费模型，不再碰该工具。
- 旧产物清理：本轮清掉了 `entry/build`（11.26 GB，含 rc693 以来的旧 `.bak` HAP 副本）与 `out/` 下 15 个自有旧失败诊断 HAP（1.92 GB），台账 `C:\dsh-work\cleanup-20261229.json`；`release/` 47 个正式包全部保留。
- 既有大方向遗留不变：真机（非模拟器）性能、完整包安装、真实 GRAVITY 方向实机、LanLobby 房间行 / StatsCard 桌件真机展示、皮肤 / 风格包 / 端侧 AI / 周期任务、更多新游戏（法诺罗纳 / 鬼手棋 / 克里比奇等）。
- 磁盘：C 14.91 GB / D 19.58 GB（C 低于 20 GB 报告线，D 已从 10.58 GB 回升）。
