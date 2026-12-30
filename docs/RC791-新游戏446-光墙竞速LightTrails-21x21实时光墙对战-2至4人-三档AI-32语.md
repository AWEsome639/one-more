# RC791：新游戏 #446 光墙竞速 Light Trails —— 21×21 实时光墙对战（2–4 人，三档 BFS AI），445 款 / CLASSIC 61 / 32 语

> 2026-12-30 第 78 轮｜最终包 `release/onemore-2.1.0-rc791-debug-signed.hap` **1,045,151,932 B（996.73 MiB，较 RC790 +408,412 B）** / SHA-256 `f30ff6a0cc644c071cb468c30b5612a10d698e6e583ca2a5f90364c047f2cc49`；最终构建（第 4 次）`BUILD SUCCESSFUL in 25 min 3 s 274 ms`（CompileArkTS 23 min 49 s 772 ms；PackageHap 15 s 998 ms；SignHap 26 s 80 ms）；**445 款 / BOARD 51 / CLASSIC 61 / 32 语 / 100 成就 / 51 门禁**。

## 一、规则（本应用明确边界）

- **场地**：21×21 网格（441 格）。四角对称出生槽位（顺时针）：槽 0 左上 (2,2) 朝右、槽 1 右上 (2,18) 朝下、槽 2 右下 (18,18) 朝左、槽 3 左下 (18,2) 朝上。2 人用对角槽 0+2；3 人用 0/1/2；4 人全用。**每局按 (局号−1) mod n 轮换座位**，抵消位置偏差。
- **人数**：2–4 人（你 = 玩家 0 / 青色；电脑 = 玩家 1–3 / 品红、琥珀、翠绿），界面「2 人 / 3 人 / 4 人」三个按钮可随时切换并重开；空位全部由电脑补齐。
- **前进与留墙**：每个节拍（beat）所有存活光点同时沿当前朝向前进一格，走过的格（含当前头格）永久成为光墙；光点不能停、不能原地掉头（反向输入被拒绝并提示「不能掉头！」）。
- **出局判定（同一拍同时结算，按拍开始前的棋盘）**：① 目标格出界（撞边界，reason 0）；② 目标格已被任何光墙或任何存活头格占据（撞光墙，含自己的，reason 1）；③ 两个及以上存活光点目标格相同（迎头相撞，reason 2）。出局者光墙保留在场上，不再移动。
- **局与整场**：每拍后存活 1 人 → 其赢下本局、积分 +1；存活 0 人（同归于尽）→ 本局平局重赛（不加分、局号不变）；**先赢 3 局者赢得整场**。单局 400 拍保险判平局重赛（真机/模拟从未触发，最大观察单局 136 拍）。
- **节拍**：`interval(tick) = max(95, 200 − 5 × floor(tick / 8))` ms，每局 tick 从 0 起（开局 200ms，越走越快）；真机每拍在 200ms 内由 Canvas 重绘整幅场地。
- **难度**（`GameDiff.of('light_trails')`；只影响电脑走位，不作弊，只读公开棋盘）：候选 = [直行, 右转, 左转]（不含掉头）。简单 = 安全候选里 rng 随机（无安全候选随机 3 选 1）；普通 = 每个安全候选「落下后洪水填充可达空格面积 + 0.5 直行奖励 − 12（目标格等于任一对手直行目标）」+ rng×0.6 噪声；困难 = 普通 + 两层评估（己方面积 − 0.55 × 对手最佳可得面积）+ rng×0.6 噪声。
- **得分**：赢得整场 100；未赢 = 20 + 15 × 你的局分（0→20、1→35、2→50）。
- **日志**：`LT_START / LT_DIR / LT_CRASH / LT_ROUND / LT_MATCH / LT_AI / LTTEST`。

## 二、交付数据

- **引擎**：`entry/src/main/ets/games/GLightTrails.ets` **883 行 / 约 36 KB**（原创 ArkTS，无第三方依赖）：`ltInitRound(n, rot)`、`ltStep`、`ltSlots`、`ltFlood`（复用戳数组+共享队列、零分配）、`ltChooseDir`、`ltSimMatch`、`ltAuditSim`、`LtRng`（xorshift32）、`GLightTrails` 组件（Canvas 霓虹场地 21×21 格线/光墙/发光头点；方向键 ↑←↓→ 钉 Ltr；2/3/4 人按钮、重开、怎么玩；`LTTEST`）。
- **自测 `LTTEST`**（同步 t1–t7a + 4 段异步，实测整轮 2.1–3.7 s，单段均 <1 s）：t1 出生槽位/朝向/占位与每局轮换（2/3/4 人）；t2 移动+留墙；t3 撞光墙；t4 撞边界；t5 迎头相撞双方出局；t6 节拍与得分公式；t7a 构造中局的 AI 合法性（不掉头、有安全必选安全）与决定性；t7b 普通 2 人 36 拍审计 0 违规；t8 整场模拟：简单×简单 2 人可复现（20261230 两次逐位一致）、3 人简单 seed 7、4 人简单 seed 9、普通对简单 2 人 seed 13。真机 `LTTEST self=PASS t1..t7=true t8=true`。
- **接线**：`GameRegistry`（`id: 'light_trails'`，CLASSIC 60→61，Palette.sky，icon 💫，baseXp 18）、`GameIcons`（`gico_light_trails`）、`IconTint`（`#424C68`，cases 445）、`GameHost`（import / isContentHeavy / render 分支）。
- **i18n**：`I18n.ets` GAME_NAME / GAME_TAGLINE 各 +1 行 × 31 列；`GameI18n.ets` +**17 条新 DICT 行 × 31 语**（光墙竞速、标语、第 {0} 局、先赢 3 局者获胜、点方向键转向，不能掉头。、不能掉头！、你出局了，观战中…、电脑出局了、撞上边界了！、撞上光墙了！、迎头相撞！、你赢了本局！、电脑赢了本局、同归于尽，本局重赛、{0} 人、冠军是你！先赢 3 局！🎉、长规则），另复用通用键（你 / 电脑 / 重开 / 怎么玩 / 你赢了！ / 电脑赢了 / 电脑赢了，再来一局试试？）；`GameHowTo.ets` 新增 `'light_trails'` 块 **31 语 × 3 段 = 93 段**。翻译源包 `out/lt_i18n/`（source_pack.json 17 条 + name/tagline/howto；validate.cjs；6 路子代理 × 5 语 = 30 语，逐语 `errors=0 warnings=0`；merge.cjs 合入，before/*.before-rc791 备份）。
- **顺带修复 RC790 遗留**：`ar/fa/he/hi/ur` 5 语 `GameI18n` 里 LOA 标语译文与 `GAME_TAGLINE` 对齐（31 列 0 不一致）；真机 rc790 `loa_drive.py probe ar dark` 复核 `name=True tagline=True cells=64`、提示/走子/重开日志正常。
- **图标**：`assets/rc791_light_trails/`（icon_raw_1024.png 3,036,764 B sha `c717246f…`；icon_src_1024.png 2,053,911 B sha `4e8e4385…`；PROVENANCE.json）；`entry/src/main/resources/base/media/gico_light_trails.png` **157,387 B** sha256 `f2d89a7ab4e8135f8ee09725f9f6984e323b3916bf0d4e8247c0d70deed76fa5`（256×256 RGBA，圆角 224；豆包水彩/霓虹微光：深靛夜色手绘网格 + 青色发光球拖出环绕全场的霓虹光带 + 品红/琥珀光带回旋；目检无文字/水印/IP）；tint `#424C68`（环形采样 n=216）。
- **自检护栏**：`tools/selfcheck_ai_guardrails.py` 新增 RC791 段（图标 bytes/sha/tint/PROVENANCE、注册表 445/51/61 与行文案、接线、引擎 35 串、17 个新 DICT 键各 31 列 + 复用键无害、GAME_NAME/TAGLINE 行各 31 列、HowTo 31 语 93 段），并把 RC788/789/790 的旧计数适配到 445/61/445；banner `RC791_GUARDRAIL_SELFCHECK` → **PASS 132/132**；`arkts_check` 0 错（28 条 warning 为未用字段类）；`GATES 51/51`。
- **参考原型**：`out/verify/rc791/lt_ref.cjs`（独立 Node 实现，28/28 断言 PASS、660 场胜率统计、535 万次 AI 决策 0 违规）；本轮另用 `lt_mirror3.cjs` 逐行镜像 ArkTS 引擎验证 t1..t8 与洪水填充等价（1500/1500）。

## 三、设计定案：为什么是「对称出生 + 每局轮换 + 噪声」（数值证据）

- 原型独立发现（对称四角出生点 + 确定性普通/困难 AI）：4 人局普通/困难会 4 家同构内旋，第 72 拍 4 个目标格同为 (10,10) → 每局 4 人同归于尽、重赛精确重复 → 200 局循环 0-0（镜像复现 4p normal 12/12 场跑满 200 局）。
- 一度改用「固定非对称出生点」，4 人循环消失但 2 人普通 P1 80/80 胜（座位偏差），且 2 人 hard-vs-normal 出现 200 局平局循环（镜像 40/40 场未终局）→ 否决。
- 最终定案：四角对称槽位 + 每局 (局号−1)%n 轮换座位 + 普通/困难每个安全候选加 `rng()×0.6` 噪声（打破唯一最优对称死循环）。镜像 480+ 场（2/3/4 人 × 简单/普通/困难/混合）**100% 完赛**：4 人普通座位胜率 23/20/19/18（均衡）、4 人普通均 5.8 局/532 拍/约 93 s；hard 对 normal 两个座位合计 **58/80（72.5%）**；2 人 hard-vs-hard 40/40 完赛均 4.1 局 559 拍 ~95 s。

## 四、构建史（4 次，如实记录；构建均 `hvigorw --no-daemon --max-workers=1 assembleHap`）

| 次序 | 时间 | 耗时 | 产物 / SHA | 结果 |
|---|---|---|---|---|
| 1 | 17:06→17:50 | 43 min 42 s 433 ms（Compile 42m17s） | 1,045,137,368 B / `f6def084…e3cb` | 真机 `LTTEST part1` 同步阶段在模拟器上耗约 8 s → `appfreeze THREAD_BLOCK_6S` 被系统杀进程（无 t8）。修：洪水填充改戳数组零分配 + 自测分段异步 |
| 2 | 18:03→18:39 | 35 min 59 s 141 ms（Compile 34m37s） | 1,045,151,934 B / `6f28051c…bb46` | 真机 `LTTEST self=PASS`（t1..t8，13.9 s）但 part4 单段 6.3 s 仍触发 THREAD_BLOCK_6S，自测刚完即被杀。修：设备端 t8 只跑轻量组合（3 人简单 121 拍 / 4 人简单 252 拍 / 普通对简单 2 人 187 拍），困难档由 t7a 构造局面审计覆盖 |
| 3 | 19:16→19:29 | 13 min 7 s 795 ms（Compile 12m19s） | 1,045,151,936 B / `32f33d3c…1874` | 真机 `LTTEST self=PASS`（2.5–3.7 s 无冻结），但首屏 dump 发现「2 人 / 重开 / 怎么玩」被挤到 Scroll 视口外（Scroll 视口底 2236px，2 人按钮 2220–2236 被裁）。修：画布高度公式 `Bp.height−440` → `Bp.height−530` |
| 4 | 19:40→20:05 | **25 min 3 s 274 ms**（Compile 23m49s772ms / PackageHap 15s998ms / SignHap 26s80ms） | **1,045,151,932 B / `f30ff6a0…cc49`** | **最终包**：zh 浅色探针、en/ar 深色探针、**32 语浅色矩阵 32/32 + 深色矩阵 32/32**、LOA ar 修复复核全部通过 |

## 五、真机验收（onemore_fold 模拟器，最终包瘦身副本 887,632,859 B；证据 `out/verify/rc791/`）

- **安装**：卸载旧包 → 安装瘦身副本（49–102 s）→ 启动。
- **zh 浅色探针**（`lt_device.json` tag=zh_light）：`name=True tagline=True`；`LTTEST self=PASS t1..t7=true t8=true ms=3665 sims=w=0#4r/96t;w=1#3r/121t;w=3#7r/252t;w=0#5r/187t`；`LT_START players=2 diff=1 seed=1761136923`；`restartBtn=True`；点重开后 1.0 s 内点「↑」→ `LT_DIR dir=0 tick=10`；`howto=True`（点后按钮变「怎么玩 ▴」，但规则长文在按钮下方、首屏外需下滑，见遗留）；首屏文本含 `光墙竞速 / 第 1 局 / 留下光墙，围出地盘，活到最后！ / ● 你 0 / ● 电脑 0 / 先赢 3 局者获胜 / 点方向键转向，不能掉头。 / ↑ ← ↓ → / 2 人 / 3 人 / 4 人 / 重开 / 怎么玩 ▾`；整场日志 `LT_CRASH who=0 reason=0 tick=19`（不操作时 P0 直线撞边界）、`LT_ROUND no=1..3 winner=1 pts=0,1/0,2/0,3 tick=19`、`LT_MATCH winner=1 pts=0,3 score=20 rounds=3 diff=1`。
- **en 深色探针**：`game=True name=True tagline=True`；`LTTEST self=PASS … ms=2153`；`restartBtn=True howto=True`；定向 `lt_dircheck.py en dark` → `LT_DIR dir=0 tick=16`。
- **ar 深色（RTL）探针**：`game=True name=True tagline=True`；`LTTEST self=PASS … ms=2118`；`restartBtn=True howto=True`；定向高频连点 `lt_dircheck.py ar dark` → `LT_DIR dir=0 tick=15`（RTL 下方向键仍按 Ltr 钉住，↑ 仍是向上）。
- **32 语矩阵**（`lt_expected.json` 每语 9 项检查：title、tagline、status（先赢3局/你赢了/电脑赢了 任一）、you（`● 你 N` 正则）、ai（`● 电脑 N`）、round（`第 N 局` 模板）、btnRestart、btnHowTo、nplayers；`lt_matrix.py` 启动游戏 → 等「标题+重开」同时在屏 → dump 校验 → 截图）：**浅色 32/32 allOk**（累计 1555 s，逐语 30–65 s，nTexts 24–32）、**深色 32/32 allOk**（累计 853 s）；**失败 0**。截图 `mx_light_*.jpeg` / `mx_dark_*.jpeg` 共 **64 张 12,828,981 B**（min 单张>185KB）；探针截图 8 张 1,464,259 B。
- **LOA 5 语修复复核**：`loa_drive.py probe ar dark ar_dark_fix` → `name=True tagline=True cells=64 hint=LOA_HINT from=1 to=7 value=0`，`LOA_MOVE`/`LOA_AI`/`LOATEST` 正常（与首页一致的统一标语已上屏）。
- **过程事故（如实）**：主机 8 GB 内存多次不足——DSH 会话进程常驻 ~1–2.5 GB，模拟器 ~2.7 GB；出现多次 `Kernel panic - not syncing: sysrq triggered crash`（内核 watchdog，主机空闲长期 <3GB）+ 模拟器启动被拒 `No enough space to start Emulator`（C 盘可用须 ≳11.8 GiB）。处理：清再生缓存（`cleanup-20261230o/p/q/r/s/t/u.json`：旧轮 verify 2.68GB、Windows 更新下载缓存/Windows 日志/MEMORY.DMP 1.28GB、豆包 CLI/桌面再生缓存 2.24GB、Temp、旧内核/崩溃日志、DSH 更新器安装包缓存等）、`memwatch789.ps1` 定时 Trim DSH 工作集、按断点续跑矩阵（`matrix_light.json/matrix_dark.json` 已通过项自动跳过）。期间临时把 `hw.ramSize` 调 2048/1536 尝试，验后已恢复 **3072**；模拟器已停；瘦身副本已删。

## 六、平衡与体验数据（独立原型 `lt_ref.cjs` + 镜像 `lt_v2.cjs`）

- 原型 28/28 断言 PASS（出生/朝向/移动留墙/四向撞边界/撞己墙/撞对方头格/2–3 人迎头相撞/同拍混合死因/平局重赛不加分/先到 3 分结束/节拍表/400 拍保险/20000 拍保险/AI 安全性与确定性/位棋盘 floodArea 与 BFS 800/800 等价）。
- 原型统计（旧对称出生点口径的 AI 强度参考）：4P P0 hard vs 3×easy 95.0%、normal 98.3%、easy 25.0%；2P normal vs easy 100%、hard vs easy 100%；AI 违规 0（5,354,446 决策）。最终口径（对称槽位+轮换+噪声）见 §三：hard 对 normal 58/80。
- 平均时长：镜像 2 人普通 ~91 s/场、4 人普通 ~93 s/场；单局 100–150 拍内（200→~120ms 节拍）；真机 AI 普通档每拍计算 + Canvas 重绘在 200ms 预算内（`LT_ROUND tick=19` 等稳定推进）。

## 七、遗留

- **怎么玩 展开的规则长文位于按钮下方、首屏外**：按钮 ▾/▴ 状态与展开逻辑正常（`howto=True`），但展开后需向下滚动才能看到规则文本（`rule_hit=False` 是因为 dumpLayout 只返回可见节点）；后续可做展开时自动滚动/弹层。
- ms 与 id 的游戏名同译作「Jejak Cahaya」（两语都自然；未区分）；30 语新译未经母语者审校；AI 文案沿用通用词「电脑 / 电脑 1/2/3」。
- 真机矩阵在主机内存吃紧环境下完成，期间多次模拟器 panic/重启（进度断点续跑）；最终包 1.04GB 完整包仍未装设备（同既有约定：用瘦身副本验收）。
- 既有遗留不变：`release/` 旧包 29.74GB+ 待奥森定夺；GAME_NAME 孤儿行 `life`/`sieve` 待定；`ur` 深色首启底部按钮出屏待定；Onitama 若干真机项未触发；C 盘约 11.5 GB（10.7 GiB）/ D 盘约 12.0 GB（11.1 GiB），均 <20GB 报告线（C 仍 <12GiB，模拟器启动需 ≳11.8GiB，下轮验前先腾 C）。
