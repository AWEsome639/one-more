# RC793：新游戏 #448 播种归仓 Tchoukaillon —— 单排播棋数学益智（收种入仓、贪心提示、无限撤销、TKTEST），447 款 / MATH 68 / 32 语

> 2026-12-31 第 80 轮｜最终包 `release/onemore-2.1.0-rc793-debug-signed.hap` **1,045,916,721 B（997.46 MiB，较 RC792 +291,839 B）** / SHA-256 `6c9c31ecdb862fc85e7ede5ca494351ae166cacbac51a494ded7170dc0670284`；最终构建（第 2 次）`BUILD SUCCESSFUL in 25 min 25 s 764 ms`（CompileArkTS 24 min 29 s 656 ms；PackageHap 13 s 741 ms；SignHap 21 s 229 ms）；**447 款 / MATH 68 / BOARD 52 / CLASSIC 61 / 32 语 / 100 成就 / 51 门禁**。

## 一、规则（本应用明确边界）

- **状态**：仓 store + 坑 pits[1..p]，第 i 号坑 0 ≤ pits[i] ≤ i（初始布局与贪心路径成立；非贪心点击可把更小的坑顶到 i+1 超载，引擎不做 ≤ i 截断）；总种子 n = store + Σ pits[i] 守恒。
- **开局（唯一可解）**：store=n、pits 全 0；反复找最小下标 k 使 pits[k]==0 → 置 pits[k]=k、pits[1..k-1] 各 −1、store−1，直到 store=0。初始 store=0。
- **一步**：仅 pits[i]==i 的坑可点（可收的坑）→ pits[i]=0、pits[1..i-1] 各 +1、store +1。
- **胜/死局**：所有坑为 0（store==n）即胜；仍有种子在外但无任何可收的坑 → 提示「没有可收的坑了，撤销一步或重开吧。」，不判负。
- **提示/撤销**：提示指出编号最小（离仓最近）的可收坑；次数 3/2/1（随难度）；次数用完提示「提示次数用完了，靠你自己啦！」。撤销不限次数（空栈/已胜时无效）。
- **计分**：胜时 max(20, 100 − 5×提示次数 − 10×撤销次数)；未胜不结算。
- **难度**（只改种子数）：简单 6 / 普通 10 / 困难 14（开局坑数 p：n=6→4，n=10→5，n=14→6；贪心步数恒等于 n）。
- **日志**：`TK_START diff= seeds= pits= hints=`、`TK_MOVE pit= store= moves=`、`TK_BAD pit= seeds=`、`TK_UNDO undos= store=`、`TK_HINT pit= hintsLeft=`（次数尽 `TK_HINT none hintsLeft=0`）、`TK_END score= hintsUsed= undos= moves= diff=`、`TKTEST self= t1..t8 maxSteps30=`。
- **自测 TKTEST（同步、毫秒级）**：t1 n=1..5 初始布局 [1],[0,2],[1,2],[0,1,3],[1,1,3]；t2 n=1..30 构造性质（store=0、总数=n、0≤pits[i]≤i）；t3 n=3 [1,2] 三步进仓（可收 1&2、不可收 3）；t4 n=10 守恒且 pits[1]=0 不可收、n=5 可收 3 不可收 2；t5 贪心 n=1..30 全部通关；t6 n=5 贪心 5 步、先点 3 再点 2 死局；t7 难度种子数/提示次数/计分；t8 撤销栈模拟 + maxSteps30≤80。

## 二、原型与数学结论（out/verify/rc793/tk_ref.cjs + tk_ref_report.{json,md}）

- **17/17 断言 PASS**；n=1..40 贪心全部通关、步数恒等于 n（每次点击 store 恰 +1，开局 store=0、胜态 store=n，故任何获胜路径都恰 n 步）。
- 坑数：n=1..20 最大 p=7（首次 n=18）；n=1..40 最大 p=10（首次 n=34）；p 首次达值：1@1, 2@2, 3@4, 4@6, 5@10, 6@12, 7@18, 8@22, 9@30, 10@34。
- **贪心是唯一获胜策略**：存在更小可收坑 a<b 却点了 b 时，坑 a 从 a 增到 a+1 永久超载、无法再收 → 必败；n=1..12 暴力枚举每个 n 获胜路径恒为 1（即贪心路径）、非贪心获胜边 0；随机模拟（每 n 2000 局）曾偏离贪心 0 胜；uniform 精确胜率 = Π(1/可收坑数)（n=3,4 50%、n=5,6 25%、n=7 12.5%、n=8 6.25%、n=9,10 2.08%、n=11,12 1.04%）。故本作是「唯一解执行型」数学益智：点错须撤销/重开，提示总指最小可收坑。
- **JS 镜像**（out/verify/rc793/tk_mirror.cjs）t1..t8 全 true、maxSteps30=30；镜像修正了两处手算断言（t1 循环越界比较 undefined；t3 n=3 开局 [1,2] 应断言可收 1&2 且不可收 3）。

## 三、引擎与接线

- **GTchoukaillon.ets 428 行 / 约 18 KB 原创 ArkTS**：@State store/pits/pitCount/total/over/msg/hintsMax/hintsLeft/hintPit/undos/hintUsed/movesMade/tickN/showHelp + **@State undoCount**（撤销按钮 enable 响应式；undoStack 为普通数组）；规则函数 tkSeedCount/tkHintsOf/tkScoreOf/tkBuildStart/tkTotal/tkCanMove/tkApply/tkSolved/tkNearest/tkMaxPit/tkGreedySteps；UI：24vp 图标+名称+「{0} 颗种子」、标语、状态行、固定 `.height(44)` 消息行、坑行 `.direction(Direction.Ltr)`（RTL 下坑序不镜像）、仓盒 54×64 + 圆形收种按钮 42×42（可收黄 `#FDE68A`/边 `#D97706`，提示蓝 `#93C5FD`/边 `#2563EB`）、提示/撤销/重开/怎么玩（规则长文展开在按钮下方）、Scroll + maxWidth 430。
- **接线**：GameRegistry +1 行（`tchoukaillon`，MATH 67→68，447 款，`Palette.rose`，🌾，baseXp 14，tags tchoukaillon/math/puzzle/solo/sowing/classic/tap/hint/undo）；GameIcons；IconTint `#E6CCAC`（case 447）；GameHost import + isContentHeavy + 分支 `GTchoukaillon({ theme, restartToken, onFinish })`。
- **i18n**：GAME_NAME/GAME_TAGLINE 各 +1 行 31 列；DICT 新增 11 行 + 复用「撤销」= 12 键 × 31 列；GameHowTo `tchoukaillon` 31 语 × 3 段 = 93 段。
- **翻译**：source_pack 12 键 + name/tagline/HowTo 3 段；6 路（tr3-a..f）× 5 语；逐语 validate 30/30 errors=0（nl/sv/da/nb/fi 保留原名 Tchoukaillon，各 2 条「与 en 相同」warn）；merge.cjs（before-rc793 备份）。译名示例：ja チュカイヨン、ko 츄카이용、ru/uk Чукайон、fr Récolte au grenier、de Ernte im Speicher、ar تشوكايون、hi चौकायोन。
- **图标**：豆包水彩 3 候选（17:36:58–17:41:43 约 5 分钟全成）；选 `tk_icon`（暖羊皮纸水彩、木托盘 5 个坑 1/2/4/6/9 颗由少到多、编织仓、金色弧线一粒发光种子入仓；无文字/数字/水印/第三方 IP）；`gico_tchoukaillon.png` **112,791 B**、sha256 `8befd0729f248a8afcfddeb82478ba77c20032c1035885c8f717d4fb2bca1f42`（256×256 RGBA）；`assets/rc793_tchoukaillon/`（icon_raw_1024.png、icon_src_1024.png、PROVENANCE.json round 80/RC793/#448）；tint `#E6CCAC`；提示词要求各坑 1/2/3/4/5 颗、实际生成 1/2/4/6/9 颗（仍递增），已在 PROVENANCE 如实记录。
- **自检**：selfcheck_ai_guardrails.py 更新旧计数（rc788 447 款/13857 段；rc789..rc792 reg/wire 447）并新增 RC793 块 → `RC793_GUARDRAIL_SELFCHECK PASS 134/134`。

## 四、构建

- 第 1 次（02:11:41–02:41:22）：`BUILD SUCCESSFUL in 29 min 36 s 919 ms`（CompileArkTS 28 min 30 s 909 ms、PackageHap 13 s 689 ms、SignHap 26 s 797 ms），HAP 1,045,917,618 B / sha256 `181cde3cded2fec68d01a328c6c0232b98e53bb16390389ba9a062a6897062ea`。真机三探针（zh 浅色、en 深色、ar 深色 RTL）均 missing=[]、TKTEST 全过、提示/收种/重开正常，但撤销按钮点按无 `TK_UNDO`——根因 `undoStack` 非 @State，push 后按钮 `enabled` 绑定不刷新。
- 第 2 次（最终，02:50:09–03:15:40）：`BUILD SUCCESSFUL in 25 min 25 s 764 ms`（CompileArkTS 24 min 29 s 656 ms、PackageHap 13 s 741 ms、SignHap 21 s 229 ms）；最终包 **1,045,916,721 B（997.46 MiB，较 RC792 1,045,624,882 B +291,839 B）** / sha256 `6c9c31ecdb862fc85e7ede5ca494351ae166cacbac51a494ded7170dc0670284`；瘦身副本 888,275,699 B（去 29 张暗色语言背景等，供真机安装）；构建期间只做轻量轮询。

## 五、真机验收（onemore_fold；RC793 瘦身副本 888,275,699 B）

- **环境**：重置 onemore_fold 测试 userdata 后全新系统（C 14.55GiB 启动；临时 `hw.ramSize=2048`，验后恢复 3072）；开机 142s；hdc install 瘦身包成功；验收后停模拟器、删瘦身包、清残留 tmp qcow2。
- **探针**（zh 浅色 / en 深色 / ar 深色 RTL，build2 各 missing=[]，TKTEST 全 true，提示 pit=5、收种 pit=5 store=1 moves=1、撤销 `TK_UNDO undos=1 store=0`、重开新 TK_START）：missing=[]，`TKTEST self=PASS t1=true … t8=true maxSteps30=30`，`TK_START diff=1 seeds=10 pits=5 hints=2`，点提示→`TK_HINT pit=5 hintsLeft=1`，点 5 号坑→`TK_MOVE pit=5 store=1 moves=1`，点撤销→`TK_UNDO undos=1 store=0`（build2 验证），点重开→新 `TK_START`。
- **矩阵**：32 语浅色 32/32 + 深色 32/32（0 失败；64 张截图 11,466,053 B；nTexts 最少 31；每语校验 title/tagline/statusRun/seeds/storeLabel/msg/btnHint/btnUndo/btnRestart/btnHowTo 共 10 项 + `TKTEST self=PASS` + `TK_START diff=1 seeds=10 pits=5 hints=2`）。说明：首轮浅色跑出 ja/ko/el/cs/fa/ur/he/mr/ms/fil/fi/ro 共 12 语 btnUndo 不匹配——原因是我把新译当成了期望值，而 `撤销` 键复用旧 DICT 行（如 ja 元に戻す、ko 실행 취소）；修正 tk_expected.json 从 DICT 实际行取值后补跑 12 语全部通过（浅色重跑 12/12），深色首轮即 32/32。证据 out/verify/rc793/matrix_*.json、progress_matrix_*.log、tk_device.json。

## 六、事故与清理

- 构建前 `arkts_check` 对 GameRegistry/GameHost 两文件超时（>10 分钟；引擎+IconTint/GameIcons 16s 通过）；未误判为失败，最终构建成功即验证了接线。
- 磁盘告警：C 盘一度 9.05GiB（<10GB，已写回执）→ 清残留 `userdata.tmp.img.qcow2` 1,196MB（cleanup-20261231a.json）；D 盘一度 9.17GiB（<10GB）→ 清 11 个旧轮归档瘦身包 1,318MB（cleanup-20261231b.json）；重置 onemore_fold userdata 4,431MB（cleanup-20261231c.json，测试设备数据）；验后删瘦身包；临时 ram 已恢复 3072。
- 收尾磁盘：C 12,051,378,176 B（11.22GiB）/ D 12,109,385,728 B（11.28GiB）（C/D 均 <20GB 报告线）。

## 七、遗留

- **规则本身「唯一获胜路径」**：任一非贪心点击必致超载死局（原型 F1/F2），提示/撤销是唯一补救；属数学益智形态，无搜索 AI。下轮可评审是否加「反向构建模式」等增强策略性。
- 30 语新译未母语审校；nl/sv/da/nb/fi 保留英文名 Tchoukaillon，各 2 条同名 warn。
- 怎么玩展开的规则长文仍在按钮下方（首屏外需下滑，与 RC791/RC792 同款）；RTL 下坑行钉 Ltr（坑号从左到右）。
- 既有遗留不变：release/ 旧包 29.74GB+ 待奥森定夺、GAME_NAME 孤儿行 life/sieve、ur 深色首启底部按钮、Onitama 若干真机项、完整 1.04GB 包未装设备（只装瘦身副本）、onemore_fold 重置后为全新 userdata、C/D <20GB。
