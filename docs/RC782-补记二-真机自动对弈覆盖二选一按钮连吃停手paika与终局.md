# RC782 补记二：真机自动对弈驱动 —— 实点「撞吃 / 退吃」二选一按钮、人类连吃 +「停手」、paika 步与真实终局（HAP 不变 RC782）

> 2026-12-29 第 66 轮｜**零代码、零构建，HAP 不变 RC782**（`release/onemore-2.1.0-rc782-debug-signed.hap` 1,042,912,329 B / SHA-256 `fb88cca5fb04b82af9bd2bc7da12817634ecf13f82dd92d71c7d0f0c70d262d7`；onemore_fold 上为瘦身副本 885,774,854 B，验后已删）。第 62 轮主文档与第 64 轮补记一遗留的最大缺口是「真机未点按二选一按钮、人类连吃/停手、paika 与终局」；本轮用真机自动对弈驱动全部补齐。

## 一、驱动（`out/verify/rc782/fanorona_autoplay.py`）

- Python 规则原型 `fanorona_ref.py` 作为唯一规则真相源维护棋盘；人类着法按目标优先级选择：**二选一按钮（同一 (起点,终点) 同时可撞吃与退吃）> 连吃 + 停手 > paika（无可吃子）> 随机吃子**，每局用不同随机种子探索（离线模拟 300 局/150 局统计：二选一在人类回合出现率约 1.4%，32/150 局至少一次；连吃/paika 常见）。
- 点按：用 `uitest uiInput click` 点交叉点；**每次人类回合从 `dumpLayout` 动态识别 Canvas 边界**（宽 940–1010、高 540–610、宽高比 1.6957；有引导条时 `[625,1161][1600,1736]`，多次重启后引导条消失时 `[625,1087][1600,1662]`，整页上移 74px）换算 45 点坐标；按钮（二选一「撞吃 N 子 / 退吃 N 子」、「停手」、「重开」）用 `dumpLayout` 文本节点 bounds 中心点击；二选一按钮按带空格前缀「撞吃 」「退吃 」匹配（避免误点消息文本「撞吃还是退吃？请选择。」）。
- 连吃：按参考模型 `has_cont` 判断最后一步落点是否仍有续吃（是则点「停手」）；二选一在首步或连吃中途出现时都能按目标变体点选按钮。
- AI 着法：由 `FANORONA_AI` 日志签名（`from / to / caps / steps`）在参考模型当前全部合法 AI 着法中**唯一匹配**还原棋盘；歧义（match≥2）不猜，直接换局；每局结束以 `aa force-stop + aa start -b … --ps gameId fanorona --ps lang zh --ps theme light --ps diff normal` 重拉并校验标题/22 子。
- 调试记录（均已修正并落盘）：① `plan_steps` 中 tuple/list 比较恒 False → 转 list 比较；② 二选一按钮前缀「撞吃」误命中消息文本 → 改「撞吃 」；③ 异常事件未保留 → 内层 try 记录后继续；④ 硬编码坐标在引导条消失后点空 → 改为动态 Canvas 几何。最终版一次运行 2 局即达成全部三目标。

## 二、真机结果（onemore_fold，zh 浅色普通档 `diff=1 hints=2`；`out/verify/rc782/fanorona_autoplay.json`）

### GAME 0 —— `status=ended`，`hit=['chain','paika']`，打到真实终局

| 回合 | 目标 | 参考计划 | 设备日志 / 界面证据 |
|---|---|---|---|
| T1 | **连吃 + 停手** | `[[11,20],[29]]` 撞吃 1 子后仍有续吃，选择停手 | `FANORONA_MOVE who=me kind=capture type=approach from=11 to=20 caps=1 total=1 my=19 ai=19`；界面「吃 1 子！可继续连吃：点高亮空位，或点「停手」。」（截图 `zh_chain_phase.png`：玫红圈标出续吃空点、「停手」可用、提示置灰）→ 点「停手」→ AI `kind=capture from=24 to=14 caps=1 steps=1 depth=2 nodes=116 ms=26 value=-106 my=18 ai=19` |
| T6 | **paika** | `[[1,10]]`（此时人类无吃子着法） | 选中后界面「已选中，点高亮空位。」+ 三个天蓝空位圈（截图 `zh_paika_select.png`：提示可用、停手置灰）→ `FANORONA_MOVE who=me kind=move type=paika from=1 to=10 caps=0 steps=1 my=2 ai=14 noCap=1` → AI `from=12 to=11 caps=1` |
| T7 | paika + **终局** | `[[7,6]]` | `FANORONA_MOVE … type=paika from=7 to=6 caps=0 steps=1 my=1 ai=14 noCap=1` → AI 吃掉最后一子 → **`FANORONA_END outcome=lose reason=all score=20 my=0 ai=14 hintsUsed=0 moves=10 noCap=0`**（真实终局：吃光判负，负 20 分） |

### GAME 1 —— `status=goals_done`，`hit=['both','chain','paika']`，本局补齐二选一

| 回合 | 目标 | 参考计划 | 设备日志 / 界面证据 |
|---|---|---|---|
| T1 | 人类 3 步连吃 + 停手 | `[[10,19,20,28]]`（吃子 28,37,21,36） | 末步日志 `FANORONA_MOVE who=me kind=capture type=approach from=20 to=28 caps=1 total=4 my=14 ai=14`（3 步累计吃 4 子）→ 仍可续吃 → 点「停手」→ AI `from=33 to=24 caps=5 steps=3 depth=2 nodes=583 ms=59 value=2 my=9 ai=14` |
| T2 | 人类 3 步连吃 + 停手 | `[[11,20,21]]` | `FANORONA_MOVE … from=20 to=21 caps=1 total=3 my=9 ai=11` → 停手 → AI `from=31 to=22 caps=2 steps=2` |
| T3 | **撞吃 / 退吃二选一按钮** | `[[28,29],[30],1,'approach']`（同一步 28→29 可选撞吃 1 子或退吃 1 子） | 界面「撞吃还是退吃？请选择。」+ 按钮「撞吃 1 子」（玫红边）/「退吃 1 子」（青边）（截图 `zh_both_choice.png`：chips 你 7 子 / 电脑 11 子 / 提示 2/2，提示与停手置灰，重开可用）→ 点「撞吃 1 子」→ `FANORONA_MOVE who=me kind=capture type=approach from=28 to=29 caps=1 total=1 my=7 ai=10` → AI 正常应手 `from=27 to=18 caps=2 steps=1 depth=2 nodes=10 ms=3 value=306 my=5 ai=10` → `AUTOPLAY_DONE hit=['both','chain','paika'] need=[]` |

- 附：早期调试运行中也有一局打到真实终局 `FANORONA_END outcome=lose reason=all score=20 my=0 ai=14 hintsUsed=0 moves=5 noCap=0`（`fanorona_autoplay_run2.json`），与 GAME 0 一致。

## 三、证据文件（`out/verify/rc782/`）

- `fanorona_autoplay.json`：最终 2 局完整事件（`planned / steps / choice_tapped / stopped / move_logs / ai_log / goal_texts / end`）；调试历史 `fanorona_autoplay_run1.json`、`_run2.json`、`_run3.json` 保留。
- 截图（均目视复核）：`zh_both_choice.png` 708,408 B（jpeg 203,566）；`zh_chain_phase.png` 787,405 B（jpeg 215,254）；`zh_paika_select.png` 676,309 B（jpeg 186,703）。
- 驱动与离线工具：`fanorona_autoplay.py`、`plan_sim.py`、`both_freq.py`、`debug_plan.py`。

## 四、环境与清理

- 模拟器 `--boot-mode reset` 干净启动（约 3.5 分钟）→ 安装瘦身副本 56 秒 → 连续运行；临时 `hw.ramSize=2048` + 只对 DeepSeek Harness 进程做 `EmptyWorkingSet` 的守护 `out/memwatch.ps1`（每 3 秒，宿主可用内存保持 1.2–2.1GB）。验收后已停守护、停模拟器，并**恢复 `hw.ramSize=3072`**；瘦身副本与临时 dump 已删。
- 磁盘：C 11.59 GB / D 15.61 GB（C 仍低于 20 GB 报告线）。
- 说明：多次 `aa force-stop/start` 后应用顶部「第一次玩？先看『第一步』」引导条不再显示，页面内容上移 74px；两种布局下棋盘/按钮/文案均正常渲染（驱动动态几何，人工复核截图无重叠/遮挡）。

## 五、遗留（更新）

- **真机仍未直接点按**：「退吃」按钮本体（本轮二选一选了「撞吃 1 子」；退吃作为单一变体自动执行已在真机多次实测：`FANORONA_MOVE type=withdrawal from=19 to=10`、`from=16 to=6`、`from=22 to=21`、`from=13 to=4` 等，选择态截图也显示「退吃 1 子」按钮）；**和棋路径**（三次重复 / 80 半回合）与**胜利终局文案**（`你吃光了电脑的棋子，赢了！`）真机未出现（本轮真实终局为 `outcome=lose reason=all`；胜/和/困毙判负分支由 Python 原型与自测 t1–t11 覆盖逻辑）；「提示已用完」「提示」0 次文案等未逐项点按。
- 困难档 1500ms 深度 2/3 波动（见补记一）仍待优化；32 语矩阵只验主界面 9 项；规则页实拍仅 zh/ar/de/ru/fi；翻译未母语审校；未接 LAN（55 款）/风格包；完整 1.04GB 包未装设备；C 盘 11.59 GB 仍低。
- 既有大方向遗留不变：真机（非模拟器）性能、GRAVITY 实机、LanLobby 房间行 / StatsCard 桌件真机展示、皮肤 / 风格包 / 端侧 AI / 周期任务、其余候选新游戏（鬼手棋 / 克里比奇等）、更小分辨率。
