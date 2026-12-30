# RC789：新游戏 #444 克里比奇 Cribbage —— 2 人 6 张牌计分牌戏（凑 15 / 对子 / 顺子，先到 121 分），443 款 / CLASSIC 60 / 32 语

> 2026-12-30 第 76 轮｜最终包 `release/onemore-2.1.0-rc789-debug-signed.hap` **1,044,343,555 B（995.96 MiB，较 RC788 +520,820 B）** / SHA-256 `10a7d6363686018defb8617ee7c7319cf0258f01bed9a16f944cf1dfff23a83c`；最终构建 `BUILD SUCCESSFUL in 18 min 16 s 165 ms`（CompileArkTS 17 min 22 s 327 ms、PackageHap 13 s 553 ms、SignHap 13 s 772 ms）；**443 款 / BOARD 50 / CLASSIC 60 / 32 语 / 100 成就 / 51 门禁**。

## 一、规则（本应用明确边界）

- **牌与发牌**：52 张牌（♣♦♥♠，A=1，2–9 按点数，10/J/Q/K=10）；牌号 = 花色 × 13 + (点数 − 1)。每手双方各发 6 张，各弃 2 张暗牌进**庄家的 crib**（共 4 张），翻 1 张起始牌；起始牌是 J 时庄家立即得 2 分（heels）。**首手电脑坐庄**（你是非庄家，先出牌、先计分），之后每手轮换庄家。
- **出牌（pegging）**：非庄家先出，轮流打出一张牌使累计 ≤ 31：凑 15 得 2；正好 31 得 2；对子 2（三张 6、四张 12）；顺子按张数（3-3-4-5 双顺 6、3-3-4-4-5 三顺 12 等，按尾段最长连续点数 × 重数）；无牌可出喊 Go，对方继续出；双方都出不了时最后出牌者得 1 并清零续打。
- **计分（show）**：依次为 非庄家手牌 → 庄家手牌 → 庄家 crib（4 张 + 起始牌）：凑 15 每组 +2、对子 +2、顺子 长度 × 重数、同花（手牌 4 张同花得 4，含起始牌 5；crib 只算 5 张同花）、nobs（手牌 J 与起始牌同花色 +1，crib 不计）。计分途中有人到 121 分立即结束。
- **胜负**：先达到或超过 121 分者胜，无平局。
- **难度**（`GameDiff.of('cribbage')`；只影响电脑决策与提示次数，AI 只读自己手牌与公开牌，不作弊）：简单 = 随机合法弃牌/出牌，提示 3 次；普通 = 期望手牌值（46 张未见起始牌平均）+ crib 启发式弃牌、贪心凑点，提示 2 次；困难 = 同普通弃牌 + 对手一手反制风险评估，提示 1 次。提示 = 同困难策略。
- **得分**：胜 100 / 负 20，每提示 −5，最低 20。
- **日志**：`CRIB_START / CRIB_HAND / CRIB_DISCARD / CRIB_CUT / CRIB_PLAY / CRIB_GO / CRIB_GO_POINT / CRIB_SHOW / CRIB_HINT / CRIB_END / CRIBTEST`。**自测**：`CRIBTEST t1..t8`（牌值/标签、29 分手/双顺/四张/零分手/手牌向量、同花/crib 同花/nobs、凑点（15、31、双顺、中段顺、31+三张、四张、9-3-4-5）、难度提示与得分、弃牌/出牌合法性与确定性、5 局整局模拟、31337 可复现）。

## 二、交付数据

| 项 | 值 |
|---|---|
| 新游戏文件 | `entry/src/main/ets/games/GCribbage.ets` 995 行 / 50,171 B（原创规则引擎 + 三档 AI + 提示 + 自测） |
| 注册表 | `GameRegistry.ets` +1 行：`id: 'cribbage'`，CLASSIC 59→60，BOARD 50 不变，443 款；icon 🃏，Palette.orange，Difficulty.NORMAL，baseXp 16 |
| 接线 | `GameIcons.ets` case cribbage → `gico_cribbage`；`IconTint.ets` case cribbage → `#CDAA7F`（cases 442→443）；`GameHost.ets` import GCribbage + 内容高游戏判定 + 渲染分支 |
| 名称/标语 | `I18n.ets` GAME_NAME / GAME_TAGLINE 各 +1 行 `cribbage`（各 31 语列：en + 30 译文，含 zh-Hant）；GAME_NAME 总 444 行、GAME_TAGLINE 444 行（含 2 行孤儿 life/sieve 不变） |
| 界面字典 | `GameI18n.ets` DICT +36 新行 × 31 语列（含 `规则：52 张牌…` 长文与 `选 2 张牌丢进 crib` 等）；另 **9 个通用键复用既有 31 语行**（你 / 电脑 / 提示 / 重开 / 怎么玩 / 下一局 / 你的手牌 / 电脑赢了，再来一局试试？ / 提示次数用完了，靠你自己啦！），不重复添加 |
| 规则页 | `GameHowTo.ets` 新增 `cribbage` 块：31 语种数组 × 3 段 = 93 段（zh + en + 29 存量语，zh-Hant 走 toTrad） |
| 图标 | `entry/src/main/resources/base/media/gico_cribbage.png` 256×256 RGBA 172,852 B sha256 `3011457d719c4f7a39dc789c2fb02e4fd3c7a4e7c06562300b3abf8dd558842b`；`assets/rc789_cribbage/`（icon_raw_1024.png 3,123,832 B / icon_src_1024.png 2,250,557 B / PROVENANCE.json，tint `#CDAA7F`，圆角半径 224） |
| 翻译源包 | `out/cribbage_i18n/`：`source_pack.json` + `out/<lang>.json` 30 语（ar cs da de el es fa fi fil fr he hi id it ja ko mr ms nb nl pl pt ro ru sv tr uk ur vi zh-Hant）；`validate.cjs`（修正 ko 误报：对 ko 放行 Hangul、仍禁汉字/假名后 30/30 0 errors）→ `merge.cjs` 合并（备份 `before/*.before-rc789`） |

## 三、自检 / 门禁

- 自检新增 **RC789 护栏**：`GCribbage.ets` 引擎/自测/接线断言（21 串，含 `pquad.pairsPts === 12 && pquad.fifteen === 0 && pquad.total === 12`）、`GameRegistry` 443 款 / CLASSIC 60 / BOARD 50、`IconTint` 443 例 + `#CDAA7F`、`GameIcons`/`GameHost` 接线、`I18n` 两行 31 列、`GameI18n` 36 新键 + 9 复用键各 31 列、`GameHowTo` 31 语 × 93 段、图标字节/sha256/PNG 尺寸/PROVENANCE；旧护栏计数适配（RC784 442→≥442，RC788 442→443 与 13,702→13,733）；banner 改 `RC789_GUARDRAIL_SELFCHECK`。
- 结果：**`RC789_GUARDRAIL_SELFCHECK PASS 130/130`**；**`GATES PASS 51/51`**；`arkts_check` 8 个改动文件 0 错误（修正后 `GCribbage.ets` 单文件 0 错误）。

## 四、参考原型复核（`out/verify/rc790/`）

- `cribbage_ref.py` 复跑：SCORING fails **0**（29 手、双顺、三顺、DD、四张、同花/crib 同花、nobs、零分手搜索找到 ♣A ♣2 ♣6 ♦10 + ♣J）；PEGGING 1 fail = **参考测试自身写错**（`31+triple` 期望非尾随 10 的三联对子；10,10,10,A 的最后一张是 A，对子应为 0、total=2）——**ArkTS 自测 `p31b`（pairsPts=0, total=2）是对的**。
- `cribbage_sim.py` 复跑：300 局全部终局（无死局）｜wins my/ai **141:159**｜平均 8.9 手（min 5、max 11）｜终分平均 124.5（max 141）；简单档 AI vs 普通玩家 **2:98**（明显弱）；seed 12345：7 手 121-112。

## 五、真机验证（onemore_fold，32 语浅/深矩阵 + 完整对局探针）

- 环境：`config.ini` 备份 `config.ini.bak-before-ram2048-20261230` → 临时 `hw.ramSize=2048`；reset 开机 210 s（重建后 coldboot 131 s）；安装瘦身副本（`rc789_slim_verify.hap` 886,961,614 B，剥 `sourceMaps.map`/3 个 ambient wav/29 个额外深色语种背景共 33 文件 156,912,526 B）52 s（重装先 `hdc uninstall` 再装 69 s，旧 `install -r` 因 /data 空间不足 code:9568288 失败）。验后：停模拟器、`hw.ramSize=3072` 已恢复、瘦身副本已删（`cleanup-20261230g.json`）。
- **发现并修掉 1 个自测断言错**：首个 HAP（1,044,343,554 B / sha `3b4b70f0…`）真机 `CRIBTEST self=FAIL t4=false`——`pquad` = 出牌 5,5,5,5（累计 20）被误断言 `fifteen===1 && total===14`；按规则累计 20 没有十五，应为 `fifteen===0 && total===12`（参考原型该用例只断言 pairsPts=12）。修正 `GCribbage.ets` 该断言 → `arkts_check` 0 错 → 增量重建 `18 min 16 s 165 ms` → 最终 HAP。**如实记录：首包自测失败、重建后通过**。
- **完整对局探针**（`out/verify/rc789/crib_drive.py`，zh 浅色 `zh_light4`）：启动 `aa start … --ps lang zh --ps theme light --ps gameId cribbage` → 标题/标语命中（name=True tagline=True）；`CRIBTEST self=PASS t1..t8`（sims `12345:109-126@9 777:123-115@8 1:131-104@9 42:84-127@10 2026:97-130@5`）；**提示** `CRIB_HINT phase=discard cards=47,31 hintsLeft=1`（按钮变「提示 (1)」）；**弃牌** ♦Q♦K → `CRIB_DISCARD who=0 cards=24,25 keep=47,31,10,42` → AI 弃牌 `keep=36,43,19,5` → `CRIB_CUT card=28 rank=3 suit=2 heels=0 dealer=1`；**凑点** 5 轮交互走完（`CRIB_PLAY who=0/1 …`、`CRIB_GO_POINT`、到 31 清零）；**计分** `CRIB_SHOW step=1 who=1 crib=0 pts=8 fif=4 run=3 nobs=1`、`step=2 crib=1 pts=0`（3 次计分点按 → 下一手）；**下一手** `CRIB_HAND n=2 dealer=0 cards=6,1,19,49,8,46 score=4-14`；**重开** `CRIB_START seed=513683581 → 3504421771`；4 张截图（initial/peg/show(第 2 手)/restart）。首轮探针曾卡死：驱动 `card_buttons()` 未要求 `clickable`，恰好 seq 只剩 1 张牌时把「已打出的牌」文字当可点按钮 → 修驱动（require clickable）后 69 s 全通。
- **32 语浅/深矩阵**（`out/verify/rc789/crib_matrix.py` + `crib_expected.json`）：32 语 × 12 键（title / tagline / status / btnHint / btnRestart / howto / you / ai / target / dealer / count / crib）全真机文本命中；**浅色 32/32、深色 32/32**（384 格 × 2 全中；64 张截图共 11,510,921 B，最小 159,310 B）。期望文本的 9 个复用键取 **GameI18n 实际 DICT 行**（如 ja 重开=リスタート、电脑=相手；fr 你=Toi；es 电脑=Máquina），36 个新键取克里比奇翻译包。首轮用翻译包值去比 9 个复用键时 8 语 miss（ja/ko/fr/de/es/it 等），换实际 DICT 后 32/32。

## 六、磁盘与清理

- 首建后 D 8.64 GB（<10GB）→ 回执 + 删 `entry/build` 两个可再生构建输出 HAP（1,044,343,554 + 1,043,855,816 = 2,088,199,370 B，`cleanup-20261230f.json`）→ D 11.37 GB；验后删瘦身副本 886,961,614 B（`cleanup-20261230g.json`）。
- 验证后 **C 8.02 GB（<10GB）**：主因模拟器 `userdata.img.qcow2` 1.74 GB（onemore_fold，未删）；**D 11.36 GB**。两条回执均写入 `C:\dsh-work\回执\_NOW.txt`。release/ 历年旧包（约 29.74 GB）未获奥森同意，未删。
- 构建期间：CPU 满载 + 主机换页严重（页面文件用到 8 GB），首轮 CompileArkTS 48 min 55 s；期间用 `memwatch789.ps1` 定期 Trim DSH 工作集把空闲内存从 1.4 GB 拉回 2.5–3 GB；重建时先停模拟器让路（17 min 22 s）。

## 七、遗留

- 新译 30 语（名称/标语/HowTo/36 字典键）未经母语审校；9 个复用键沿用全局旧译文（与本游戏翻译包用词不一致，属设计内）。
- 真机探针只走完第 1 手全流程 + 第 2 手开局 + 重开；未在真机把整局打到 121 分（终局/计分由自测 t7/t8 模拟 6 局覆盖：300 局原型模拟全终局）。
- 既有遗留不变：C/D 紧（C 8.02 GB / D 11.36 GB）；release/ 59+ 旧包 29.74 GB 清理待奥森；GAME_NAME 孤儿行 life/sieve 待定；ur 深色首启底部按钮出屏是否调布局待定；Onitama pass/流之道/和棋未真机触发；提示禁用无 toast；首启折叠；完整 1.04GB 包未装设备。