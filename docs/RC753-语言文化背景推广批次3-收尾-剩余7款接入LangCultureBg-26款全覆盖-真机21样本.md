# RC753：语言文化背景推广批次 3（收尾）—— 剩余 7 款接入 `LangCultureBg`，**26/26 款背景化游戏全覆盖**（真机 21/21）

> 2026-12-27 凌晨｜起点为已验证的 RC752（`2abc9033`，批次 2：累计 19 款接入）。本轮把剩余 **7 款**全部接入：RC747 批 6 款（GKnightsKnaves、GPataxx、GPGobblet、GPente 微缩徽章；GMathGuess、GMastermind 自动演示两款）+ GMemory（`styView()` 粉彩 3 风格分支，单独方案）。每款 5 处机械变换（import / RC753 注释 / 包裹 Image / 透明度 0.16/0.62 / `LANGBG` 日志），原有 `if (!this.showHelp)`、粉彩风格门控、demo/auto 隐藏、`onTouch`/`Stack` 结构与文案/按钮/规则/DICT/AI/计分/状态机全部未改。**至此 26/26 个带插画背景宿主全部接入 `LangCultureBg`（18 语专属文化背景自动切换）**。

## 一、最终包与构建

- 起点 HEAD `2abc9033151a0fd409e16d3cf64fef7ec5ca58c0`（RC752，clean）。旧包 RC752：263,212,018 B，SHA `32ac23bb…f5db60`。
- 最终 [onemore-2.1.0-rc753-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc753-debug-signed.hap>)：**263,218,677 B ≈ 251.01 MiB**，SHA-256 **`f0e14372db825c56f05ed09b7faf62b6c82ef7c7b3b34d5937b4d876d3dd0792`**，release 与 entry 同 SHA，较 RC752 **+6,659 B**。
- 构建：`HVIGOR_EXIT=0`，`BUILD SUCCESSFUL in 10 min 59 s 28 ms`（04:54:22.40→05:05:25.69，11 分 3.3 秒）。onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798319301281`。

## 二、改动（8 个文件）

- **7 款游戏文件**（每款 5 处机械变换，逐文件脚本校验括号 +1 对（import）平衡、包裹图 1 / 裸图 0、新样式 1 / 旧样式（徽章 0.10:0.12 或 M/M·GMemory 0.10:0.14）0、注释/import/日志各 1）：

| 游戏 | gameId | 原图资源 | 保留条件（未改） |
|---|---|---|---|
| GKnightsKnaves | knights_knaves | knights_hamster_knight_sleuth_art | `if (!this.showHelp)`；原 RC747 0.12 样式 → 0.16/0.62 |
| GPataxx | ataxx | ataxx_octopus_color_balls_art | 同上 |
| GPGobblet | gobblet | gobblet_hippo_nesting_bowls_art | 同上 |
| GPente | pente | pente_otter_luminous_stones_art | 同上 |
| GMathGuess | math_guess | math_guess_turtles_abacus_art | `if (history.length === 0 && demoId < 0 && autoId < 0)`、onTouch 仍在内容 Column |
| GMastermind | mastermind | mastermind_elephants_color_pegs_art | `if (demoId < 0 && autoId < 0)`、onTouch 仍在内容 Column |
| GMemory | memory | memory_buddy_art | 仅 `styView()` 内：`if (!this.showHelp && (pack ∈ brat/chibi/fairytale) && demoId < 0 && autoId < 0)`；`isStd()` 标准分支仍无背景、pickerLayer/onTouch 原样 |

  - 每款：①`GameI18n` import 后加 `import { LangCultureBg } from '../core/LangCultureBg';`；②`// RC747：`（GMemory 为 `// RC748：`）之前加 `// RC753：…` 注释；③`Image($r('app.media.<asset>'))` → **`Image(LangCultureBg.art($r('app.media.<asset>')))`**；④背景样式 → **`opacity(this.theme.isDark ? 0.16 : 0.62)`**；⑤`aboutToAppear` 首行加 `console.info('LANGBG game=<id> lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());`。
- **`tools/selfcheck_ai_guardrails.py`**：
  - RC717（GMemory）3 行、RC748（GMemory）5 行断言改验包裹图 + 0.16:0.62 样式 + RC753/import/`LANGBG game=memory` 日志；
  - RC747 护栏（徽章循环 + M/M 特例循环）改验包裹图 + `rc751_bg`、`rc747_bg`/`rc745_bg` 0 残留、RC753 注释、import；
  - RC728 循环（6 款）与 RC729 循环（6 款）统一为包裹图 + 16:0.62 样式（原按裸图/旧样式分流的条件分支全部收起）；RC732/RC733/RC734 Mastermind 的 `mastermind_labels` 图引用改包裹图；
  - 新增 **RC753 护栏**：7 款逐一核对 import/RC753 注释（+RC747 或 RC748 注释）、包裹图 1 且裸图 0、`rc751_bg` 1 且旧 0.12/0.14 opacity 0、对应 `LANGBG game=<id>` 日志 + `aboutToAppear`、`Stack(Top)`（GMemory 为 `@Builder styView()`）存在。总检查 **95→96**，横幅 `RC753_GUARDRAIL_SELFCHECK`。
- 未改：`LangCultureBg.ets`、18 张文化背景图、文案/按钮/规则/DICT/AI/计分/状态机/演示逻辑；累计原生游戏插画 24/24、背景化 26/26、文化背景图 18/18 不变。

## 三、真机冒烟（onemore7；6 款 RC747 游戏 × ja/ar 浅 + fr 深 = 18 样本；GMemory 4 项 = zh 浅 / ja 浅 / ar 深 / 重置标准）

驱动 `out/rc753_smoke.cjs`（part1 light×ja、part2 light×ar、part3 dark×fr，各 6 款；M/M 两款含 3.3s 后自动演示检测：退演示点内容区文本→再 dump）+ `out/rc753_memory.cjs`（GMemory：进入选择器切「雌小鬼·杂鱼挑逗」→ 验证背景与 hilog；ja/ar 重启后 brat 持久 → 直接验背景；最后切回「标准」验证无背景）。

- **6 款 RC747 游戏：18/18 `ready=true`、18/18 `match=true`（logGame 与 art 均匹配）、18/18 `bigOk`**：
  - 浅 ja × 6：`art=ja`，背景层 `[60,413][1020,2123]` eq=true（math_guess、mastermind 各 `demoStopped=1` 后背景恢复）；
  - 浅 ar × 6：`art=ar`，背景层 `[60,416][1020,2124]` eq=true；
  - 深 fr × 6：`art=fr`，背景层 `[60,403][1020,2113]` eq=true。
  - 按钮数：knights_knaves 7、ataxx 3、gobblet 3、pente 3、math_guess 7、mastermind 5（与 RC747 一致）。
- **GMemory：4/4**——zh 浅色切 brat 风格后背景层 `[60,285][1020,1995]`（960×1710）eq=true、`logGame=memory art=zh`；ja 浅色（brat 持久）`art=ja` 背景 eq=true；ar 深色 `art=ar` 背景 eq=true；切回「标准」后 `styleText=风格包 · 标准 ▾` 且无背景（`bigAfterReset=null`）。
- 合并 `summary.json`：**21/21 样本 ready、match、bigOk**；21 张截图 SHA 全部互异（编码字节数均为 1,866,010 属编码现象）；背景区角采样亮度 浅 190.9–249.7 / 深 18.8–56.8（`lumina.json`）。
- 排障记录：首跑为 5/6、5/6、4/6——失败样本的退演示点击选择器 `/[？?؟]/` 命中了页头「?」帮助按钮，被带到「怎么玩」引导页（`btns=0 big=none`）；改为只选内容区文本（`bounds.y1 > 520` 且长度 ≥2，不会命中按钮/页头）后重跑 6/6、6/6、6/6。首跑数据作废。
- 目视 3 张：`light_mastermind_ja.png`（和风海浪/富士山在顶、麻叶纹/手鞠球/折纸鹤在下缘，日文圆点/调色盘/按钮清晰）、`light_pente_ar.png`（RTL 正常：沙丘棕榈+星纹角饰+底部蔓藤与咖啡壶，9×9 棋盘与阿语规则清晰）、`light_memory_zh.png`（brat 粉牌 + 中文青绿山水/竹叶/漏窗/水波纹文化背景铺在下方，文字清晰）。其余 18 张仅程序冒烟。
- 自检 **96/96 PASS**、门禁 **51/51 PASS**、AICHECK **57/57**（ADVISORY_INLINE 3/3），I18N keys 7180/placeholderKeys 2036 不变。

## 四、边界与后续

- 真机只抽 3 语（ja/ar 浅、fr 深）× 6 款 + GMemory 3 语样本：其余 15 语 × 7 款未逐一实拍（18 语分支与 18 图由自检护栏静态保障；猜球已做 18 语浅色矩阵）；展开规则/演示/结算等状态、横屏/折叠/矮屏未验；对比度仅目视未逐像素数值测量。
- **语言文化背景推广完成：26/26 个背景化宿主全部接入 `LangCultureBg`**（猜球 1 + RC751 7 + RC752 11 + RC753 7）。GMemory 仅 3 种粉彩风格显示背景（与前一致），standard 分支与其余 16 风格仍无背景。
- 文化图仍仅浅色版（深色主题用同图 0.16 叠加，未生成设计稿所述深色专属版）；后续：18 语深色专属版文化图；逐语实拍微调透明度；多游戏 × 18 语全矩阵回归；i18n 扩容 A 批（uk+sv）与豆包放量生图继续。
