# RC801：新游戏 #454 彩塔棋 Kamisado —— 8×8 八色拉丁方棋盘 · 每方 8 塔（每色一座）· 强制颜色 · 只能向前/斜前直线滑动 · 到对方底线胜 · 被强制塔无路可走负 · 三档 AI · 32 语，453 款 / BOARD 54

> 2026-12-31 第 89 轮｜**最终包 `release/onemore-2.1.0-rc801-debug-signed.hap` 1,048,460,467 B（999.89 MiB，较 RC800 +403,589 B）/ SHA-256 `864d32b592be68fa7c159b506f67f9acdd98d6cd623fcbb8ae2f29da951af7bd`**；最终构建（#3）`BUILD SUCCESSFUL in 22 min 14 s 508 ms`（CompileArkTS 21 min 9 s 384 ms；PackageHap 15 s 692 ms；SignHap 26 s 123 ms）；**453 款 / BOARD 54 / 32 语 / 100 成就 / 51 门禁**；`RC801_GUARDRAIL_SELFCHECK PASS 140/140`；真机 32 语浅色 32/32 + 深色 32/32。**

## 一、规则定稿（彩塔棋 Kamisado，本应用明确边界）

- **棋盘**：8×8，cell = row×8 + col（row 0 顶、row 7 底）；格子颜色 `color(row,col) = (row+col) % 8`，色序 0 棕 1 绿 2 红 3 黄 4 粉 5 紫 6 蓝 7 橙——拉丁方，每行每列 8 色各出现一次。
- **塔**：双方各 8 座、每色一座。玩家=金顶塔（owner 0）初始在 row 7 各列（塔 id 0..7，塔色 (7+col)%8，颜色 c 的玩家塔 id=(c+1)%8）；电脑=黑顶塔（owner 1）初始在 row 0 各列（塔 id 8..15，塔色 col%8，颜色 c 的电脑塔 id=8+c）。塔色为固定身份，不随位置改变。
- **先手（官方规则黑塔先手）**：**电脑先行**（turn=1，forced=-1 自由），第一手可任选己方塔；此后每次必须移动与对手上一步**落点格颜色**相同的那座己方塔（forced=0..7）。
- **移动**：玩家塔向前（row 减 1）方向 `{(-1,-1),(-1,0),(-1,1)}`，电脑塔向前（row 加 1）`{(1,-1),(1,0),(1,1)}`；沿直线移动任意格，经过格必须为空，不能穿过或停在别的塔上；每个空格均为合法落点。
- **胜负**：到达对方底线（玩家到 row 0 / 电脑到 row 7）立即获胜（reason=goal）；否则翻转回合、`forced=落点色`，若新行动方被强制颜色的那座塔没有任何合法移动 → 该方立即判负（reason=blocked，即使其余 7 塔能走）；goal 优先于 blocked。
- **无和棋**：势能 Φ=Σ玩家(7−row)+Σ电脑(row) 每步严格增加 ≥1、上界 97（原型断言）→ 必然终止（少于 112 步）。
- **计分**：提示 3/2/1 次（每用 −5 分）；撤销为逐手快照（每撤销一步 −10 分）；胜 = `max(20, 100 − 5×提示 − 10×撤销)`，负 = 20。

## 二、引擎 `GKamisado.ets`（550 行，纯逻辑 + AI + UI + 自测）

- **纯逻辑**：`kamRow/kamCol/kamColorOfCell/kamTowerColor/kamOwner/kamTowerOfColor/kamOcc/kamInitial/kamCopy/kamLegalMoves/kamApply`；`interface KamMove { id, from, to }`；`KamState { pos[16], turn, forced, winner(-1/0/1), reason(0/1 goal/2 blocked), moves }`。
- **自测 t1..t8（轻量纯逻辑，不整局模拟；`kamPlayAiGame` 仅供离线镜像）**：t1 颜色拉丁方/塔色/塔反查/归属；t2 初始局面（`turn===1`、`forced===-1`、pos[0]=56、pos[8]=0、pos[15]=7、初始自由着法 **102** 个、`m2[0]={id:8,from:0,to:8}`、塔色=初始格色）；t3 强制色只允许该色塔（turn=0 forced=2 → 玩家红塔 id 3 在 59 共 13 步，首步 `59→50`，不含被占的 3）；t4 直线滑动/不越子（塔移至 35 后 9 步：26,17,8,27,19,11,28,21,14）；t5 落点色成为强制色（电脑 id8 `0→9` 落点色 2，turn=0 forced=2，moves=1，pos[0]=56/pos[7]=63 不变）；t6 到达底线立即胜（玩家 10→2 goal、电脑 51→59 goal）；t7 被强制塔无路可走判负（电脑 27→35 落点色 7，玩家色 7 塔在 12 被 3/4/5 围死 → winner=1 reason=2）；t8 三档 AI 合法/确定 + 普通与困难找到立即达线胜着（st8 电脑 id8 在 48 → 56，winner=1 reason=1）。**t5 曾写错断言 `ns5.pos[0]===0`（实为 56），被真机 KAMTEST 捕获后修正。**
- **AI**：`kamEval(pos,whoMax)`（行动方视角：`(p0−p1)×10 + (best0−best1)×26`，有塔距底线 1 步 ±40）、`kamHasGoalMove`（对手下一步能否达线）、`kamGreedyScore`（普通档：1 步贪心 + 对手下一步达线 −(WIN−600)）、`kamSortMoves`（按前进深度排序）、`kamSearch`（alpha-beta，节点上限 `KAM_NODE_CAP=12000`）、`kamAiMove(st,diff,salt)`：diff≤0 简单随机；diff=1 普通贪心；diff=2 困难 alpha-beta 深度 5（根 + 4 层）；`kamHint(st,diff)`（diff≤0→普通，否则按当前难度）；`kamHintsOf(diff)`=3/2/1。
- **JS 镜像调参**（`out/verify/rc801/kam_logic.js`、`kam_probe.cjs` 等）：hard(depth 5) 先手 vs 普通后手 **40:0**（其中 blocked=40）；普通先手 vs hard 后手 **0:40**；hard 先手 vs 简单后手 40:0；hard vs hard 先手 30:0（深度 3/4 同为先手 30:0）；简单先手 vs 普通后手 2:98；普通先手 vs 简单后手 95:5；普通 vs 普通 后手 100:0（浅层贪心下后手优势明显——试做 normal=2 层 minimax 仍 后手 60:0，判定为结构性的浅层后手优势，未改）。node 单局 hard 对 hard ≈ 11ms（整局双方各自多步）。
- **UI**：`@State pos/turnV/forcedV/winnerV/over/sel/dests/hintFrom/hintTo/hintsLeft/hintsUsed/undos/undoCount/movesDone/msg/showHelp/tickN`；8×8 棋盘 336×336vp：64 个 `Button('').type(ButtonType.Normal)` 42×42 方形格按格色填充，`border` 普通 1px `#33000000`、高亮（选中塔所在格 / 可落点 / 提示落点）4px `#00E5FF`；16 座塔为叠在上层的 32vp 圆（填充塔色，`stroke` 玩家金 `#F59E0B` / 电脑黑 `#111827` 4px，中心点玩家白 / 电脑 `#0B1220` 7vp，`hitTestBehavior(HitTestMode.None)` 透传点击）；棋盘 Stack `borderRadius(10).clip(true).direction(Direction.Ltr)`（RTL 钉 Ltr）。工具行 提示(n)/撤销/重开/怎么玩▾；终局蓝色「重开」；规则长文在 `showHelp` 展开；所有颜色为 6 位不透明或 `#AARRGGBB`（吸取 RC800 教训，无末尾 alpha）。
- **文案接入**：游戏内标题/标语 `TG('彩塔棋')`、`TG('彩色棋盘上，让你的塔抢先走到对面底线！')`；状态 `TG('轮到你：任选一座塔')` / `TG('轮到你：移动{0}塔')` / `TG('电脑思考中…')`；消息 `TG('请点击你想移动的塔。')`、`TG('请移动{0}塔。')`、`TG('这枚塔现在不能移动。')`、`TG('这里不能落脚。')`、`TG('请点击高亮的落点。')`、`TG('走了一步。')`；胜负 `TG('你的塔到达了对面底线，赢了！')`、`TG('电脑的塔到达了对面底线。')`、`TG('电脑被强制走{0}塔，却无路可走，你赢了！')`、`TG('你被强制走{0}塔，却无路可走，输了。')`；`TG('已到终局，点击「重开」再来一局。')`；提示 `TG('建议：把{0}塔走到高亮格。')`；计数 `TG('彩塔棋·步数 {0}')`；颜色名 `TG(KAM_CNAME[c])` 使用内部键 `彩塔棋·棕/绿/红/黄/粉/紫/蓝/橙`（来自本轮 30 语译文，避免复用旧行的大写/独立词形）。
- **日志**：`KAM_START diff= hints= starter=ai`、`KAM_MOVE who=you|ai from= to= color= turn= forced=`、`KAM_HINT from= to= tower= hintsLeft=`、`KAM_UNDO undos= left=`、`KAM_END winner=you|ai reason=goal|blocked moves= hints= undos=`、`KAMTEST self=PASS|FAIL t1=…t8=… ms=`。

## 三、独立原型 `kam_ref.cjs`（子代理交付，零第三方依赖，143 KB）

- **86/86 断言 PASS**（棋盘颜色 8、塔映射 4、初始/自由着法 10、强制颜色 6、滑动/阻挡/边界 12、落点色→forced 4、goal 9、blocked 9、势能/终止 10、边界/不可变性/校验器 14）；报告 `kam_ref_report.{json,md}` 含 13 条规格边界建议。
- 确认 **初始自由着法 102 不是 112**（直 48 + 左下 27 + 右下 27，逐塔 [12,13,…12]，因 row7 被玩家塔占满，电脑首手最远只到 row6，首手不可能 goal/blocked）；goal 优先于 blocked；blocked 只查 forced 色那一座塔；势能上界可收紧 97 步。
- 1000 局随机自对弈：owner0 471 / owner1（先手）529；goal 912 / blocked 88；平均 12.019 步（中位 11、p95 21、min 2、max 31）；validateState 13,019 次 0 违规；distinctLines 994；traceHash `8e261386…`。
- 600 局 AI 统计（其参考实现）：normal vs easy 592:8（先手 299/300、后手 293/300）；hard vs normal 各方向 300 局为先手 300/300、后手 0/300（确定性无 rng，非等强统计）；hard 搜索节点 avg 62.86/步 max 320。确定性内容哈希 `eb0fd037…`（两次重跑一致）。

## 四、图标（第 86 号图标轮，豆包原创水彩）

- `gico_kamisado.png`：134,956 B、sha256 `6ae66427e73cac3e7d864097da668e2afc7703bc0eeff130aaa2c576a84e50e0`、256×256 8-bit RGBA（IHDR/IDAT/IEND）；正俯视木框 8×8 彩色棋盘（前两行严格棕绿红黄粉紫蓝橙拉丁移位）+ 两座金顶塔 + 一座黑顶塔，羊皮纸淡彩；无文字/水印/第三方 IP。
- tint `#D1B292`；`IconTint.ets` 新增 `case 'kamisado': return '#D1B292';`（453 cases）。
- 资产 `assets/rc801_kamisado/{icon_raw_1024.png（2,767,748 B，=候选 C）, icon_src_1024.png（1,849,865 B）, PROVENANCE.json}`：round=86、rc=RC801、game=#454 彩塔棋 Kamisado；三候选 A/B/C（C 选中），verify.py 32 项 PASS；Lead read_image 目检。

## 五、多语言（30 语译文 errors=0；17 新 DICT 键 + 7 复用 + 2 名称/标语行 + 9 内部键）

- 翻译：6 路并行 tr-kam-a..f 完成 30 语，`VALIDATE errors=0`（fr/de/sv/da 各 1 条 orange 同 en 预期 warning；其余 0）；merge 首次：24 键（17 新 31 列 + 7 复用——已走 {0} 步 / 黄 / 另 5 个旧色名行）、`tagline@916 name@1395`、HowTo 31×3=93 段（entries 453）。
- **修复（构建 #3）**：① 游戏内 `TG('彩塔棋')`/`TG(标语)` 因名称与标语只在 I18n 行、缺 GameI18n DICT 行而全语种回退中文（en/ar 探针真机发现）→ 补 2 条 31 列 DICT 行（名称、标语）；② `已走 {0} 步` 旧行 en 为 `{0} steps taken`、5 个旧色名行为大写/独立词形（如 en `Yellow`）→ 新增 9 条内部键（`彩塔棋·棕/绿/红/黄/粉/紫/蓝/橙`、`彩塔棋·步数 {0}`）承载本轮译文，引擎与期望文件改读这些键。最终 DICT 实际使用 26 键（15 非色模板键 + 8 内部色名 + 1 内部步数 + 名称 + 标语）。
- `I18n.ets` `kamisado` 2 行 ×31（en Kamisado / en tagline）；`GameHowTo.ets` 31 语 ×3 段（zh：棋盘 4 层…8×8、8 塔每色一座、电脑黑顶塔先行…）。

## 六、接线与门禁

- `GameRegistry.ets` 在 `light_trails` 前插入 `kamisado`（name 彩塔棋、BOARD、icon '🟨'、Palette.violet、NORMAL、baseXp 16、enName Kamisado）→ **453 款**；分类 `{CLASSIC:65, BOARD:54, LOGIC:57, SPATIAL:81, MATH:68, MEMORY:75, WORD:53}`。`GameIcons.ets` 453 cases；`IconTint.ets` 453 cases；`GameHost.ets` import + 条件 + `GKamisado({ theme, restartToken, onFinish })`。
- selfcheck：旧计数升级（453 / 14043 / BOARD 54 / tint 453 / how ≥453 等 26 处编辑），新增 RC801 守卫块（icon 字节+sha+IHDR+PROVENANCE；注册 453/65/54/68+行串；接线 icons/tint(453)/host；51 条引擎串；26 键均 ≥31 列；i18n 2 行×31；HowTo 31 语 93 段含 453 entries），banner `RC801_GUARDRAIL_SELFCHECK`；**PASS 140/140**（多次复跑 166–392s）。`GATES PASS 51/51`。

## 七、构建：3 次（+1 次被 worker 崩溃误杀后重发；2 次真机缺陷修复，均如实记录）

| 次 | 结果 | BUILD SUCCESSFUL | CompileArkTS / PackageHap / SignHap | HAP 字节 | 说明 |
|---|---|---|---|---:|---|
| #1 | 成功 | 约 31 min 14 s（17:47:44 启动 → 18:18:58 HAP；该次 hvigor 日志被轮转，仅存整体耗时） | 未留存 | 1,048,449,794 | 真机 zh 探针：功能全通但 **KAMTEST t5=false**（断言笔误 `ns5.pos[0]===0` 应为 56）；截图发现格子 Button 默认 Capsule → 渲染为**圆形**而非方形棋盘格 |
| #2 | 成功 | 22 min 53 s 962 ms | 21m46s226 / 11s976 / 13s672 | 1,048,449,618 | 修 t5（`pos[0]===56` 且加 `pos[7]===63`）与 `Button('').type(ButtonType.Normal)` 方形格 + 棋盘 `clip(true)`；方形格目检通过、KAMTEST PASS；但 en/ar 深色探针 `missing=['tagline','counts']` → 游戏内标题/标语缺 DICT 行回退中文；`已走 {0} 步` 复用旧行译文不符 |
| **#3** | **成功（最终）** | **22 min 14 s 508 ms** | **21m09s384 / 15s692 / 26s123** | **1,048,460,467** | 补名称/标语 DICT 行 + 9 内部键、期望按真实 DICT 重生成；三探针 missing=[]、KAMTEST PASS；sha256 `864d32b592be68fa7c159b506f67f9acdd98d6cd623fcbb8ae2f29da951af7bd` |

- 事故记录：#3 首次启动于 19:07:54，19:23:18 因本会话 `run_code` Node worker 堆溢出崩溃导致其子进程树（cmd→hvigor）被一并终止（此前 poll 中 node worker 报 JavaScript heap out of memory）；确认无构建进程后于 19:23:28 重发 #3（同为 22m14s508 的这次）。教训：轮询不要长跑单一 worker，崩溃后先核进程再重发。
- 每次构建前停模拟器、`arkts_check`（GKamisado / IconTint 单文件 ok=true errors=0）与 selfcheck；构建后归档 `release/onemore-2.1.0-rc801-debug-signed.hap`、删 outputs（本次约 2.1 GB）、生成迷你包（98,608,394 B，kept 626 / dropped 290 / miniMB 94.04，验后已删）。指标 `out/verify/rc801/rc801_build_metrics.json`。

## 八、真机验收（onemore_fold 模拟器，临时 ram 1536 / 4 核 → 已恢复 3072 / 4 核）

- **冷启**：104s（#2 验证）/ 225s（最终 #3 验证），memwatch 修剪后 freeMB ~0.85–2.4 GB；装迷你包成功。
- **三探针**（`kam_drive.py` + `kam_expected.json` 32 语 ×9 键：title/tagline/status/msg/counts/btnHint/btnUndo/btnRestart/btnHowTo）：**zh 浅色 / en 深色 / ar 深色 RTL 全 PASS**——`missing=[]`、`KAMTEST self=PASS t1=true…t8=true`、`KAM_START diff=1 hints=2 starter=ai`、提示 `KAM_HINT from=61 to=13 tower=4 hintsLeft=1` → 点击高亮落点（64 个 132×132px 方形格按钮行优先=cell 0..63）→ `KAM_MOVE who=you from=61 to=13 color=6 turn=1 forced=6`（与提示一致）、电脑回应 `KAM_MOVE who=ai from=6 to=46 color=3 turn=0 forced=3`（强制色 6 → 电脑黄塔 id 14 从 cell 6 出发）、撤销 `KAM_UNDO undos=1 left=0`、重开新 `KAM_START`；截图 `kam_{zh_light,en_dark,ar_dark}_{start,after}.jpeg`。
- **32 语矩阵**（`kam_matrix.py` + `kam_run_both.py`）：**浅色 32/32（合计 807s，含首语 zh 首启异常后单独重跑 37s 通过；其余 31 语一次通过）+ 深色 32/32（合计 820s）**，0 失败；每语 allOk = 9 键 + `KAMTEST self=PASS` + t1/t8 + `KAM_START diff=1 hints=2 starter=ai`；nTexts 最小 20；70 张截图 15,929,751 B（`matrix_{light,dark}.json`、`progress_matrix_{light,dark}.log`）。
  - 首语 zh 在矩阵中失败原因：`nTexts=8, 134s, st=FAIL`（探针刚结束、force-stop/启动竞态致页面未到游戏页，后续 31 语解释为偶发）；单独重跑 `kam_matrix.py light` 仅 zh → `ok=True 37s`。
- **Lead 目检截图**：zh 浅色（方形 8×8 彩格、底行 8 座金环白点玩家塔、顶行 7 座黑环电脑塔 + 已推进至 (6,6) 的棕色电脑塔；标题/标语/状态「轮到你：移动粉塔 · 已走 1 步」/消息「请移动粉塔。」/工具行正常无截断）；ar 深色（全 Arabic 标题 كاميسادو、标语、状态、计数、消息、按钮；RTL 文字镜像、棋盘钉 Ltr、深色下彩格/塔环对比清晰）。
- **收尾**：停模拟器、恢复 `config.ini` `hw.ramSize=3072`/`hw.cpu.ncore=4`；删 `rc801_mini_verify.hap`（98,608,394 B）；无 tmp qcow2；杀 memwatch；设备指标 `out/verify/rc801/rc801_device_metrics.json`；磁盘 **C 11.94 GiB / D 40.62 GiB**。

## 九、遗留与边界

- 难度梯度：普通档为一步贪心+防达线，作为先手偏弱（镜像 normal 先手 vs normal 后手 0:100；浅层存在结构性后手优势）；困难档（5-ply alpha-beta）先手强（对普通 40:0、hard 对 hard 先手 30:0）。三档梯度「随机→贪心→搜索」成立，但「普通」对会算的玩家偏易。
- 真机探针验证了提示、落子、电脑回应、撤销、重开与 9 键多语；**「选中非强制色塔的拒绝提示」「点空格/非法落点提示」「被强制塔无路可走判负（blocked）」的 UI 交互未在真机逐项点击**（blocked 由 KAMTEST t7 与原型 assert 覆盖；goal by t6/t8）；规则长文折叠在「怎么玩」内未单独真机截图；仅抽检 zh 浅 / en 深 / ar 深 3 张探针图 + 矩阵每语 1 张 start 图，未逐语逐张目检。
- 30 语为并行翻译（未母语者逐句审校）；棋盘钉 Ltr（RTL 下文字镜像、棋盘不镜像）；未逐皮肤/风格包截图（配色为固定饱和色不随皮肤，深浅主题下对比均可读）。
- 既有遗留不变：GAME_NAME 孤儿行 life/sieve、ur 深色首启按钮、Onitama 真机项、RC798/RC799 AI 资产待接入；`onemore_fold` userdata 现装 RC801 迷你验证包。
