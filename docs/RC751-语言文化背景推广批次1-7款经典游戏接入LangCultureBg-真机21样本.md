# RC751：语言文化背景推广批次 1 —— 7 款经典游戏接入 `LangCultureBg`（18 语背景自动切换，真机 21/21）

> 2026-12-27 凌晨｜起点为已验证的 RC750（`118aad44`，语言文化背景 18 语全覆盖 + 猜球竖切片）。本轮把 `LangCultureBg.art(...)` 推广到 RC746 批次的 **7 款经典游戏**：GBlackjack、GFarkle、GGoFish、GMonty、GVideoPoker、GRps、GShutBox。7 款背景层原样改接助手后，按当前 App 语言自动切到 18 语各自的文化背景（全部 18 语均有专属图）；透明度因文化图已预淡化同步改为深 0.16 / 浅 0.62；每款 `aboutToAppear` 加 `LANGBG` 日志（`game=<id> lang=<lang> art=<tag>`）。文案/按钮/规则/DICT/AI/计分/状态机全部未改。**接入 `LangCultureBg` 的游戏累计 8 款**（猜球 + 7 款），其余 18 款背景化游戏仍显示各自游戏插画（待后续批次）。

## 一、最终包与构建

- 起点 HEAD `118aad441c2e08f6b34c0d8cb45a2f5303ef8be5`（RC750，clean）。旧包 RC750：263,203,732 B，SHA `2ba4ff1c…cc9a506`。
- 最终 [onemore-2.1.0-rc751-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc751-debug-signed.hap>)：**263,210,355 B ≈ 251.01 MiB**，SHA-256 **`722c8fc0cbd32b1835f623061321400be67b450eb8e93715b979b5e78c416d2d`**，release 与 entry 同 SHA，较 RC750 **+6,623 B**。
- 构建：`HVIGOR_EXIT=0`，`BUILD SUCCESSFUL in 10 min 34 s 240 ms`（03:59:19.34→04:09:58.08，10 分 38.7 秒）。onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798315958075`。

## 二、改动（8 个文件）

- **7 款游戏文件**（每款 5 处机械变换，逐文件脚本校验：括号 +1 对（新增 import）平衡、`Image(LangCultureBg.art($r(原图)))` 恰 1、旧裸 `Image($r(原图))` 0 残留、新透明度样式 1、旧 `0.10 : 0.14` 0 残留、`RC751：`/`RC746：` 注释各 1、import 1、`LANGBG` 日志 1）：

| 游戏 | gameId | 原图资源 | 保留条件 / 结构 |
|---|---|---|---|
| GBlackjack | blackjack | blackjack_seal_pups_cards_art | `Stack(Alignment.Center)` 根、原 `if (this.demoId < 0 && this.autoId < 0)` |
| GFarkle | farkle | farkle_ducklings_six_dice_art | 同上 |
| GGoFish | go_fish | go_fish_penguins_fishing_art | 保留 `if (this.handP.length <= 12)`（手牌多时背景仍让位） |
| GMonty | monty_hall | monty_hall_goats_three_doors_art | `Stack(Alignment.Center)` 根、原 demo/auto 条件 |
| GVideoPoker | video_poker | video_poker_peacock_chicks_cards_art | 同上（Canvas 区仍不透明，背景在四周可见） |
| GRps | rps | rps_puppies_play_art | 同上 |
| GShutBox | shutbox | shutbox_hedgehogs_dice_box_art | 同上 |

  - 每款：①GameI18n import 之后加 `import { LangCultureBg } from '../core/LangCultureBg';`；②Stack 首部在 `// RC746：` 前加 `// RC751：语言文化背景推广批次1——…`；③`Image($r('app.media.<asset>'))` → **`Image(LangCultureBg.art($r('app.media.<asset>')))`**；④背景层样式 `opacity(this.theme.isDark ? 0.10 : 0.14)` → **`opacity(this.theme.isDark ? 0.16 : 0.62)`**；⑤`aboutToAppear(): void {` 首行加 `console.info('LANGBG game=<id> lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());`（真机可复算日志）。
- **`tools/selfcheck_ai_guardrails.py`**：
  - RC730 循环：4 个表项（VideoPoker/Blackjack/Farkle/ShellGame）现已全部接入 → `gi` 查找/计数统一为 `Image(LangCultureBg.art($r('app.media.<asset>')))`；样式字面量 0.10:0.14 → 0.16:0.62；
  - RC729 循环：按 gfile 分流——GMastermind/GMathGuess 仍验旧裸图 + 0.14 样式；GoFish/Monty/Rps/ShutBox 验包裹图 + 0.62 样式（其余未接入的旧表项维持旧 Contain 分支）；
  - 7 处定制断言更新：`shutbox_labels`/`farkle_labels`/`monty_source_738`/`gofish_source_742`（图 + 样式）、`monty_runtime_739`/`videopoker_labels`/`blackjack_labels`（图）；
  - RC746 护栏：`img` 改为包裹形态、`rc745_bg` 改 `rc751_bg`（0.16/0.62）、加 `RC751：` 注释与 import 断言；
  - 新增 **RC751 护栏**：7 款逐一核对 import/RC751/RC746 注释各 1、包裹图 1 且裸图 0、`rc751_bg` 1 且旧 opacity 0、对应 `LANGBG game=<id>` 日志语句 + `aboutToAppear` 存在、`Stack(Center)` 根 1。总检查 **93→94**，横幅 `RC751_GUARDRAIL_SELFCHECK`。
- 未改：任何文案/按钮/规则/DICT/AI/计分/状态机/演示逻辑；18 张文化背景图与 `LangCultureBg.ets` 未改；累计原生游戏插画 24/24、背景化 26/26 不变。

## 三、真机冒烟（onemore7；7 款 × 浅色 ja/ar + 深色 fr = 21 样本）

驱动 `out/rc751_smoke.cjs`（part1 `light×ja/ar` 14 样本、part2 `dark×fr` 7 样本）：冷启动 `--ps gameId <id> --ps lang <lang> --ps theme light|dark --ps diff easy`，等「大背景 Image（≥800×1200）+ 按钮 ≥1」就绪（这 7 款无自动演示），dumpLayout + screenCap，并读 `hilog -x | grep LANGBG | tail -n 1` 同时解析 `game=<id>` 与 `art=<tag>` 核对「日志游戏 == 目标游戏 && art == 当前语言」。

- **21/21 `ready=true`、21/21 `match=true`（logGame 与 art 均匹配）、21/21 `bigOk`**（`out/verify/rc751_smoke/summary.json` = part1+part2）：
  - 浅色 ja × 7：blackjack/farkle/go_fish/monty_hall/video_poker/rps/shutbox → `art=ja` 全对，背景层 `[60,413][1020,2123]`（960×1710）eq=true；
  - 浅色 ar × 7：→ `art=ar` 全对，背景层 `[60,416][1020,2124]` eq=true（RTL 布局 y 偏移 3px，仍 `bounds===origBounds`）；
  - 深色 fr × 7：→ `art=fr` 全对，背景层 `[60,403][1020,2113]` eq=true。
- 按钮数：blackjack 5、farkle 4、go_fish 9、monty_hall 5、video_poker 4、rps 4、shutbox 3（与 RC746 一致）。
- 21 张截图 SHA 全部互异（编码字节数 1,336,574 / 1,983,131 / 2,024,559 三组属编码现象）；背景区角采样亮度 浅 236.6–245.2 / 深 37.3（`lumina.json`）。
- 目视 4 张：`light_blackjack_ja.png`（和风海浪/富士山在顶缘与底部、手鞠球/折纸鹤/麻叶纹在下缘，中央纸牌 Canvas 仍干净，日文清晰）、`light_go_fish_ja.png`（同款和风背景围绕手牌区，紫色卡牌/文字清晰）、`light_monty_hall_ar.png`（RTL 正常：沙丘棕榈+角部星纹+底部蔓藤与咖啡壶，阿语清晰）、`dark_rps_fr.png`（深色 0.16 下薰衣草田/鸢尾/可颂隐约可见，法文标题与三按钮清晰）。其余 17 张仅程序冒烟，未逐张目视。
- 自检 **94/94 PASS**、门禁 **51/51 PASS**、AICHECK **57/57**（ADVISORY_INLINE 3/3），I18N keys 7180/placeholderKeys 2036 不变。

## 四、边界与后续

- 本轮真机只抽 3 语（ja/ar 浅色、fr 深色）× 7 款：其余 15 语 × 7 款未逐一实拍（18 语分支与 18 张图由自检护栏静态保障，猜球已在 RC750 做过 18 语浅色矩阵）；展开规则/演示/结算等状态未验；横屏/折叠/矮屏未验；对比度仅目视未逐像素数值测量。
- **剩余 18 款背景化游戏未接入 `LangCultureBg`**：RC745 批 11 款（Chopsticks/Yote/Wythoff/Euclid/Hearts/Grundy/Goofspiel/LiarsDice/Kayles/Treblecross/Pig）、RC747 批 6 款（KnightsKnaves/Pataxx/GPGobblet/Pente/MathGuess/Mastermind）、GMemory（仅 styView 粉彩三风格分支，需单独处理）。这些游戏目前仍显示各自游戏插画（原透明度）。
- 文化图仍仅浅色版（深色同图 0.16 叠加）；后续：其余 18 款分批接入并抽语复验；18 语深色专属版文化图；逐语微调透明度；多游戏 18 语全矩阵。
