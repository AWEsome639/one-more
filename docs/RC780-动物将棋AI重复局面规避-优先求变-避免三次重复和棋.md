# RC780：动物将棋 AI 重复局面规避 —— 根节点对「将第 2/3 次重现」的着法施加和棋惩罚，优先求变

> 2026-12-29 第 57 轮｜只改 `entry/src/main/ets/games/GDobutsu.ets`（+ 自检/文档），零 i18n / 界面 / 注册表改动。
>
> 背景：RC778 真机自动对弈（Python 参考模型当人类一方、设备上普通档 AI）在第 26 手以三次重复和棋收场：`DOBUTSU_END outcome=draw reason=repeat score=35 my=3 ai=3 hintsUsed=1 moves=26 hm=000 ha=101`；末段 AI 的狮子 1→3 / 3→1 来回搬、人类 5→7 / 7→5 跟着重复，直到同一局面第三次出现判和。原因是 AI 档选步只看搜索评分，不关心这一步会不会把局面拖进第二次/第三次重现——只要评分不差，它就会一直走回旧局面。
>
> 修复：让 AI 档（普通 800ms / 困难 1500ms）在根节点对「走完后局面将第 2 次 / 第 3 次重现」的着法施加和棋惩罚，优先求变；**提示档（700ms，`jitterTie=false`）与简单档不读该表**，提示保持确定性、简单档保持原行为；评估、计分、深度上限、限时、日志、界面文案与全部 i18n 均未改。
>
> 最终包与真机数据见下文。

## 一、改动（`GDobutsu.ets` 单文件）

| 位置 | 改动 |
|---|---|
| 模块级（`dbNone` 之前） | 新增 `let dbRepKeys: string[] = [];` 与 `function dbPosKey(st: DbState, turn: number): string`（`板.join(',') + '\|' + 手牌.join('') + '\|' + 手牌.join('') + '\|' + turn`，与 UI 的 `posKey()` 同一格式） |
| `dbIterDeep` 根循环 | 子节点状态提为 `const child`；在精确值 `v` 算出后、非胜分（`v < DB_MATE - 1000`）且 AI 档（`jitterTie && dbRepKeys.length > 0`）时：`const childKey = dbPosKey(child, 3 - who)`，统计它在 `dbRepKeys` 中出现 `seen` 次 → `seen >= 2`：`v = -250`（走完即第 3 次重现 → 直接和棋）；`seen === 1`：`v = v - 50`（走成第 2 次重现 → 再重复就判和） |
| `aiTurn` | `const st = this.st();` 之后 `dbRepKeys = this.posSeen.slice();`，`dbChooseAi(...)` 返回后立刻 `dbRepKeys = [];` |
| `posKey()` | 改为 `return dbPosKey(this.st(), this.turn);`（UI 记录与 AI 判重共用同一函数，保证键格式一致） |

- 语义：`seen >= 2 → v = -250` 让「会造成立即和棋的着法」排在所有评分高于 −250 的非重复着法之后；若其它着法更差（例如 −300 的败势），AI 仍会接受 −250 的和棋（和棋优于输棋）。`seen === 1 → v -= 50` 只是轻度劝退，避免 AI 主动把局面带回旧状态。胜分着法（`>= DB_MATE - 1000`，吃狮 / 入阵胜）不受罚。
- 仅 AI 档生效：`jitterTie = limitMs > 700` —— 普通 `dbIterDeep(st, who, 6, 800)`、困难 `dbIterDeep(st, who, 10, 1500)` 触发；提示 `dbIterDeep(st, who, depth, 700)` 为 `false`（不进惩罚分支），`dbEasyPick` 简单档不经过 `dbIterDeep`；自测中的搜索冒烟调用发生在 `aiTurn` 之外（`dbRepKeys` 为空数组）→ 原 11 项断言行为不变。
- 与 RC777/RC779 同分随机、RC779 全窗口精确值叠加：先精确求值、再对真同分 50% 随机、最后对重复局面着法施加惩罚；惩罚后的 `v` 参与同一比较与同分随机。

## 二、构建与最终包

- 构建（hvigor `--no-daemon --max-workers=1 assembleHap`；本轮命中增量缓存）：`BUILD SUCCESSFUL in 11 min 13 s 217 ms`（CompileArkTS 10 min 31 s 138 ms、PackageHap 11 s 958 ms、SignHap 16 s 394 ms；0 错误）；`arkts_check` GDobutsu.ets 0 错误；构建日志 `out/build780_run.log`。

- 最终包：`release/onemore-2.1.0-rc780-debug-signed.hap`，**1,042,349,389 B ≈ 994.06 MiB**（较 RC779 **+7,255 B**），SHA-256 `a5b0cab8d47562b769d95009ff1f729d84f866592cf397f42b56aa3de1d2fdb6`；版本 2.1.0 / versionCode 2100001、权限 3 条、440 款 / BOARD 48 / 32 语 / 100 成就 / 51 门禁不变。
- 验证瘦身副本 `out/rc780_slim_verify.hap` 885,314,088 B（去 33 文件 156,578,894 B；用后已删）。

## 三、真机验证（onemore_fold，RC780 瘦身验证副本）

- 设备：onemore_fold（2224×2496）安装 RC780 瘦身验证副本（先卸载旧装后 `hdc install` 86 秒；模拟器开机 121 秒，开机前关闭豆包桌面 / 残留 Edge）。
- **内置自测**：`DOBUTSUTEST PASS t1=true … t11=true ms=56 nodes=286 hintDepth=2 hardDepth=4`（11/11；搜索冒烟在 `dbRepKeys` 为空时运行，与 RC778 行为一致）。
- **修复前（RC778 同实验设置，`out/verify/rc780/autoplay_rc778_before_log.txt`）**：Python 参考模型当人类一方（开局 7→4 吃小鸡，之后固定策略：有手牌优先打入，否则 4 层 350ms 确定性搜索）、设备普通档 AI → 26 手（13 个人类回合）后 `DOBUTSU_END outcome=draw reason=repeat score=35 my=3 ai=3 hintsUsed=1 moves=26 hm=000 ha=101`；末段 AI 的狮子 3→1 / 1→3 来回走、人类 5→7 / 7→5 跟着重复直至三次重现和棋；AI 评分为 76–100 的平凡值、深度 3–5。
- **修复后（RC780，同一脚本同一人类策略，全新对局 2 局；`autoplay_rc780_run1_log.txt` / `autoplay_rc780_run2_log.txt`）**：

| 局 | 手数（人类回合） | 终局 | 关键日志 |
|---|---|---|---|
| run1 | 18 手（9） | **人类被将死 / 困毙，AI 胜** | `DOBUTSU_END outcome=lose reason=stuck_me score=20 my=2 ai=5 hintsUsed=0 moves=18 hm=000 ha=001`；AI 中后段 `depth=5 nodes=5248 value=16` → `depth=6 nodes=1523 value=1002` → `depth=5 nodes=3840 value=100000`（吃子升变）→ `depth=4 nodes=4736 value=100001` → `depth=4 nodes=5120 value=100003`（打入大象后成杀） |
| run2 | 18 手（9） | 同上 | `DOBUTSU_END outcome=lose reason=stuck_me score=20 my=2 ai=5 hintsUsed=0 moves=18 hm=000 ha=001`；AI 深度 4–6、节点最高 6016，同样给出 100000 / 100001 / 100003 杀棋分 |

  → 两局均在 18 手分胜负（不再出现 26 手三次重复和棋）；AI 从 RC778 的「平凡评分来回走」变为「全窗口精确值 + 重复惩罚下连续找到杀棋（Mate 分 100000+）并将死对方」；自动对弈每一手日志与参考模型状态 `logmatch=true`。
- 说明：本轮无界面 / 文案 / 注册表改动，未重跑 32 语矩阵；自动对弈「修复前」日志来自 RC778 第 53 轮同脚本同人类策略记录。
- 模拟器已停、瘦身副本已删、临时布局 dump 已清。

## 四、门禁、自检与文档

- `python tools/selfcheck_ai_guardrails.py` → **`RC780_GUARDRAIL_SELFCHECK PASS 121/121`**（原 120 + 新增 RC780 护栏：`dbRepKeys` 声明 / 6 处引用、`dbPosKey` 定义与 ≥3 处引用、`dbRepKeys = this.posSeen.slice();` 与 `dbRepKeys = [];`、`childKey = dbPosKey(child, 3 - who)`、`seen >= 2 → v = -250` 与 `seen === 1 → v = v - 50`、惩罚条件 `jitterTie && dbRepKeys.length > 0 && v < DB_MATE - 1000`、AI / 提示调用点（6,800 / 10,1500 / depth,700）不变；banner 更新）。
- `python tools/check_all.py` → **`GATES PASS 51/51`**。
- 文档同步：README 顶部 RC780 块（RC779 改为历史）、交付总览最新包与 RC780 行、最终验收最新补记、`交接-当前状态.md` 第 57 轮小节。
- 过程记录：自检护栏初写时把 `dbRepKeys` 最少出现次数写成 ≥7（实际 6 处：声明 / 惩罚条件 / 循环长度 / 循环下标 / slice / 清空）→ 改 ≥6 后 121/121。

- 提交并推送 `backup/hp-main-20261218`（`HEAD` 与 `git ls-remote` 一致、工作树干净；提交短哈希见 `out/rc780_round57_meta.json`）。改动：`GDobutsu.ets`（+`dbPosKey`/`dbRepKeys`、根循环惩罚、`aiTurn` 注入与清除、`posKey()` 委托）、`tools/selfcheck_ai_guardrails.py`（RC780 护栏 + banner）、新增 RC780 文档、README / 交付总览 / 最终验收 / 交接同步。
- 证据：`out/verify/rc780/autoplay_rc778_before_log.txt`、`autoplay_rc780_run1_log.txt`、`autoplay_rc780_run2_log.txt`、`rc780_meta.json`；`out/rc780_round57_meta.json`、`out/rc780_hap_info.json`、`out/rc780_gates.txt`、`out/rc780_selfcheck.txt`。

## 五、遗留

- 重复规避只作用于 **AI 档**（普通 800ms / 困难 1500ms）：若人类一方铁了心重复且 AI 无论怎么走都只能回到第 3 次重现，仍按规则判和（和棋判据不变）；简单档与提示档不读 `dbRepKeys`（提示保持确定性、简单档保持随机弱手）。
- 惩罚强度是启发式（第 3 次重现 → −250，第 2 次 → −50），未对着残局库 / 求解器校准；在「和棋优于败势」的残局里 AI 仍会接受 −250 的和棋（设计如此）。
- ~~自动对弈「修复前」对照来自 RC778 日志；RC780 跑了 2 局全新对局（均 18 手、AI 将死人类），样本仍小；困难档重复规避与提示不变仅以代码路径 + 自测 hardDepth=4 为据，未逐档抽样。~~ → **第 58 轮已补困难档与提示抽样**：困难档（1500ms）两局面 5/5 与 4/4 同应手（depth 5–6、6400–9984 节点、ms 1506–1535）、提示 3 次逐字一致（depth=2 nodes=20）——见 [RC780 补记](RC780-补记-动物将棋困难档全窗口与提示确定性真机抽样.md)。
- 完整 1.04GB RC780 包未在设备安装（仅瘦身副本 885,314,088 B）；本轮无 32 语 / 布局改动，未重跑矩阵；更小分辨率、翻译母语审校、三款新游戏接 LAN / 风格包等既有遗留不变。
- 既有大方向遗留不变：真机（非模拟器）性能、真实 GRAVITY 方向实机、LanLobby 房间行 / StatsCard 桌件真机展示、皮肤 / 风格包 / 端侧 AI / 周期任务、法诺罗纳 / 鬼手棋 / 克里比奇等新游戏。
- 磁盘：C 14.86 GB / D 17.61 GB（C 低于 20 GB 报告线；D 因构建继续回落，后续构建前请先清 `entry/build` 旧产物）。
