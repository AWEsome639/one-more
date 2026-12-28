# RC775：新游戏 #439 苏拉卡尔塔棋 Surakarta —— 绕角环滑行吃子（6×6 · 各 12 子 · 8 条角环道 · 32 语 · 438 款 / BOARD 46）

> 2026-12-28 第 49 轮｜目标「把 One More 扩成无限接近 4GB 空间的完美游戏」本轮回到**游戏扩容**主线：接上一款新游戏 #438 虎羊棋（RC537，12-20），按 `out/artscale/candidate_games.md` 候选第 2 名「苏拉卡尔塔棋 Surakarta」（印尼爪哇传统抽象棋，规则公有领域）落地 **#439**。新游戏自带上架所需的全部要素：原创 ArkTS 规则引擎、三档公平 AI、可解释提示、可复算自测、豆包原创图标，以及随包 **32 语**名称 / 标语 / 四段规则 / 界面文案。
>
> 最终包：`release/onemore-2.1.0-rc775-debug-signed.hap`，**1,041,224,246 B ≈ 992.99 MiB**（较 RC774 **+551,932 B**），SHA-256 `8a5c8cc1822c444f331878a9b6d4597bbf1cef6f9af5ee64bac7bf2bbfe56d98`；`BUILD SUCCESSFUL in 22 min 5 s 657 ms`。版本仍 2.1.0 / versionCode 2100001；权限未变（3 条）；**438 款 / 100 成就 / 51 门禁**；分类计数 BOARD 45→46（CLASSIC 59、LOGIC 57、SPATIAL 81、MATH 67、MEMORY 75、WORD 53）。

## 一、规则（按公开规则实现，本应用自定的和棋边界写进 HowTo）

- **棋盘**：6×6 共 36 个交叉点（六横六竖）。四个角各画**内、外两条同心圆环道**（全盘 8 条）；圆环圆心在角点，内环半径 1 格、外环半径 2 格——内环恰好与「第 2 条内列」的上下端点（切点 A）和「第 2 条内行」的左右端点（切点 B）相切，外环同理与「第 3 条内列 / 内行」相切。全盘共 **16 个切点**（`portA` 8 个在顶/底边、`portB` 8 个在左/右边），每个切点同时是直线上的点与环道上的点。
- **棋子与先手**：双方各 12 子。电脑（AI）占上方两行，你占下方两行，中间两行空；**你执下方先手**。
- **普通走法**：一枚己子向横、竖、斜 8 邻域走到相邻空点（类国际象棋的王），**不能吃子**。
- **吃子走法**：沿直线或环道滑行，全程**至少经过一条环道**，途中**只能越过空点**，最后落在敌子上把它吃掉（每次只吃落点上的那一枚；吃子非强制）。直线与环道只在切点相接：棋子滑到切点时可按切向进入圆环（角速度方向由进入方向唯一确定），绕圆弧到另一切点按切向滑出并接回直线；同一条路线可连续经过一条或多条环道，同一空点可经过多次；滑动途中离开的起点视为空点。
- **终局**：吃光对方 12 子者胜；轮到某方却无任何合法走法（不能走一步也不能吃子）该方判负；**同一局面（含行棋方）第三次出现**判和；**连续 40 轮（双方各走 40 步 = 80 半回合）无吃子**时子多者胜、子数相同判和（本应用约定，HowTo 已写明）。
- **难度（只影响电脑搜索与提示次数，电脑只从合法走法里选）**：简单 = 1 层静态评估、在接近最优的前三名里按 60/25/15 权重随机，3 次提示；普通 = αβ 搜索 2 层（限时 800ms），2 次提示；困难 = 迭代加深至 4 层（限时 1500ms，超时丢弃未完成层、取上一层最优合法步），1 次提示。提示搜索深度：普通/困难 = 2 / 3 层（限时 700ms）。
- **提示与「为什么」**：点提示用青圈标出建议起点、绿圈标出落点；若该步是吃子，落点改玫红圈；下方给出理由——吃子步报「吃后双方子数 你 {0} 比 电脑 {1}，吃光对方就获胜」；走步报「往后看 {0} 层……走完你还剩 {1} 子、电脑还剩 {2} 子」，数值均可由日志/盘面复算。
- **计分**：胜 100 / 和 40 / 负 20，每用一次提示 −5，最低 20。

## 二、引擎实现（`entry/src/main/ets/games/GSurakarta.ets`，纯原创原生 ArkTS）

- **环道模型**：`SK_LOOPS[8]`（每个角 × k=1,2）记录 `a`（切点 A 点号）/`b`（切点 B）/`veA`,`veB`（角速度 +1 时在切点的运动方向：0=N 1=E 2=S 3=W）；`SK_PORT_LOOP[36]`/`SK_PORT_SIDE[36]` 给出 16 个切点所属环道与端口侧。
- **吃子路径搜索**：`skCapturesFrom(board, who, start)` 用**位掩码访问表** `lineMask[9]`（288 个 `(dot,dir,used)` 状态，1 个 number 存 32 位）与 `loopMask`（32 个 `(loop,side,ω)` 状态）做确定性的可达性搜索（每枚棋子仅分配 1 个 9 元素数组，无布尔数组逐项初始化）：
  - `skLine(ctx, dot, d, used)`：沿直线方向 `d` 逐点滑行；遇己子停、遇敌子仅当 `used=true` 才记为吃子落点；经过空切点时若方向与该切点环道切线方向一致（`d === veA/veB` 或反向）则进入 `skLoopArrive(..., ω=±1)`；空切点处**同时**保留继续直行分支。
  - `skLoopArrive(ctx, li, side, ω)`：沿环道以角速度 `ω` 到达切点 `side`；计算该点切向速度 `vel`；若该点是空切点，**同时**分支：a) 按 `vel` 切出接回该点所在直线 `skLine(dot, vel, true)`；b) 继续沿环道绕向另一切点；遇己子阻挡，遇敌子记吃子。
  - 起点：从起点沿 4 个直线方向以 `used=false` 出发；若起点本身是切点，再以 `ω=+1/-1` 直接从环道出发。滑动途中 `skVal` 把起点视为空点（离开后即为空点，允许回绕经过）。
- **合法走法**：`skAllMoves` = 全部吃子走法（按起点、落点升序，排在前面利于 αβ 排序）+ 全部普通走法（`skStepsFrom`，8 邻域空点）。
- **AI / 提示**：
  - `skEvalLeaf`（叶子静态评估，**不生成任何走法**）：子力差×100 + 位置分差×2（内两行两列每项 +2；盘心 4 点各 +4）；`skStaticEval`（一步评估，仅 `skEasyPick` 用）：在上式基础上 + 当前可吃子数×36。
  - `skNegamax`：负极大值 αβ；终局：对方 0 子 → `+MATE+depth`；`depth<=0` → `skEvalLeaf`（前沿层不再调用 `skAllMoves`）；`depth>0` 时己方无合法走法（无子可动）→ `-(MATE+depth)`；每 128 个节点检查一次限时，超时置 `aborted`。
  - `skIterDeep`：根节点迭代加深（最佳步优先排序），超时丢弃未完成层；`skEasyPick`：1 层静态评估按分值降序前三随机；`skChooseAi`：难度 0/1/2 → easy / 2 层 800ms / 4 层 1500ms；`skHint`：玩家视角 2–3 层 700ms。全部只从 `skAllMoves` 的合法走法里选，不读任何隐藏信息。
- **界面**：Canvas 312×312（`SK_W=312, SK_M=74, SK_S=34`）：圆角底板（皮肤 `altBg`）、外环蓝/内环粉（深色底自动换亮色）、6×6 棋盘线与 36 个交叉点、选中圈（绿）、可走一步落点（天蓝圈）、可吃子落点（玫红圈）、提示圈（起点青圈、走步落点绿圈 / 吃子落点玫红圈）、棋子（你 = 琥珀金环碟、电脑 = 靛蓝环碟）。标题行含 `gico_surakarta.png` 24vp 小图标；标语、三枚胶囊（你 N 子 / 电脑 N 子 / 提示 N/M）、状态（你的回合 / 电脑思考中… / 对局结束）、消息区、理由区、提示 / 重开按钮；`maxWidth: 420` 居中、`Scroll` 自适应手机/折叠屏；整页接入 `GameHost.skinPageOn()` 六套皮肤 + 深/浅色。
- **日志**：`SURA_START diff= hints= turn=me`、`SURA_MOVE who=me kind=step|capture from= to= my= ai= noCap=`、`SURA_AI kind= depth= nodes= ms= value= my= ai= noCap=`、`SURA_HINT kind= depth= nodes= ms= hintsLeft= why= score=`、`SURA_END outcome=win|draw|lose reason=last|more|stuck_ai|stuck_me|repeat|equal50 score= my= ai= hintsUsed= moves= noCap=`、`SURAKARTATEST PASS|FAIL t1..t10 ms= nodes= hintDepth= hardDepth=`。
- **自测 `SURAKARTATEST`（10 项，纯函数，aboutToAppear 后 80ms 运行，不改存档）**：
  - t1 环道几何：8 条环、16 切点、8 条环的 A/B 与 veA/veB 精确值、`SK_PORT_LOOP/SIDE` 抽查；
  - t2 初始局面：各 12 子；玩家 16 步全为 row4→row3；0 吃子；电脑同样 16 步；
  - t3 双环 bobsleigh：r2c1 北上 → 左上内环 → 第 2 行 → 右上内环 → c4 南下吃 r2c4（路径两次经过 r1c4）；只堵 (r1,c3) 时下路仍可吃；上下两路都堵则无吃子；落子后盘面正确；
  - t4 外环 bobsleigh：r2c2 → 左上外环 → 第 3 行 → 右上外环 → c3 南下吃 r3c3；
  - t5 不可越子：r2c1 对 r1c5（切点）与 r2c4 两枚敌子 → 恰可吃 {11,16}；
  - t6 切点出发绕环一周回原点再沿直线吃子：A=(r0,c1) → 吃 (r2,c1)；
  - t7 普通走法 8 邻域；稀疏盘 0 吃子；放一枚相邻敌子后 7 个空步（不含该格）且有 1 个绕环吃子；
  - t8 无子可动：把玩家一子堵在角上 → `skAllMoves(ME)` 为空而 AI 有步；
  - t9 AI 三档 + 提示冒烟：四者输出均为合法走法、节点数 >0、普通深度=2、困难迭代至少 1 层；
  - t10 计分与无吃子终局比较方向。
- **Python 亲本校验**（`out/verify/rc775/sk_ref.py`、`sk_ai.py`）：移植前先用 Python 原型跑通同一套几何与路径搜索——初始 16 步 0 吃子；t3–t7 同值；200 个随机局面 180° 旋转对称 100%；自对弈 6 局（d2 vs d1+噪声）29–63 半回合结束（4 胜 2 次三次重复和）。ArkTS 自测与 Python 原型逐项一致。

## 三、32 语全量本地化

- **翻译组织**：6 路并行子代理（`trans-a` ja/ko/zh-Hant、`trans-b` fr/de/es/pt/it/nl、`trans-c` ru/uk/el/pl/cs、`trans-d` ar/fa/ur/he/hi/mr、`trans-e` tr/id/ms/fil/vi、`trans-f` sv/da/nb/fi/ro），以 `out/i18n_rc775/source_pack.json`（中文原文 + 英文基准）为唯一来源，各自只写 `out/i18n_rc775/group_A..F.json`；主代理用 `rc775_i18n_merge.cjs` 机器校验后 `rc775_i18n_apply.cjs` 合入源码。
- **新增内容**：
  - `core/I18n.ets`：`GAME_NAME["surakarta"]`、`GAME_TAGLINE["surakarta"]` 各 **31 语**（en + zh-Hant + 29 译语；zh 走 registry 原文 / toTrad）；
  - `core/GameI18n.ets`：**26 行新 DICT**（另 1 键「你的回合」沿用既有行；27 个界面键全部 31 语列）= 3 胶囊 + 2 状态 + 18 条消息 + 2 条 why + 标题/标语；DICT 行数 7180→7203（`check_dict_langs` 口径）/行首 `"` 计 7206；
  - `core/GameHowTo.ets`：`'surakarta'` 四段规则（棋盘与棋子 / 回合与走法 / 胜负和棋计分 / 技巧）× **31 语**（zh、en + 29 译语；zh-Hant 由 `toTrad` 惯例不设列），共 124 段、107,030 字符；HOW_TO 由 437 块增至 **438 块**；
  - 界面代码内 31 个中文字符串字面量全部在 DICT 命中（含 `this.msgKey = '…'` 直接赋值再由 `TG(this.msgKey)` 渲染的 18 条）。
- **校验**（全部通过）：`check_dict_langs` PASS（7203 行全部 31 语）；`check_i18n_placeholders` PASS（keys=7206，占位符 0 不一致）；`check_i18n_coverage` PASS（games=438、howto12min3=438、name15=438、tag15=438）；`check_i18n_orphans` PASS；`check_i18n_language_hygiene` PASS（737K+ 值检查 0 违规）；`check_i18n_titles_hygiene` PASS；`check_cjk_leftovers` PASS（38,565 条 0 违规）；`check_name_langs` PASS（438 款均 ≥29 语）；`工具/check_howto.py` PASS（438/438 100%）；`check_howto_strings` games=438、arrays_over5=0；`check_game_icons` PASS（438 款 / 438 图标 / 438 case / 256×256 规格 73 张含本图 / 重复哈希 0）；`check_name_poison` PASS。机器校验脚本额外核对：30 译语每语 27 键、键集合与 zh 原文逐字一致、占位符集合一致、howto 恰 4 段、非 ja/zh-Hant 无汉字假名、zh-Hant 无常见简体字、ru/uk/el/ar/fa/ur/he/hi/mr/ko/ja 均含本土文字、RTL 译文无不可见方向控制符。

## 四、原创图标（豆包 CLI 2.40.2 生图 → 目视复核 → 256 RGBA）

- 生成：`out/art_rc775_icon/`（单任务 `surakarta_icon`，22:07:24 启动，约 2 分钟完成）；提示词要求 1024×1024 满幅原创插画图标：深靛蓝—墨青水彩背景、俯视微倾斜的 6×6 圆点棋盘与四角两两同心的青蓝 / 琥珀金环道、立体琥珀金与靛蓝紫圆形棋子、一枚金棋沿角环道划出弧形吃子光轨、金色星光与纸纹；禁止文字/字母/数字/印章/签名/logo/水印/边框/人物/动物/IP/品牌。
- 目视复核：`out/art_rc775_icon/jobs/surakarta_icon/surakarta_icon.png`（1024×1024，**2,065,987 B**，SHA-256 `d8cefc87c08146754f52fd606aea07e7bf7e28e18aeebf2fbea969b37ceb0d29`）——6×6 交叉点棋盘 + 四角双层同心环道清楚可辨，琥珀金与靛蓝紫棋子带高光，弧形光轨从金棋绕向右上角环道滑向靛蓝棋；画面无任何可见文字、字母、数字、水印、logo、边框或第三方 IP 形象，切题且与合集内手绘水彩图标风格统一。
- 入包：圆角蒙版（r=224/1024）→ LANCZOS 缩至 **256×256 RGBA** → `entry/src/main/resources/base/media/gico_surakarta.png` **164,551 B**，SHA-256 `06b3e84e8a80c530777aec6c0aa67a77166700d5556b6cd9629ca81d17ca0bfe`（四角 alpha=0，中心不透明）；源图 + `PROVENANCE.json`（count=2，逐文件 bytes/SHA/来源/复核结论）归档 `assets/rc775_surakarta/`。
- 图标底色表：`core/IconTint.ets` 由同口径环形采样得 `case 'surakarta': return '#34414C';`，case 数 437→**438**（`out/icon_tint_gen.py` 同一算法）。

## 五、接线清单（除新文件外均为最小增量）

| 文件 | 变更 |
|---|---|
| `entry/src/main/ets/games/GSurakarta.ets` | **新增**（规则引擎 + AI + 提示 + 自测 + Canvas 界面 + 日志） |
| `entry/src/main/ets/core/GameRegistry.ets` | +1 条 `surakarta`（BOARD，`Palette.teal`，icon 🌀 兜底 emoji，baseXp 20，tags 11 个，enName/enTagline）→ 438 条 / BOARD 46 |
| `entry/src/main/ets/core/GameIcons.ets` | +`case 'surakarta': return $r('app.media.gico_surakarta');` → 438 case |
| `entry/src/main/ets/core/IconTint.ets` | +`case 'surakarta': return '#34414C';` → 438 case（注释 437→438 款） |
| `entry/src/main/ets/pages/GameHost.ets` | `skinPageOn()` +`\|\| this.gameId === 'surakarta'`；import `GSurakarta`；+渲染分支（与 GBaghChal 同参） |
| `entry/src/main/ets/core/I18n.ets` | +2 行（GAME_NAME / GAME_TAGLINE 的 `surakarta`，各 31 语） |
| `entry/src/main/ets/core/GameI18n.ets` | +26 行新 DICT（各 31 语；另 1 键「你的回合」沿用既有行） |
| `entry/src/main/ets/core/GameHowTo.ets` | +`'surakarta'` 四段 ×31 语（107,030 字符） |
| `resources/base/media/gico_surakarta.png`、`assets/rc775_surakarta/` | 新图标 + 源图 + PROVENANCE |
| `tools/selfcheck_ai_guardrails.py` | 游戏数 437→438（16 处）、DICT 行数 7180→7206（21 处文本/断言）；**新增 RC775 新游戏护栏检查**（图标字节/SHA+PROVENANCE、registry 438/BOARD 46、GameIcons/IconTint/GameHost 接线、引擎关键函数与难度参数、GAME_NAME/TAGLINE 31 语、26 行新 DICT ×31 语、HowTo 31 语 ×4 段共 124 段、438 块）→ **`RC775_GUARDRAIL_SELFCHECK PASS 116/116`** |

> 追加说明：**LAN 联机**未把 `surakarta` 加入 `LanLobby.LAN_GAMES`（白名单维持 55 款，局域网双人对局留待后续轮次）；**风格包**未接入（竖切片仍是虎羊棋 / 打地鼠 / 记忆翻牌等既有 5 款宿主）；**成就**沿用全局成就体系（首局 / 首次通关 / 完美主义 / 游戏徽章 437→438 款×4 档自动计入新游戏，无需单独硬编码）。

## 六、构建与最终包（三次尝试，只留最终包）

- 起点 HEAD `5c8c66d7e708`（RC772 补记二，纯文档，HAP=RC774）。改动含巨大的 `I18n.ets` / `GameI18n.ets` / `GameHowTo.ets`，每次均为全量 CompileArkTS。
- **attempt1（22:10:04 → 22:39:12）失败**：`BUILD FAILED in 28 min 57 s 897 ms` —— `GameI18n.ets:8198:3 An object literal cannot have multiple properties with the same name`：新增 27 个键中「你的回合」与既有 DICT 行重名。修复：删除新增重复行、沿用既有 31 语行（自检/门禁口径：26 行新 DICT、行首 `"` 计 7206、`check_dict_langs` 7203 行）；失败日志 `out/build775_fail_dup.log`。
- **attempt2（22:41:08 → 22:53:25）构建成功但被取代**：`BUILD SUCCESSFUL in 12 min 12 s 25 ms`（CompileArkTS 11m29s626ms），HAP 1,041,225,070 B / SHA-256 `a5f837d2…`；瘦身副本 979,196,647 B 装到 onemore_fold 实测暴露两处需改进（不是崩溃）：① `SURAKARTATEST` t1 期望值笔误两处（l5.b 写 30 应 18、l7.b 写 35 应 23、`SK_PORT_SIDE[24]` 写 0 应 1、`SK_PORT_LOOP[35]` 应 23）——其余 t2–t10 全部 true；② 普通档 AI 在慢速模拟器 800ms 内只完成 1 层（`SURA_AI depth=1 nodes=128 ms=1106`：叶子层仍为每个子节点生成全部走法）。
- **引擎优化**（attempt3 前）：`SkCapCtx` 的 `lineSeen:boolean[288]+loopSeen:boolean[32]` → 位掩码 `lineMask:number[9]+loopMask:number`；`skNegamax` 的 `depth<=0` 改为直接 `skEvalLeaf`（不再生成走法；对方 0 子仍先判 `+MATE+depth`）。迭代加深限时与难度参数不变（普通 2 层 800ms、困难 4 层 1500ms、提示 2/3 层 700ms）。
- **attempt3（23:11:35 → 23:33:46）最终**：`BUILD SUCCESSFUL in 22 min 5 s 657 ms`（CompileArkTS 21 min 16 s 472 ms、PackageHap 12 s 942 ms、PackingCheck 183 ms、SignHap 17 s 779 ms；期间模拟器占用内存导致较慢，0 错误、WARN 仅既有风格/弃用提示）。release 与 entry 构建产物同 SHA。
- **最终包**：`release/onemore-2.1.0-rc775-debug-signed.hap` **1,041,224,246 B（992.99 MiB）**，SHA-256 `8a5c8cc1822c444f331878a9b6d4597bbf1cef6f9af5ee64bac7bf2bbfe56d98`；较 RC774 **+551,932 B**；zip 901 条目，含 `ets/modules.abc` 54,238,720 B、`resources/base/media/gico_surakarta.png` 164,551 B。
- **瘦身验证副本** `out/rc775_slim_verify.hap` **884,388,548 B**（仅用于本次真机验证、不是交付件）：在最终包基础上移除 33 个文件共 156,384,617 B —— `ets/sourceMaps.map`（20.3MB）+ 3 个可选环境音 `ambient_calm/night/focus.wav`（41.2MB）+ 29 张非 zh/en 的深色语言文化背景 `bg_lang_*_dark.png`（约 95MB；保留全部 32 语浅色文化背景与 zh/en/zh-Hant 深色背景）。原因：/data 可用 4.73GB，安装器需求约 5×HAP，979MB 的「只去 sourceMaps+环境音」副本差约 44MB 装不上（`code:9568288 insufficient disk memory`），额外剥离后 5×=4.42GB < 4.73GB 安装成功。**完整 1.04GB 最终包本身未在设备安装**。
- `python tools/selfcheck_ai_guardrails.py` → **`RC775_GUARDRAIL_SELFCHECK PASS 116/116`**（含新增 RC775 护栏；RC755–RC762 旧的 437 游戏 / 7180 DICT 行断言同步到 438 / 7206）；`python tools/check_all.py` → **`GATES PASS 51/51`**（docs 同步后复跑）。
- **attempt2 的 HAP 未单独留档**（同路径被 attempt3 覆盖）：大小 1,041,225,070 B / SHA-256 `a5f837d22f0d8048bb0ec21b2a02fc41d438267ff4c90a65b85efab8a534ce2d`；其真机预览（zh 初始/选中/走子/提示/ar/深色）仅用于提前发现 UI 问题，最终证据全部在 attempt3 上重拍。
## 七、真机验证（onemore_fold，2244×2496 折叠屏，RAM 3072）

- **设备/版本**：onemore_fold（折叠屏 2224×2496，RAM 3072，HarmonyOS 模拟器）安装**验证瘦身副本** `out/rc775_slim_verify.hap` 884,388,548 B（最终包去掉 33 个文件共 156,384,617 B：`ets/sourceMaps.map`、3 个可选环境音 wav、29 张非 zh/en 的深色语言文化背景 `bg_lang_*_dark.png`；**代码 / i18n / HowTo / `gico_surakarta.png` / 32 语浅色文化背景 / zh·en·zh-Hant 深色背景与最终包逐字节一致**）；`hdc install` 27 秒成功（全新安装）。应用冷启动直接进入 `--ps gameId surakarta` 的游戏页。
- **内置自测（aboutToAppear 后 80ms 自动运行，hilog）**：`SURAKARTATEST PASS t1=true t2=true t3=true t4=true t5=true t6=true t7=true t8=true t9=true t10=true ms=595 nodes=6166 hintDepth=2 hardDepth=3`（普通档上下文；困难路径在自测 500ms 限时内完成 3 层，实测对局中完成 4 层）。
- **真机实拍（`out/verify/rc775/`，全部目视通过）**：

| 文件 | 字节 | 场景 / 观察 |
|---|---|---|
| `zh_initial.png` | 449,795 | zh 浅色初始：顶栏「苏拉卡尔塔棋 / 普通」，正文标题 + `gico_surakarta` 24vp 小图标、紫色标语「绕角环滑行，吃光对手十二子！」、三胶囊「你 12 子 / 电脑 12 子 / 提示 2/2」、状态「你的回合」、Canvas 棋盘（外环蓝 / 内环粉、6×6 点阵、靛蓝电脑两行、琥珀你两行）、消息「点自己的棋子，再点高亮处。」、按钮「提示 / 重开」；dumpLayout 9/9 期望串精确命中。 |
| `zh_selected.png` | 471,617 | 点 (r4,c2) 选中：绿圈选中、三个空邻点 (r3,c1/c2/c3) 天蓝圈、消息「已选中，点高亮位置走一步或吃子。」、提示仍 2/2。 |
| `zh_after_ai.png` | 451,861 | 点 (r3,c2) 落子：`SURA_MOVE who=me kind=step from=26 to=20`；约 0.4s 后 `SURA_AI kind=step from=7 to=14 depth=2 nodes=148 ms=8 value=-2`（普通档 2 层 8ms）；消息「电脑走了一步。」、状态「你的回合」。 |
| `zh_hint.png` | 493,424 | 点提示（胶囊降为 1/2）：`SURA_HINT kind=step from=28 to=21 depth=2 nodes=126 ms=33 value=-2 hintsLeft=1 score=95`；**青圈**在 (r4,c2) 起点、**绿圈**在 (r3,c3) 落点；消息「提示：把这颗棋子走到绿圈处。」+ 理由「为什么：往后看 2 层，这步胜势最稳；走完你还剩 12 子、电脑还剩 12 子。」（完整显示无截断）。 |
| `zh_probe_sel.png` | 476,362 | 后续局面选中 (r5,c2)：绿圈选中；天蓝圈 (r4,c2) 表示一步空位；**玫红圈标出远处 (r2,c2) 的敌子**（绕环可吃的高亮）。 |
| `zh_capture_me.png` | 456,556 | 点 (r2,c2) 后：`SURA_MOVE who=me kind=capture from=32 to=14 my=12 ai=11 noCap=0`（你绕环吃 1 子）→ 0.4s 后 `SURA_AI kind=capture from=2 to=14 depth=2 nodes=92 ms=12 value=-102 my=11 ai=11 noCap=0`（电脑立即绕环吃回）；胶囊「你 11 子 / 电脑 11 子」、消息「电脑绕环吃掉了你的 1 子。」；盘面 (r5,c2)/(r0,c2) 已空、(r2,c2) 为电脑子（你吃与电脑反吃均真实落盘）。 |
| `ar_initial.png` | 469,799 | `--ps lang ar --ps theme light`：整页 RTL 镜像（标题/返回按钮在右、胶囊顺序反转），阿拉伯文标题「سوراكارتا」/ 标语 / 三胶囊 / 状态 / 消息 / 按钮全部原生文字；棋盘与点触坐标不镜像（不歪不裁）；9/9 命中。 |
| `ar_hint.png` | 509,446 | ar 下点提示：「تلميحات 1/2」+ 消息「تلميح: حرّك هذه القطعة إلى الحلقة الخضراء.」+ 理由「السبب: بالنظر 2 طبقات إلى الأمام، هذه الحركة هي الأقوى للفوز؛ بعدها يبقى لك 12 قطعة وللكمبيوتر 12.」（数字 2/12/12 保留、RTL 排版正常、无截断）。 |
| `zh_dark.png` | 443,040 | `--ps theme dark`：深蓝底、外环/内环自动换亮色（浅蓝 / 粉）、琥珀金与浅紫棋子、白描边胶囊与按钮；文字与标语（#C4B5FD）对比清晰；9/9 命中。 |

- **难度三档真机日志**（`difficulty_log.txt`；同一 zh 浅色，仅改 `--ps diff`；人走 26→20 后读取 `SURA_AI`）：
  - 简单 `diff=0`：`hints=3` → `SURA_AI kind=step from=10 to=15 depth=1 nodes=16 ms=11 value=2`；
  - 普通 `diff=1`：`hints=2` → `SURA_AI kind=step from=7 to=14 depth=2 nodes=148 ms=8 value=-2`；
  - 困难 `diff=2`：`hints=1` → `SURA_AI kind=step from=8 to=15 depth=4 nodes=4505 ms=313 value=-2`（迭代加深在 1500ms 限时内完成 4 层）。
  三档 only 从 `skAllMoves` 的合法走法里选；设备自动对弈的 `SURA_MOVE/SURA_AI` from→to 与 Python 参考引擎/本地镜像一致；参考引擎 200 个随机盘面 180° 旋转对称 100%。
- **32 语真机矩阵**（`results.json`、`progress.log`、`rc775_lang_matrix.cjs`）：每语冷启动 `aa start … --ps lang <code> --ps theme light --ps gameId surakarta` → 12.5s → `uitest dumpLayout` 精确匹配 9 条本地化串（标题、标语、你 12 子、电脑 12 子、提示 2/2、状态、初始消息、提示按钮、重开按钮）→ **32 语 × 9 = 288/288 格命中，32/32 语言 `allOk=true`**（zh、zh-Hant、en、ja、ko、fr、de、es、pt、it、nl、ru、uk、el、pl、cs、ar、fa、ur、he、hi、mr、tr、id、ms、fil、vi、sv、da、nb、fi、ro；单语 16–19 秒，未命中重试一次的逻辑未触发）；zh-Hant 标题为「蘇拉卡爾塔棋」（DICT 显式繁体列，非简体回退）。
- **真机未覆盖的边界**：矩阵只测浅色初始态 9 串（深色仅实拍 zh，ar 额外实拍提示 why 两条之一）；`为什么` 两条 why、选中/可吃/提示圈、全部 18 条消息与结束态由自测 + zh/ar 实拍 + 代码路径保证，未逐语逐态实拍；`--ps diff` 每档只走 1 手；首页分类计数/搜索/收藏未另拍（由门禁与自检核对 438 款 / BOARD 46）；模拟器为 x86 翻译环境，真机性能未测（困难档 4 层 4505 节点 313ms 为模拟器实测）。模拟器已停、验证副本已删。


## 八、遗留

- **完整 1.04GB RC775 最终包本身未在设备安装**：5.7GB `/data` 模拟器的安装器门槛约 5×HAP；本轮实际安装的是 884,388,548 B 验证瘦身副本（额外剥离 29 张非 zh/en 深色语言文化背景 + sourceMaps + 3 个可选环境音 共 33 文件 156,384,617 B；代码/i18n/HowTo/图标/全部浅色背景与最终包一致）。需真机或 `/data` 可用 ≥5.2GB 的设备补装；或后续构建把 `ets/sourceMaps.map` 从 debug 包默认排除（仅省 ~20MB，仍不足以让 5.7GB 模拟器过 5× 门槛）。
- 32 语矩阵只覆盖浅色初始态 9 条串（288/288 命中）；深色只实拍 zh、ar 只额外实拍提示；why 两条、选中/吃子/提示圈、18 条消息、结束态与和棋分支未逐语逐态实拍，仍以 `SURAKARTATEST` 10 项 + zh/ar 实拍 + Python 原型逐项对照为据。
- 32 语翻译由 6 路并行子代理产出并经机器校验（键集合/占位符/文字系统/无汉字假名残留/31 语列齐全），**建议上线前做母语审校**（尤其 why 句的格变化与各语「环道/圈」术语一致性；既有键「你的回合」沿用旧译文）。
- `surakarta` 未加入 `LanLobby.LAN_GAMES`（局域网白名单维持 55 款，双人联机/观战/喊话等留待后续轮次）；未接风格包（仅展示层，竖切片宿主仍为既有 5 款）；成就走全局体系（游戏徽章 437→438 款 ×4 档自动计入）。
- 真机（非模拟器）性能未测；`SURAKARTATEST` 自测在每次进入页面时运行（约 0.6s，仅纯函数 + 限时搜索，不改存档）；`--ps diff`、`--ps lang` 等调试参数沿用既有机制。
- **磁盘：C 15.33 GB / D 12.57 GB 可用，均低于 20 GB 报告线（D 本轮构建/解包/证据后从 13.56 GB 降至 12.57 GB，需关注）**。
- 其它既有遗留不变：真实 GRAVITY 方向实机未确认；游戏内语义符号 emoji 保留；皮肤 / 风格包 / 端侧 AI / 周期任务 / 新游戏扩容等大方向继续按轮推进。

