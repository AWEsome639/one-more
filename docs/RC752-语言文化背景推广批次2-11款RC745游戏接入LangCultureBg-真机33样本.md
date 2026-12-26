# RC752：语言文化背景推广批次 2 —— 11 款 RC745 游戏接入 `LangCultureBg`（18 语背景自动切换，真机 33/33）

> 2026-12-27 凌晨｜起点为已验证的 RC751（`2bec5adb`，批次 1：7 款接入）。本轮把 `LangCultureBg.art(...)` 推广到 RC745 批次的 **11 款** Scroll 根游戏：GChopsticks、GYote、GWythoff、GEuclid、GHearts、GGrundy、GGoofspiel、GLiarsDice、GKayles、GTreblecross、GPig。每款同样 5 处机械变换（import / RC752 注释 / 包裹 Image / 透明度 0.16/0.62 / `LANGBG` 日志）；`if (!this.showHelp)` 隐藏、`Stack(Alignment.Top)` 结构、文案/按钮/规则/DICT/AI/计分/状态机全部未改。**接入 `LangCultureBg` 的游戏累计 19 款**（猜球 + RC751 的 7 款 + 本批 11 款）；剩余 7 款（RC747 批 6 款 + GMemory）待后续批次。

## 一、最终包与构建

- 起点 HEAD `2bec5adb839b89ed72b5e90e864bea7adc4ea3e4`（RC751，clean）。旧包 RC751：263,210,355 B，SHA `722c8fc0…16d2d`。
- 最终 [onemore-2.1.0-rc752-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc752-debug-signed.hap>)：**263,212,018 B ≈ 251.01 MiB**，SHA-256 **`32ac23bbaca1748f70d70bb4590fff57211dc348cef82f02c1df43ec51f5db60`**，release 与 entry 同 SHA，较 RC751 **+1,663 B**。
- 构建：`HVIGOR_EXIT=0`，`BUILD SUCCESSFUL in 11 min 7 s 456 ms`（04:24:29.61→04:35:40.88，11 分 11.3 秒）。onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798317512755`。

## 二、改动（12 个文件）

- **11 款游戏文件**（每款 5 处机械变换，逐文件脚本校验：括号 +1 对（import）平衡、`Image(LangCultureBg.art($r(原图)))` 恰 1、旧裸图 0、新透明度样式 1、旧 `0.10 : 0.14` 0、`RC752：`/`RC745：` 注释各 1、import 1、`LANGBG` 日志 1）：

| 游戏 | gameId | 原图资源 | 保留条件 / 按钮数 |
|---|---|---|---|
| GChopsticks | chopsticks | chopsticks_buddies_art | `if (!this.showHelp)` 隐藏；按钮 4 |
| GYote | yote | yote_lion_cubs_gold_violet_beads_art | 同上；3 |
| GWythoff | wythoff | wythoff_frog_pebbles_art | 同上；9 |
| GEuclid | euclid | euclid_squirrels_berries_art | 同上；6 |
| GHearts | hearts | hearts_bunny_bear_hearts_art | 同上；16 |
| GGrundy | grundy | grundy_strategy_friends_art | 同上；12 |
| GGoofspiel | goofspiel | goofspiel_cat_bidders_art | 同上；8 |
| GLiarsDice | liars_dice | liars_dice_raccoon_star_cups_art | 同上；9 |
| GKayles | kayles | kayles_mouse_bowlers_art | 同上；28 |
| GTreblecross | treblecross | treblecross_chick_trio_art | 同上；15 |
| GPig | pig | pig_dice_friends_art | 同上；5 |

  - 每款：①`GameI18n` import 后加 `import { LangCultureBg } from '../core/LangCultureBg';`；②`// RC745：` 之前加 `// RC752：语言文化背景推广批次2——…`；③`Image($r('app.media.<asset>'))` → **`Image(LangCultureBg.art($r('app.media.<asset>')))`**；④`opacity(this.theme.isDark ? 0.10 : 0.14)` → **`0.16 : 0.62`**；⑤`aboutToAppear` 首行加 `console.info('LANGBG game=<id> lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());`。
- **`tools/selfcheck_ai_guardrails.py`**：
  - RC718（Chopsticks）3 行断言改包裹图 + 0.16:0.62；RC725（Grundy）find/count 改包裹图、样式 0.62；RC726（Pig）同；
  - RC727 循环（Goofspiel/Kayles/Treblecross/Hearts/Wythoff/Euclid 6 款全接入）：`gi` 与 count 统一包裹图、样式字面量 0.16:0.62；
  - RC728 循环：LiarsDice/Yote 改包裹图 + 0.62；4 款微缩徽章（KnightsKnaves/Pataxx/PGobblet/Pente）仍验裸图 + `rc747_bg`（0.12）；
  - RC741 Goofspiel 断言：样式 0.62 + 包裹图；RC745 护栏：`img` 改包裹形态、`rc745_bg`→`rc751_bg`、加 `RC752：` 注释与 import 断言（`rc745_bg` 定义保留给尚未接入的 MathGuess/Mastermind；`rc751_bg` 定义上移到 `rc745_bg` 之前避免局部变量先引用）；
  - 新增 **RC752 护栏**：11 款逐一核对 import/RC752/RC745 注释各 1、包裹图 1 且裸图 0、`rc751_bg` 1 且旧 opacity 0、对应 `LANGBG game=<id>` 日志 + `aboutToAppear`、`Stack(Top)` 1。总检查 **94→95**，横幅 `RC752_GUARDRAIL_SELFCHECK`。
- 未改：文案/按钮/规则/DICT/AI/计分/状态机/演示逻辑；`LangCultureBg.ets` 与 18 张文化背景图未改；累计原生游戏插画 24/24、背景化 26/26、文化背景图 18/18 不变。

## 三、真机冒烟（onemore7；11 款 × 浅色 ja + 浅色 ar + 深色 fr = 33 样本）

驱动 `out/rc752_smoke.cjs`（part1 `light×ja` 11、part2 `light×ar` 11、part3 `dark×fr` 11）：冷启动 `--ps gameId <id> --ps lang <lang> --ps theme light|dark --ps diff easy`，等「大背景 Image + 按钮 ≥1」就绪，dumpLayout + screenCap，并读 `hilog -x | grep LANGBG | tail -n 1` 同时核对 `game=<id>` 与 `art=<tag>`。

- **33/33 `ready=true`、33/33 `match=true`（logGame 与 art 均匹配）、33/33 `bigOk`**（`out/verify/rc752_smoke/summary.json`）：
  - 浅色 ja × 11：全部 `art=ja`，背景层 `[60,413][1020,2123]`（960×1710）eq=true；
  - 浅色 ar × 11：全部 `art=ar`，背景层 `[60,416][1020,2124]` eq=true（RTL）；
  - 深色 fr × 11：全部 `art=fr`，背景层 `[60,403][1020,2113]` eq=true。
- 按钮数：chopsticks 4、yote 3、wythoff 9、euclid 6、hearts 16、grundy 12、goofspiel 8、liars_dice 9、kayles 28、treblecross 15、pig 5（与 RC745 一致）。
- 33 张截图 SHA 全部互异（编码字节数 1,878,821 / 1,918,966 / 1,949,853 三组属编码现象）；背景区角采样亮度 浅 235.9–245.2 / 深 37.3–61.6（`lumina.json`）。
- 目视 3 张：`light_hearts_ja.png`（和风海浪/富士山在标题与牌区后、麻叶纹/手鞠球/折纸鹤在底部按钮后，日文与 16 个按钮清晰）、`light_pig_ar.png`（RTL 正常：沙丘棕榈+星纹角饰+蔓藤+咖啡壶，阿语清晰）、`dark_pig_fr.png`（深色 0.16 下薰衣草田/鸢尾/可颂隐约可见，法文清晰）。其余 30 张仅程序冒烟，未逐张目视。
- 自检 **95/95 PASS**、门禁 **51/51 PASS**、AICHECK **57/57**（ADVISORY_INLINE 3/3），I18N keys 7180/placeholderKeys 2036 不变。

## 四、边界与后续

- 真机只抽 3 语（ja/ar 浅色、fr 深色）× 11 款：其余 15 语 × 11 款未逐一实拍（18 语分支与 18 图由自检护栏静态保障；猜球已做 18 语浅色矩阵）；展开规则（`showHelp=true` 时背景隐藏）、演示、结算等状态未验；横屏/折叠/矮屏未验；对比度仅目视未逐像素数值测量。
- **剩余 7 款背景化游戏未接入 `LangCultureBg`**：RC747 批 6 款（GKnightsKnaves、GPataxx、GPGobblet、GPente 微缩徽章 `rc747_bg` 0.12；GMathGuess、GMastermind 合并演示条件 `rc745_bg` 0.14）与 GMemory（仅 `styView()` 粉彩 3 风格分支）；目前仍显示各自游戏插画。
- 文化图仍仅浅色版（深色同图 0.16 叠加）；后续：剩余 7 款接入（含自检 RC747/RC748 断言同步）；18 语深色专属版；逐语微调透明度；多游戏 18 语全矩阵。
