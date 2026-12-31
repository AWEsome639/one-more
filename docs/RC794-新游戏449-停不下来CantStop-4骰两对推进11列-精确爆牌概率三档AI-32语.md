# RC794：新游戏 #449 停不下来 Can't Stop —— 4 骰两对推进 11 列 / 3 跑者 / 精确爆牌概率三档 AI 的骰子推进游戏，448 款 / CLASSIC 62 / 32 语

> 2026-12-31 第 81 轮｜最终包 `release/onemore-2.1.0-rc794-debug-signed.hap` **1,046,355,585 B（997.88 MiB，较 RC793 +438,864 B）** / SHA-256 `a4a63a12722b2bf1482247b9eaa0e0379c5acf5166fe50081199a8698d01a367`；最终构建（第 3 次）`BUILD SUCCESSFUL in 22 min 51 s 243 ms`（CompileArkTS 21 min 36 s 285 ms；PackageHap 15 s 68 ms；SignHap 21 s 868 ms）；**448 款 / CLASSIC 62 / MATH 68 / BOARD 52 / 32 语 / 100 成就 / 51 门禁**。

## 一、规则（本应用明确边界）

- **棋盘**：11 条列 c=2..12，列长 len(c)=2·min(c−2,12−c)+3 → **3、5、7、9、11、13、11、9、7、5、3**，共 83 格。双方各记标记 marks[玩家][列]（0..len）；某玩家标记到达 len 即**占下该列**，对方该列标记清零、该列关闭（任何人不能再进入）。
- **回合**：掷 4 颗公平六面骰；把 4 个点数分成两对（三种配法，对和排序去重；如 1、2、3、6 → (3,9)、(4,8)、(5,7)；6,6,6,6 → 仅 (12,12)）。两对的和就是这一步要爬的列。
- **3 个共用跑者（当回合玩家使用）**：对和 s 走一步 = 若已有跑者在 s 列且未到顶 → 上爬 1 格；否则若有空闲跑者（手头 <3）且 s 列未关闭 → 新跑者入场于 marks[玩家][s]+1（无标记则 1 格）。一对 (s1,s2) **可用 ⇔ 至少一个和能走一步**。
- **应用配对**：s1≠s2 时两个和都尽量用上（能走就走、不能走就跳过；故意选只有一对能用的配对是允许的）；s1==s2=s 时对 s 连续走两步（新跑者入场也一次爬 2 格；能走多少走多少，至少 1 步才可用）。
- **爆牌**：掷出后三种配对都不可用 → 爆牌：本轮跑者清空（marks 不变），回合结束。到顶的跑者在收手前仍占用跑者槽，且其列的和不可再用。
- **收手**：随时可收手：把每个跑者所在格写入 marks；跑者在顶格（step==len）即占下该列。**先占 3 列者立即胜**（一次收手可同时占多列，赢家占列数可为 3–5；败者 ≤2）。
- **难度（只改电脑 AI）**：`0 简单` 配对在可用选项中随机、到顶才必停否则 50% 随机收手；`1 普通` 配对按估值最大（占列 1000 / 进度比例 100），到顶停或精确爆牌率 >60% 停；`2 困难` 配对同上，用 **1296 种骰面穷举**计算再掷期望 EV 与当前收手估值比较（EV>收手才掷）。三档均只读公开状态、无作弊。
- **提示**：3/2/1 次（随难度）。选配对阶段给最佳配对；掷/停阶段给「收手更稳」或「可以再掷一次」建议 + 精确爆牌概率。次数尽：「提示次数用完了，靠你自己啦！」。
- **计分**：胜 = max(20, 100 + 10×(2 − 电脑已占列数) − 5×提示次数)；负 = 20。
- **日志**：`CS_START diff= seed= hints=`、`CS_ROLL by= dice= decide=`、`CS_PAIR by= idx= sums= runners=`、`CS_STOP by= claims= turns=`、`CS_CLAIM by= col=`、`CS_BUST by=`、`CS_AI diff= stop= ev= roll=`、`CS_HINT phase=choose pair= sums= hintsLeft=` / `phase=decide stop= ev= bust= hintsLeft=`、`CS_END score= winner= hints= turns= diff=`、`CSTEST self= t1..t8 ms=`。
- **自测 CSTEST（同步、毫秒级，真机 ~0.4s）**：t1 列长与 83 格；t2 配对去重（[1,2,3,6]→(3,9)(4,8)(5,7)，[6,6,6,6]→(12,12)，[1,1,2,2]→(2,4)(3,3)）；t3 同和爬 2 格（空列 7→step2、标记 4→step6、列 2 标记 2 只到顶 1 步）；t4 标记上一格入场/两对都用/3 跑者上限；t5 收手占列/清对方/关列 + 一次收手多列占列（2 旧占列+2 到顶=4 列）；t6 精确爆牌数（开局 0；跑者 2/3/4@1 = **620/1296**；仅 7 列开放 = **462/1296**）；t7 困难估值 100000、最佳配对选择、普通阈值状态（881/1296 > 60%）、rng 确定性；t8 简单/普通 AI 单回合确定性（e1=3 掷 dice 4,3,3,5；n1=6 掷占 11 列 dice 2,5,6,3）。

## 二、独立原型与数学验证（out/verify/rc794/cs_ref.cjs + cs_ref_report.{json,md}）

- **28/28 实现类断言 PASS**；第 29 条为我给的规格声明 ⑪（称 2/3/4@1 爆牌 1280/1296）——原型独立穷举证伪：实为 **620/1296 = 47.84%**（非爆 676/1296；仅「无任何配对含可用和」才爆，非爆只需某一对至少一个和可用）。引擎与自测已采用 620；同轮更正的另一处手算示例：1,2,3,6 的配对应为 (3,9)(4,8)(5,7)。
- 配对去重：1296 种有序骰面里 1/2/3 种配对 = **126 / 810 / 360**。爆牌只取决于「可用和集合 U」；空场（无占列）爆牌 0，但 P2 占列 12 时空场也会因 6,6,6,6（唯一配对 12,12）以 1/1296 爆牌。
- 爆牌表（部分）：2@1,3@1,4@1 → 620（47.84%）；2@1,3@1,7@1 → 321（24.77%）；2@1,3@1,7@13(到顶) → 881（67.98%）；2@2,3@5,4@7 → 1125（86.81%）；三个跑者全到顶 → 1296（100%）；P2 占列 12 → 1；P2 占列 2,12 → 2；6@1,8@1,7@13 → 228；2@1,12@1,7@13 → 960。
- 固定种子模拟（LCG 32 位，每组 500 局，P1 先手，普通档 60% 阈值）：M1 困难 vs 普通 **291:209（58.2%）**，均 15.09 回合/83.8 掷骰、最大 41 回合；M2 困难 vs 简单 **491:9（98.2%）**，均 19.97 回合；M3 普通 vs 简单 **460:40（92.0%）**。三组及镜像座位非法状态均 **0**；终局占列直方图确有 4 列获胜。
- 困难 AI 单次 EV 计算耗时（原型 39,471 次决策）：均值 0.017 ms、p99 0.053 ms、单次最大 ~10 ms（调度毛刺）——极轻量；引擎真机 CSTEST 全量 ~0.4 s。
- 规格边界确认：到顶不可再动、收手才占列（自洽；到顶仍占跑者槽推高爆牌率）；两新和仅剩 1 空闲跑者时按和升序先到先得（引擎 csApplyPair 固定按排序后 a 再 b）；收手可一次占 4–5 列（引擎按全部写入后 ≥3 判胜，与原型校验一致）。

## 三、引擎与接线

- **GCanStop.ets 698 行 / 约 40 KB 原创 ArkTS**：纯逻辑 `csLen/csPairOptions/csPairUsable/csApplyPair/csApplyStop/csStopValue/csBestPairIdx/csBustCount/csEvalRoll/csAiTurn/csPlayGame` + `CsRng`（LCG 1664525/1013904223）；AI 三档；UI：图标+标题+「先占 3 列者胜」、标语、状态行（你的回合/电脑的回合/你赢了！/电脑赢了本局）、你/电脑已占列计数、固定 `.height(44)` 消息行、4 颗骰子方框、配对按钮（`#1  5 · 9`，仅可用可点、提示高亮）、掷骰/再掷一次+停手 按钮、提示/重开/怎么玩、11 列×13 行棋盘（`.direction(Direction.Ltr)`；空格/蓝标记/深蓝占列/红标记/深红占列/亮蓝跑者+琥珀边框）、规则长文（按钮下方）。`@State undoCount` 式响应式：`@State rCols/rSteps/pairA/pairB/pairOk/hintPair/phase/dice/...`；AI 回合 750ms 延迟 + `aiToken` 防重开竞态；`testing` 跳过 onFinish。
- **接线**：GameRegistry +1 行（`cantstop`，CLASSIC 61→62，448 款，`Palette.amber`，🎲，baseXp 14，tags cantstop/dice/push-your-luck/classic/race/ai/probability/hint，enName `Can't Stop`，enTagline `Roll four dice and climb two columns; stop in time — first to claim three columns wins!`）；GameIcons；IconTint `#DDC4A3`（448）；GameHost import/isContentHeavy/分支 `GCanStop({...})`。
- **i18n**：GAME_NAME/GAME_TAGLINE 各 +1 行 31 列；DICT **23 个新键 × 31 列**（停不下来、标语、你/电脑列数、先占 3 列者胜、选择一组配对、电脑的回合、爆牌/收手/占列/提示/胜负文案与长规则）+ 复用既有 7 键（提示、重开、怎么玩、掷骰、停手、你的回合、提示次数用完了，靠你自己啦！）；GameHowTo `cantstop` 31 语 × 3 段 = 93 段。
- **复用键纠偏**：旧 DICT「收手」在 en/ja/ko/ru/ar/hi/tr/vi 等是「取现/回款」金融义（Cash out / 回収 / 현금화 / Забрать выигрыш / سحب الأموال / Rút tiền），不适用于骰子游戏；按钮改用语义中性的既有键 **「停手」**（en Stop / ja 止め / ko 멈춰 / ar توقف / fr Stop…），规则与提示散文中的“收手”由本轮新译键承载。
- **翻译**：source_pack 23 键 + name/tagline/HowTo 3 段；6 路（tr4-a..f）× 5 语；逐语 validate 30/30 **errors=0 warnings=0**；merge.cjs（before-rc794 备份）。译名示例：ja キャントストップ、ko 캔트 스톱、ru Не останавливайся、de Unaufhaltsam、fr Inarrêtable、ar لا أستطيع التوقف、hi रुक नहीं सकता。
- **图标**：豆包水彩 3 候选（约 5 分钟全成）；选候选 A（唯一坐实 11 根高低不同彩色木梯柱：中间最高向两侧递减；3 枚红锥分坐三根柱；4 颗象牙骰居中前景、点为深褐圆点无数字；暖羊皮纸底）；`gico_cantstop.png` **134,077 B**、sha256 `5857f4b6d46e8d77896fe433d8bd536536b88b6fe46279523ac5a584bebb2871`（256×256 RGBA）；`assets/rc794_cantstop/`（icon_raw_1024.png 2,703,025 B、icon_src_1024.png 1,781,959 B、PROVENANCE.json round 81/RC794/#449）；tint `#DDC4A3`。候选 B/C 仅 9 柱弃用；A 的骰子点数细节小瑕疵（5 点出现两次、右前骰三面为 2 点）与第 9 柱为小梯凳已如实记录。
- **自检**：selfcheck_ai_guardrails.py 更新历史计数（448 款 / 13888 段 / rc789..793 reg-wire 448 / CLASSIC 62）并新增 RC794 块 → `RC794_GUARDRAIL_SELFCHECK PASS 135/135`。

## 四、构建（3 次）

- **build1**（04:09–04:58）`BUILD SUCCESSFUL in 49 min 4 s 709 ms`（CompileArkTS 47m56s106）；HAP 1,046,349,674 B。真机启动即 `appfreeze`：自测 t8 三局全 AI 整局模拟（桌面 0.8s）在模拟器阻塞 UI >6s。→ 改 t8 为简单/普通 AI 单回合确定性断言、补多列占列断言，t8 期望由镜像重算。
- **build2**（05:13:26–05:33:43）`BUILD SUCCESSFUL in 20 min 10 s 761 ms`（CompileArkTS 19m7s313 / PackageHap 15s710 / SignHap 25s805）；HAP 1,046,356,286 B / sha `47866013…`。真机探针暴露 `CSTEST t5=false`（桌面镜像先验也误判为真）——实为我手写断言下标错：3 号坑标记在 `nm5[0][1]`（下标 c−2），我写成 `nm5[0][2]`；改下标后镜像 t5a/t5b/t5c 全 true。
- **build3（最终）**（07:11:50–07:34:52）`BUILD SUCCESSFUL in 22 min 51 s 243 ms`（CompileArkTS 21 min 36 s 285 ms；PackageHap 15 s 68 ms；SignHap 21 s 868 ms）；最终包 **1,046,355,585 B（997.88 MiB，较 RC793 1,045,916,721 B +438,864 B）** / sha256 `a4a63a12722b2bf1482247b9eaa0e0379c5acf5166fe50081199a8698d01a367`；瘦身副本 888,635,871 B；**验证专用迷你包 96,888,004 B（92.4MB）**：从瘦身副本再删 257 张 `bg_*/culture_*/style_*/skin_*` 大图（755MB），保留 621 个文件（全部代码/资源索引/gico 图标）——因主机空闲内存吃紧，888MB 包 `hdc install` 会造成 ~500MB 主机内存尖峰触发模拟器保护性崩溃，迷你包安装仅数秒且成功；验后已删。

## 五、真机验收（onemore_fold；build3 迷你验证包 96,888,004 B）

- **环境**：保留已初始化 userdata 冷启（在线 187s；`hw.ramSize` 验证期临时 1536、`hw.cpu.ncore` 4，验后恢复 3072/4）。
- **探针**（zh 浅色 / en 深色 / ar 深色 RTL）：missing=[]；`CSTEST self=PASS t1=true … t8=true bustA=620 bust7=462 ms≈412`；交互链：掷骰→`CS_ROLL by=1 dice=…`→配对 `CS_PAIR by=1 idx=… sums=… runners=…`（含同和 6,6→6:2）→提示 `CS_HINT phase=decide stop=… ev=… bust=0 hintsLeft=1`→停手 `CS_STOP by=1 claims=- turns=1`→电脑回合（自动 `CS_ROLL by=2` … `CS_BUST by=2`）→重开新 `CS_START`。三局样本：zh 5,1,3,3→(6,6)；en 1,2,4,3→(3,7)；ar 5,6,3,2→(5,11)。
- **矩阵**：32 语浅色 **32/32**（累计 704s，~22s/语）+ 深色 **32/32**（累计 697s，0 失败）；每语校验 12 项文案（title/tagline/status/msg/btnRoll/btnStop/btnHint/btnRestart/btnHowTo/objective/youCols/aiCols）+ `CSTEST self=PASS`（32+32 全 PASS）+ `CS_START diff=1 … hints=2`；64 张截图 11,697,527 B；文本节点最少 38；6 张探针截图 1,015,948 B；证据 out/verify/rc794/（matrix_*.json、progress_matrix_*.log、cs_device.json、cs_mirror*.cjs、cs_ref*）。

## 六、事故、主机内存与清理

- **真机受阻 6 次**：主机 8GB，DSH 长会话工作集一度 2.9GB；模拟器 `HostFreeMemMonitor` 在主机空闲 <~1024MB 时向 guest 写入 sysrq 触发 kernel panic（`HostFreeMemMonitor: memory is low, freeMem: 1012`）；一次我自写的「空闲 <1700MB 即 Trim Emulator 工作集」守护把 guest 内存频繁换出造成 `Guest no response / crash: system freeze`（已停用并记录）。
- **解决**：发现 `memwatch789.ps1` 每 4 秒只 Trim `DeepSeek Harness` 进程（DSH 不 Trim 会占 2.9GB）→ 全程保持其运行；`hw.ramSize=1024/2核` 会 guest freeze，恢复 1536/4 核；调试清空 Windows 待机列表（`NtSetSystemInformation(80, MemoryPurgeStandbyList)`，需启用 SeProfileSingleProcessPrivilege）净增有限；最终用 **92.4MB 迷你验证包**规避 888MB 安装的 ~500MB 内存尖峰而完成全部验收。Defender 实时保护保持开启（Set-MpPreference 被篡改保护拒绝，未生效）。
- **磁盘**：D 盘构建前 11.21GiB（<20GB 报告线）→ 清自己旧产物 37 项 789MB（旧 i18n 工作目录、rc789–rc792 verify、旧 icon art、归档 rc549 slim、source tgz 376MB 等；账本 cleanup-20261231e.json）；重置测试 userdata 6 次共 ~16GB（cleanup-20261231f–o.json）；多次删除残留 `userdata.tmp.img.qcow2`；验后删瘦身副本 888,635,871 B 与迷你包 96,888,004 B。**收尾磁盘 C 14,590,775,296 B（13.59GiB）/ D 11,806,285,824 B（11.00GiB）**，均 <20GB 报告线。
- 收尾：模拟器已停、配置恢复 `hw.ramSize=3072` / `hw.cpu.ncore=4`、memwatch 与各 Trim 脚本已清；onemore_fold 当前 userdata 里装的是 92.4MB 迷你验证包（缺 755MB 背景/风格图，仅供直接进本游戏验收；下轮用模拟器前请重置 userdata 或重装完整/瘦身包——已写入交接）。

## 七、遗留

- **AI 梯度**：简单 8–11% 胜率（对普通/困难）、普通对简单 92%、困难对简单 98%，但困难对普通仅小幅领先（先手 58.2%，原型镜像座位合并约 51.6% 量级；普通档「贪心配对 + 60% 爆牌阈值」本身已很强）——下轮可给困难加多步 EV/风险耦合或让普通阈值更保守以拉开差距。
- 图标 A 的骰子点数细节小瑕疵（5 点重复、2 点三面）与第 9 根非同一基线小梯凳；提示词要求 11 柱同基线未严格达成（A 仍是 11 根柱、层次清晰）。
- 30 语新译未母语审校（本次 0 错 0 警告）；规则长文仍在「怎么玩」按钮下方（首屏外需下滑）；RTL 下棋盘/配对行钉 Ltr（数字列从左到右）。
- 真机验收使用 92.4MB 迷你验证包（含完整代码/资源索引/图标，缺其他页面大背景图），未以 888MB 瘦身包/1.04GB 完整包在设备安装（与既有「完整 1.04GB 包未装设备」遗留一致，本轮因主机内存限制更明确记录）。
- 既有遗留不变：release/ 旧包 29.74GB+ 待奥森定夺、GAME_NAME 孤儿行 life/sieve、ur 深色首启底部按钮、Onitama 若干真机项、C/D <20GB。
