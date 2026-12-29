# RC782：新游戏 #442 法诺罗纳 Fanorona —— 5×9 马达加斯加传统棋（撞吃 / 退吃 / 强制吃子 / 连吃），441 款 / BOARD 49 / 32 语

> 2026-12-29 第 62 轮｜新增 `GFanorona.ets` + 注册/图标/i18n/HowTo/自检/文档；**440→441 款、BOARD 48→49、DICT 7250→7268 行、HowTo +1 块（31 语块 × 4 段）、图标形态 440→441 例**；权限 3 条、LAN 55 款、成就 100 不变。

## 一、规则（Wikipedia「Fanorona」+ BoardSpace「Rules for Fanorona」正文核对；Python 原型 `out/verify/rc782/fanorona_ref.py` 先行校验）

| 项 | 规则 |
|---|---|
| 棋盘 | 5 行 × 9 列 = 45 个交叉点（`idx = r*9 + c`），横竖线成网格，**10 条长斜线**穿过所有强点（线位取自 Wikipedia `Fanorona-1.svg`） |
| 强点 / 弱点 | `r + c` 为偶数是强点：横、竖、斜 **8 向**走一步；为奇数是弱点：只走横竖 **4 向** |
| 开局 | 除正中心 `(2,4)=22` 外 44 点摆满；你执象牙白（先手）= 上两行 + 中行左四点（**22 子**）；电脑执墨黑 = 下两行 + 中行右四点（**22 子**） |
| 走子 | 沿线走到相邻空点。**只要场上有任何吃子着法就必须吃子**（不得走不吃子的 paika 步） |
| 撞吃 approach | 走到与敌子相邻的空点，且敌子在移动方向延长线上 → 吃掉该敌子及后面连续的全部敌子 |
| 退吃 withdrawal | 从紧挨敌子的位置沿直线退走 → 吃掉身后那条线上的敌子及其后连续的全部敌子 |
| 二选一 | 同一步同时可撞吃与退吃时不得同时进行，必须二选一：页面弹出「撞吃 {n} 子 / 退吃 {n} 子」两个按钮 |
| 连吃 | 首次吃子后同一棋子可继续吃（**可选停止**，按「停手」结束回合）；限制：不能回到本回合已到过的点；**不能连续两步朝同一方向走**；可以落到本回合早先被吃空的点（被吃掉的点已为空） |
| 胜负 | 吃光对方全部棋子即胜；轮到某方无任何合法着法该方判负 |
| 和棋（本应用约定） | 同一局面（棋盘 + 行棋方）第三次出现；连续 **80 半回合（40 轮）**无吃子 |
| 难度 | 只影响电脑棋力与提示次数，AI 只从合法着法里选、不作弊不送子：简单 = 1 层静态评估前三随机（60/25/15），提示 3 次；普通 = αβ 迭代加深至 2 层（限时 800ms），提示 2 次；困难 = 迭代加深至 4 层（限时 1500ms），提示 1 次；提示搜索 2/3 层（限时 700ms 确定性窄窗） |
| 计分 | 胜 100 / 和 40 / 负 20，每提示 −5，最低 20 |
| AI 档附加 | 与 RC780 动物将棋 / RC781 苏拉卡尔塔棋·达拉棋同一机制：AI 档根节点对「走完后局面将第 2/3 次重现」的非胜分着法施加和棋惩罚（`seen >= 2 → v = -250`；`seen === 1 → v = v - 50`），优先求变；提示档与简单档不读重复表；根节点全窗口求精确值 + 只对真同分 50% 随机（RC779/RC777 口径） |

**原型校验**（`out/verify/rc782/fanorona_ref.py`）：t1–t11 全部 PASS（开局 4 种撞吃、paika 步、撞吃/退吃、二选一、两步与四步连吃、禁同方向、禁回访、落回被吃空点、终局、键）；**120 局随机对弈 4,447 半回合**全部满足不变量（己方子数不变、对方子数恰减 `len(caps)`、路径无重复点、每步合法），先手 49 胜 / 后手 69 胜 / 2 和，最长连吃 8 步、单局面最多合法着法 79、最长对局 146 半回合。

## 二、代码（`entry/src/main/ets/games/GFanorona.ets`，1,114 行）

- 纯函数：`fnStrong / fnStep / fnInitBoard / fnAppCaps / fnWdrCaps / fnChainRec / fnChainStep / fnExpand / fnGenMoves / fnHasCapture / fnContinuations / fnApply / fnEval / fnSortByCaps / fnNegamax / fnIterDeep / fnEasyPick / fnChooseAi / fnHint`。
- `FnMove = { path: [起点, 落点, 连吃落点...], caps: [被吃敌子...], kind: 0 paika | 1 capture, first: 0 paika | 1 撞吃 | 2 退吃 }`；`fnGenMoves` 有吃子时返回全部吃子着法（含每个连吃前缀与二选一变体），否则返回 paika 步；`fnApply` 先清路径与吃子、**最后**落子（最终落点可能正是早先被吃空的点）。
- 组件 `GFanorona`：312×184 Canvas（`FN_X0=28, FN_Y0=28, FN_CELL=32`），绘制 5 横 + 9 竖 + 10 条长斜线、45 个交叉点、象牙白/墨黑环碟棋子、选中圈、可走点（有吃子时只标玫红吃子落点）、连吃续吃落点、提示圈（青圈起点 / 绿圈全部落点 / 红圈将被吃敌子）；触屏按最近交叉点（17vp 容差）。
- 人类交互：选中 → 点落点；撞吃/退吃同时可用时弹出二选一按钮；吃子后若可续吃显示「吃 {n} 子！可继续连吃…」并保持连吃态，按「停手」结束回合；「提示 / 停手 / 重开」三按钮（停手仅连吃时可用）；全部即时文案走 `TG/TG2/TG4`，新语义 key 全部进 `GameI18n.ets`。
- 日志：`FANORONA_START diff=.. hints=.. turn=me`、`FANORONA_MOVE who=me kind=move|capture type=paika|approach|withdrawal from=.. to=.. caps=.. total=..`、`FANORONA_AI kind=capture|move from=.. to=.. caps=<整回合吃子数> steps=<连吃步数> depth=.. nodes=.. ms=.. value=.. my=.. ai=.. noCap=..`、`FANORONA_HINT kind=.. from=.. to=.. caps=.. steps=.. depth=.. nodes=.. ms=.. value=.. hintsLeft=.. my=.. ai=.. score=..`、`FANORONA_END outcome=win|draw|lose reason=all|stuck_ai|stuck_me|repeat|draw40 score=.. my=.. ai=.. hintsUsed=.. moves=.. noCap=..`、`FANORONATEST PASS t1..t11 ms=.. nodes=.. hintDepth=.. hardDepth=..`。
- 自测 `FANORONATEST` 12 项：t1 开局/强弱点/4 种撞吃；t2 paika 与弱点；t3 撞吃；t4 退吃；t5 同一步二选一；t6 两步连吃；t7 禁连续同方向；t8 四步连吃路径唯一；t8b 禁回访已到点（10→11→20 后不得退回 11）；t9 三档 AI 与提示合法性冒烟（初始 + 人 21→22 后中盘）；t10 计分；t11 评估对称（-202/+202）+ 最终落回被吃空点 25 仍保留棋子。
- 注册改动：`GameRegistry.ets` +1 行（`fanorona` / BOARD / `Palette.orange` / `⚪` / baseXp 20 / tags / enName / enTagline）；`GameIcons.ets` +1 case；`IconTint.ets` +1 case + 计数注释 440→441；`GameHost.ets` import + 路由条件 + 渲染分支；`I18n.ets` GAME_NAME + GAME_TAGLINE 各 +1 行（31 语）；`GameI18n.ets` DICT +18 行（31 语，另 18 个通用 key 复用现有行）；`GameHowTo.ets` +`fanorona` 块（31 语块 × 4 段 = 124 段，94,136 字符）。

## 三、全语种（32 语）

- 翻译源包 `out/i18n_rc782/source_pack.json`：名称、标语、**18 个新界面 key**（含 7 个带 `{0}` 占位符）、4 段 HowTo（中文 / 英文对照）；按 RC778 分组 A–F 共 31 译文（`group_A..F.json` → `merged.json`，合并校验 **31/32 语、0 缺键、0 占位符/卫生错误**）。
- 说明：本轮 6 路免费模型子代理（AMD Token Factory）均遇 429 限流未产出文件，31 语译文由 Lead 在本轮直接完成并过同一套合并校验；`zh-Hant` 行显式给出繁体译文，HowTo 31 语块含 `zh`、`zh-Hant` 由引擎既有 `toTrad` 规则生成（与 RC775/776/778 口径一致）。
- 复用现有 DICT 行（31 语已备）：`你的回合 / 电脑思考中… / 对局结束 / 先点自己的棋子。/ 这里不能走。/ 停手 / 电脑走了一步。/ 为什么：往后看 {0} 层… / 提示 / 重开 / 提示 {0}/{1} / 你 {0} 子 / 电脑 {0} 子 / 提示已用完 / 电脑无子可走，你赢了！/ 三次重复局面：和棋。/ 连续 40 轮无吃子：和棋。/ 你无子可走，输了。`

## 四、图标（豆包 CLI 原创水彩）

- 生成：豆包 CLI 出图 1536×1536 RGB（原始 4,301,545 B，经 `out/art_rc782_icon/make_icon.py` 缩至 1024 并加圆角遮罩 radius 224）→ 源图 `assets/rc782_fanorona/icon_src_1024.png` **2,207,652 B** / SHA-256 `82c9c22be3b8b5f73040138716a610c153bf49bd95da3a37c4903490ffe5c666`；成品 `entry/src/main/resources/base/media/gico_fanorona.png` **256×256 RGBA 167,919 B** / SHA-256 `4c5b69e6865477870405dfdfe6a4c7d0344dc79954036d5dbd849548cae83b8b`；`IconTint` 自动取环平均色 **`#977A5B`**；`assets/rc782_fanorona/PROVENANCE.json`（round 62 / RC782 / 2 文件 / 视觉复核记录）。
- 目视复核：原创水彩 5×9 木棋盘，黑曜石与象牙白棋子除中心外摆满，数枚被撞吃扫飞的棋子化作金色弧线，右上狐猴卷尾、四周旅人蕉叶与橙花；陶土橙 + 深青绿 + 奶油白；无文字、无可见水印、无第三方 IP。

## 五、构建与包

- 构建（hvigor `--no-daemon --max-workers=1 assembleHap`；新增 `.ets` 触发接近冷编译）：`BUILD SUCCESSFUL in 38 min 14 s 547 ms`（CompileArkTS 36 min 33 s 518 ms、PackageHap 22 s 631 ms、SignHap 34 s 527 ms；0 错误）；构建日志 `out/build782_run.log`；`arkts_check` 8 个改动 `.ets` 0 错误。
- 最终包：`release/onemore-2.1.0-rc782-debug-signed.hap`，**1,042,912,329 B ≈ 994.60 MiB**（较 RC781 **+564,697 B**），SHA-256 `fb88cca5fb04b82af9bd2bc7da12817634ecf13f82dd92d71c7d0f0c70d262d7`；版本 2.1.0 / versionCode 2100001、权限 3 条、**441 款 / BOARD 49 / 32 语 / 100 成就 / 51 门禁 / LAN 55**；`out/rc782_hap_info.json` 归档。
- 验证瘦身副本 `out/rc782_slim_verify.hap` **885,774,854 B**（去 33 文件 156,677,336 B；用后已删）。
- 包体 +564,697 B 主要来自：新增 `GFanorona.ets` 字节码、18 行 × 31 语 DICT、2 行 × 31 语名称/标语、94,136 字符 HowTo、gico_fanorona.png 图标 167,919 B。

## 六、真机验证

- 设备：onemore_fold（2224×2496，HarmonyOS 7.0.0 / API 26）；RC782 瘦身验证副本 885,774,854 B。**环境说明**：本轮宿主机 8GB 内存紧张（DSH 约 0.4–1.8GB + 模拟器约 2.4–3.0GB），模拟器多次因宿主可用内存跌破约 0.9GB 或开机过慢被判 guest hung 而触发 sysrq kernel panic；最终以 `--boot-mode reset` 干净启动 + 临时 `hw.ramSize=2048` + 一个只对 DeepSeek Harness 进程做 `EmptyWorkingSet` 的临时守护稳住设备（用后已停止守护并恢复原配置 3072）。设备稳定后 App 连续运行 30+ 分钟无异常。
- **内置自测**（两次首启）：`FANORONATEST PASS t1=true … t11=true ms=352 nodes=1586 hintDepth=2 hardDepth=4`（13:28:50 UTC）与 `… ms=606 nodes=1463 hintDepth=2 hardDepth=3`（13:16:29 UTC）；`FANORONA_START diff=1 hints=2 turn=me`。
- **中文浅色真机实测**（`out/verify/rc782/fanorona_probe.json`、`zh_initial.png`、`zh_state_after_hint2.png`、`zh_restarted.png`）：
  - 首屏 dumpLayout 文本：`法诺罗纳 / 撞吃退吃，把对手的棋子全部吃光！ / 你 22 子 / 电脑 22 子 / 提示 2/2 / 你的回合 / 5 × 9 / 提示 / 停手 / 重开`；初始盘截图目视复核：5×9 共 45 点、10 条长斜线、交叉点圆点、琥珀色 22 子（上两行+中行左四点）与靛蓝 22 子（下两行+中行右四点）、中心空、图标/胶囊/三按钮渲染正确。
  - 点「提示」：`FANORONA_HINT kind=capture from=12 to=22 caps=2 steps=1 depth=2 nodes=31 ms=46–102 value=-102 hintsLeft=1 my=22 ai=20 score=95`；界面「提示 1/2」「提示：按青圈走到绿圈吃子，红圈会被吃掉。」「为什么：往后看 2 层，这步最稳；走完你 22 子、电脑 20 子。」
  - 点「重开」：提示恢复 `2/2`、盘面复原（`zh_restarted.png`）。
  - 人走 21→22（撞吃）：`FANORONA_MOVE who=me kind=capture type=approach from=21 to=22 caps=4 total=4 my=22 ai=18`；文案「已选中，点高亮空位。」
  - 电脑应手：`FANORONA_AI kind=capture from=32 to=23 caps=8 steps=5 depth=2 nodes=426 ms=49–70 value=-506 my=14 ai=18 noCap=0`；文案「电脑吃掉了你的 8 子。」「你 14 子」「电脑 18 子」。**Python 原型逐字复核**：人 21→22 后 AI 合法着法 17 个，其中恰 1 个 `from=32 to=23 caps=8 steps=5`：路径 `32→23→24→14→22→21`、吃子 `14,5,22,4,6,20,19,18`，与设备日志一致。
  - 应手后再点提示：`FANORONA_HINT kind=capture from=13 to=22 caps=7 steps=4 depth=2 nodes=128 ms=62–164 value=96 hintsLeft=1 my=14 ai=11 score=95`；文案「为什么：往后看 2 层，这步最稳；走完你 14 子、电脑 11 子。」Python 原型确认该 4 步连吃（`13→22→23→32→31`，吃 7 子）合法；截图目视复核：青圈起点、绿圈连吃落点、红圈 7 个将被吃敌子、计数与提示次数均正确。
- **32 语种真机矩阵（全部随包语言）**：`out/verify/rc782/results.json`（浅色）**32/32 allOk，288/288 文案命中**；`results_dark.json`（深色）**32/32 allOk，288/288**。每语种重新冷启 `--ps lang <lang> --ps theme light|dark --ps gameId fanorona`，用 dumpLayout 校验 9 项：标题/标语/`你 22 子`/`电脑 22 子`/`提示 2/2`/`你的回合`/初始消息/`提示`/`重开`（zh、zh-Hant、en、ja、ko、fr、de、es、pt、it、nl、ru、uk、el、pl、cs、tr、vi、id、hi、mr、ar、fa、ur、he、fil、ms、sv、da、nb、fi、ro）；RTL 四语（ar/fa/ur/he）主界面全部命中。
- **深色与规则页实拍**：`zh_dark.png`（中文深色游戏页，目视复核棋盘/棋子/文案/按钮对比度正常）；`zh_guide.png`（「怎么玩」规则页：图标 + 棋类标签 + 一句话 + 第一步 + 玩法要点，四段中文全文渲染）；`ar_guide.png`（阿拉伯语规则页 RTL：返回键与标题在右、正文右对齐、编号在右、四段阿拉伯语全文渲染，无截断乱码）。
- 模拟器已停、瘦身副本与临时文件已清；模拟器配置已恢复原值。

## 七、自检与门禁

- `tools/selfcheck_ai_guardrails.py`：新增 **RC782 护栏**（图标字节/SHA/PNG 尺寸头 + PROVENANCE、注册表 441 款 / BOARD 49 / fanorona 行字面、图标/色调/GameHost 接线、引擎关键函数与规则串、18 个新 DICT key × 31 语、I18n 两行 × 31 语、HowTo 31 语块 × 4 段）；旧护栏计数同步：注册表 `== 440→441`、BOARD `== 48→49`、`IconTint case` 计数 `440→441`、HowTo 块数 `440→441`、DICT 行数 `7250→7268`（17 + 7 处）；banner → `RC782_GUARDRAIL_SELFCHECK`。结果 **PASS 123/123**（`out/rc782_selfcheck.txt`）。
- `tools/check_all.py`：**GATES PASS 51/51**（`out/rc782_gates.txt`）。
- `arkts_check`：8 个改动 `.ets` 0 错误。

## 八、遗留

- **32 语种矩阵只校验主界面 9 项文案命中**（与 RC778 同口径），未逐语进入规则页/逐语截图（规则页仅 zh 与 ar 目视复核）；深色矩阵同样只验主界面（深色截图仅 zh）；未逐语检查长文案截断（如 de/ru/fi 长单词、RTL 混排）。
- **真机未覆盖的交互路径**：「撞吃/退吃二选一」按钮、人类连吃（续吃高亮与「停手」）、paika 步、三次重复/80 半回合和棋、终局结算与「你吃光了…」文案，仅由 Python 原型 + 自测 t1–t11 覆盖逻辑；真机实测的是 1 次提示、1 次重开、1 步撞吃 + AI 5 步连吃 + 再提示。
- **AI 档位**：仅测普通档（`diff=1 hints=2`，AI depth=2）；未做简单档与困难档真机抽样（困难档 4 层限时 1500ms 的深度/耗时未量）；未做自动对弈整局；未验证重复局面规避路径在真机触发。
- 翻译由 Lead 在本轮完成（6 路免费模型子代理均 429 限流），已过合并校验（31/32 语、0 缺键、0 占位符/卫生错误）与 32 语真机主界面命中，但**未经母语者审校**。
- 新游戏未接 LAN 联机（仍 55 款）、未做风格包；完整 1.04GB RC782 包未装设备（仅瘦身副本 885,774,854 B）。
- **环境/磁盘**：宿主机 8GB 内存在 DSH 长会话 + 模拟器并行时非常紧张（本轮模拟器多次 panic，靠 reset 启动 + 临时 2048MB + 临时工作集换出守护才稳定）；验收后已停止守护、恢复模拟器 `hw.ramSize=3072`。**C 盘可用降至约 11.25 GB（<20 GB 报告线、接近 10 GB 红线；本轮页面文件因工作集换出膨胀为主因，已清理本轮 hilog_tmp 17MB 并记录 `C:\dsh-work\cleanup-rc782.json`），D 盘 15.64 GB**；下一轮重活前应先整理磁盘或释放内存。

> 第 66 轮补记二：真机自动对弈驱动已实点「撞吃/退吃」二选一按钮、人类连吃+「停手」、paika 步，并打到真实终局 `FANORONA_END outcome=lose reason=all score=20`（见 [RC782 补记二](RC782-补记二-真机自动对弈覆盖二选一按钮连吃停手paika与终局.md)）。
>
> 第 64 轮补记：已补困难档（diff=2 hints=1）×3、简单档（diff=0 hints=3）×3、提示确定性 ×3 与 de/ru/fi 规则页实拍（见 [RC782 补记](RC782-补记-法诺罗纳困难档简单档提示确定性与长文案规则页真机抽样.md)）；「撞吃/退吃二选一」按钮、人类连吃/停手、paika、三次重复/和棋、终局文案仍未真机点按，困难档深度 2/3 波动见补记。

- 既有大方向遗留不变：真机（非模拟器）性能、GRAVITY 方向实机、LanLobby 房间行 / StatsCard 桌件真机展示、皮肤 / 风格包 / 端侧 AI / 周期任务、其余候选新游戏（鬼手棋 / 克里比奇等）、更小分辨率与翻译母语审校。
