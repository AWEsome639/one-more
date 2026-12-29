# RC787：全语种资产覆盖审计（在架内容 0 缺口）—— 补全 2 行孤儿旧 id GAME_NAME（12 格）+ 新增 886 行全语护栏 + 真机占位页探针

> 2026-12-30 第 74 轮｜最终包 `release/onemore-2.1.0-rc787-debug-signed.hap` **1,043,517,726 B（995.18 MiB，较 RC786 +7,782 B）** / SHA-256 `c51d9f93ff6185bc72049a9c8aad54a0ea00eb4ca6f501b0865054959cf12ae2`；`BUILD SUCCESSFUL in 1 min 27 s 517 ms`（CompileArkTS 46 s 211 ms、PackageHap 12 s 890 ms、SignHap 16 s 558 ms；只改 `I18n.ets` GAME_NAME + 自检/文档）；442 款 / BOARD 50 / 32 语 / 51 门禁不变；瘦身验证副本 886,257,559 B（用后已删）。本轮先做只读全语种资产审计，再补掉审计里唯一的小缺口（2 条**孤儿旧 id** 行），并把「GAME_NAME / GAME_TAGLINE 全行全语覆盖」升为常设护栏。

## 一、全语种资产只读审计（本轮实测）

| 资产 | 规模 | 语种覆盖 | 缺口 |
|---|---|---|---|
| `I18n.ets` EXTRA | 584 行 | 30 目标语（zh-Hant 走 toTrad） | **0**（RC786 已清零） |
| `I18n.ets` GAME_NAME | 444 行 | 30 目标语（zh 源；zh-Hant 走 toTrad，显式列可选） | 修复前仅 2 行 × 6 语 = **12 格**：`life`、`sieve` 缺 nl/pl/hi/tr/id/vi；其余 442 行齐全 |
| `I18n.ets` GAME_TAGLINE | 442 行 | 同上 | **0** |
| `GameI18n.ets` DICT | 7,307 行 | 31 语列（en + zh-Hant + 29） | **0** |
| `GameHowTo.ets` HOW_TO | 442 块 × 4 段 | 31 语存储（zh + 29 + en；zh-Hant 走 toTrad） | **旧欠账**：`id` 53 款、`vi` 53、`hi` 49、`ja` 38、`ru` 35 缺该语 HowTo 块（约 228 块）；`check_howto_langs` 报每款 ≥26 语（under12=0）；`check_howto_untranslated` fr/de 同文 0 |

- **关键结论**：在架 442 款游戏的实际可见资产中，**除 HOW_TO 5 个语种的旧游戏欠账外，本轮审计未发现任何可见缺口**；`GAME_NAME` 的 2 行缺口是**未注册旧 id 的孤儿行**：`life`、`sieve`（gameName 只按注册表游戏 id 调用）。注册表 442 个 id 中真正对应的是 `life_game`（生命游戏，Conway's Life）与 `sieve_visualizer`（筛法可视化）——它们的 GAME_NAME 与 GAME_TAGLINE 30 语原本齐全。
- `GAME_NAME` 444 行 = 442 游戏 + 孤儿 `life`、`sieve`（无对应 registry 条目）；`GAME_TAGLINE` 442 行 = 恰好 442 游戏。

## 二、本轮改动（`entry/src/main/ets/core/I18n.ets` + 自检）

- 给孤儿行补齐 12 格（`life` → nl `Spel van het leven` / pl `Gra w życie` / hi `जीवन का खेल` / tr `Yaşam Oyunu` / id `Permainan Kehidupan` / vi `Trò chơi sự sống`；`sieve` → nl `Zeef van Eratosthenes` / pl `Sito Eratostenesa` / hi `इरेटोस्थनीज़ की छलनी` / tr `Eratosthenes Kalburu` / id `Saringan Eratosthenes` / vi `Sàng Eratosthenes`）。**诚实说明**：这 2 行是孤儿旧 id、用户不可见，本轮不将其宣称为线上修复；若未来重新启用旧 id 可直接用名，也可在后续清理中移除。
- **RC787 自检护栏**（`tools/selfcheck_ai_guardrails.py`）：解析 `I18n.ets` 的 `GAME_NAME` 与 `GAME_TAGLINE` 全部行（444 + 442 = **886 行**），断言每行都含 29 个存储语种列（zh-Hant 除外，走设计回退）、gap 格数 = 0、行数 ≥880，并抽验 7 个新译值；banner → `RC787_GUARDRAIL_SELFCHECK`。自检项数 127 → **128**。
- 写入后复核：GAME_NAME/GAME_TAGLINE 886 行 × 29 列 **0 缺口**；registry 查询确认孤儿行仅 `life`、`sieve`。
- 门禁/静态：`arkts_check` I18n.ets 0 错误；**`GATES PASS 51/51`**；**`RC787_GUARDRAIL_SELFCHECK PASS 128/128`**。

## 三、真机探针（onemore_fold，RC787 瘦身副本；reset 开机 180 s、安装 109 s；临时 2048MB + memwatch）

- 脚本 `out/verify/rc787b/title_verify.cjs`：分别以 `--ps lang <l> --ps gameId life|sieve` 冷启动 6 次（hi/pl/id × life；tr/nl/vi × sieve），dumpLayout 检查标题是否出现新译名。结果 `title_verify.json`：**6/6 `hit=false`**——全部落在「即将推出」占位页（本地化文案：hi「यह आ रहा है」、tr「Bu yolda」、pl「Ta jest w drodze」、nl「Deze is onderweg」、id「Yang ini sedang dalam perjalanan」、vi「Cái này đang được phát triển」，页面还含对应语的「怎么玩 / 提示 / 换一款」等）。
- 该结果与注册表核对一致：`life`/`sieve` 不是已注册 gameId（真实游戏 id 为 `life_game`/`sieve_visualizer`），因此 12 格新名在用户界面不可见，仅作为孤儿数据完整化 + 护栏。顺带验证「即将推出」占位页在 6 个语种下均正常本地化渲染。
- 环境：收尾停守护/模拟器（emu=0）、从 `.bak-before-rc787b-2048` 恢复 `hw.ramSize=3072` 并删备份、删瘦身副本与 `_cur.json` 临时文件。**磁盘：C 10.11 GB / D 10.65 GB**（D 因构建+模拟器从 11.63 降至 10.65；仍 <20 GB 报告线）。

## 四、遗留（本轮更新）

- **HOW_TO 旧欠账——已于 RC788（第 75 轮）全部清零**：`id` 53 / `vi` 53 / `hi` 49 / `ja` 38 / `ru` 35 缺块（228 块 / 696 段）+ 29 块错条数旧译（tr 13 / pl 9 / nl 2 / ar 1 + id 2 / hi 1 / ja 1）已全部补译/刷新，`GameHowTo.ets` 442 块 × 31 语列 13,702 数组条数全部一致、`tipsForLang` 全语种零英文回退，并加入常设护栏 `RC788_GUARDRAIL_SELFCHECK PASS 129/129`；详见 `docs/RC788-HOW_TO全语种零回退-257块补齐-442块×31语条数一致与真机指南页验证.md`。
- 孤儿 GAME_NAME 行 `life`/`sieve` 是否清理或保留待定（本轮选择补齐并纳入护栏）。
- 真机仍未触发：Onitama 的 pass（无子可动换牌）、流之道胜、三次重复 / 80 半回合和棋；「提示」禁用态无 toast（设计待定）；首启折叠行为；译文未母语审校；完整 1.04 GB 包未装设备。
- **磁盘 C 10.11 GB / D 10.65 GB（<20 GB 报告线，重活前先整理；候选：C 上旧模拟器实例 onemore7/8/9/tv 约 16.8 GB 待奥森定夺）**；既有大方向遗留不变（真机性能、GRAVITY/LanLobby/StatsCard 真机展示、皮肤/风格包/端侧 AI/周期任务、克里比奇等候选新游戏）。
