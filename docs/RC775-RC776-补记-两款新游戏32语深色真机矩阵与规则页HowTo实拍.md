# RC775/RC776 补记：两款新游戏 × 32 语**深色主题**真机矩阵 + 规则页 HowTo（zh / ar）实拍

> 2026-12-29 第 51 轮｜**零代码、零构建，HAP 不变**（最新包仍 RC776 `onemore-2.1.0-rc776-debug-signed.hap` 1,041,765,562 B / `dd6cce24…`；onemore_fold 上为 RC776 验证瘦身副本 884,838,269 B，代码 / i18n / HowTo / 图标与最终包一致）。第 49/50 轮新游戏的真机矩阵只覆盖**浅色**初始态（各语 9 条串），深色只实拍了 zh；本轮把 **#439 苏拉卡尔塔棋**与 **#440 达拉棋**在**深色主题**下逐语重跑全部 32 语，并首次在真机打开两款游戏的规则页（GuidePage）核对四段 HowTo 渲染。

## 一、32 语深色真机矩阵（每款 32 语 × 9 串 = 288 格，两款共 576 格）
- 方法：沿用浅色矩阵驱动 `rc775_lang_matrix.cjs` / `rc776_lang_matrix.cjs` 的深色版本 `rc775_dark_matrix.cjs` / `rc776_dark_matrix.cjs`（仅把启动参数 `--ps theme light` 改为 `--ps theme dark`；期望串沿用各游戏 `rc77x_expected.json` 的 9 条：标题、标语、你 N 子、电脑 N 子、提示 N/M、状态、初始消息、提示按钮、重开按钮）。每语：`aa force-stop` → `aa start -b com.andrewoscar.onemore -a EntryAbility --ps lang <code> --ps theme dark --ps gameId <surakarta|dara>` → 等 12.5s → `uitest dumpLayout` 精确匹配 9 串；未命中自动 +5s 重试一次。
- **达拉棋 Dara（`out/verify/rc776/results_dark.json`、`progress_dark.log`、`matrix_dark_run.log`）**：**32/32 语言 `allOk=true`，288/288 串命中**；zh、zh-Hant、en、ja、ko、fr、de、es、pt、it、nl、ru、uk、el、pl、cs、ar、fa、ur、he、hi、mr、tr、id、ms、fil、vi、sv、da、nb、fi、ro。唯一需要重试的是 **zh**：模拟器开机后首次冷启动 24s 内仍未完成页面加载（9 条全部 miss，属冷启动时延而非渲染错误），单独重跑 `zh` 一次 19s **9/9 命中**、`allOk=true`；其余 31 语（含全部 RTL ar/fa/ur/he、天城文 hi/mr、希腊文 el、西里尔 ru/uk）均 16–18s 一次命中、零重试。
- **苏拉卡尔塔棋 Surakarta（`out/verify/rc775/results_dark.json`、`progress_dark.log`、`matrix_dark_run.log`）**：**32/32 语言 `allOk=true`，288/288 串命中**，全部 32 语 18–21s 一次通过、**零重试**（含 RTL 4 语、hi/mr、el、ru/uk、CJK、zh-Hant）。
- 合成结论：两款新游戏在深色主题下合计 **64/64 语言 `allOk`、576/576 串精确命中**（浅色矩阵此前已是 64/64、576/576），即两款新游戏的初始界面 9 条本地化串在 **32 语 × 浅色 / 深色** 四种脚本/文字系统与 4 种 RTL 语言下均已真机验证。
- 证据与边界：矩阵判定依据为 `uitest dumpLayout` 的本地化文本精确命中；深色*视觉效果*（深蓝底、亮色环/描边、棋子对比度）目视为 zh 实拍（RC776 `zh_dark.png` 280,154 B；RC775 `zh_dark.png` 443,040 B），未逐语读图；色值仍由皮肤/深色主题统一提供。

## 二、规则页 GuidePage 真机实拍（HowTo 四段渲染）
- 入口：游戏页顶栏帮助按钮（`GameHost` 顶栏 `hdr-2`，`router.pushUrl({ url: 'pages/GuidePage', params: { id: this.gameId } })`）；`GuidePage` 的「玩法要点」直接读取 `core/GameHowTo.ets` 的 `HOW_TO[id]`（32 语四段规则）。
- 实拍（`out/verify/rc776/`，均目视通过）：

| 文件 | 字节 | 观察 |
|---|---|---|
| `guide_surakarta_zh.png` | 997,479 | 「怎么玩」页：标题「苏拉卡尔塔棋」+ 类别「棋类」+ 「一句话」标语「绕角环滑行，吃光对手十二子！」+ 「第一步」第 1 段（棋盘与棋子…）+ 「玩法要点」第 2/3/4 段（回合与走法 / 胜负、和棋与计分 / 技巧）完整显示；文本 21 条含四段 HowTo。 |
| `guide_dara_zh.png` | 983,630 | 「怎么玩」页：达拉棋原创图标 + 标题「达拉棋」+ 类别「棋类」+ 标语「成三吃子，把对手吃到只剩两子！」+ 四段 HowTo（棋盘与棋子 / 落子与走子 / 成三吃子与胜负 / 难度、提示与计分）按 1–4 编号卡片渲染，字距行距正常；第 4 段末行延伸至首屏底部之外（页面为 Scroll，可上滑阅读，非截断）。 |
| `guide_surakarta_ar.png` | 847,877 | `--ps lang ar`：整页 RTL 镜像（返回/标题在右、编号圆点在右、文本右对齐）；阿拉伯文标题、标语与四段 HowTo 完整渲染（棋盘 6×6/36 点、环道与切点、走法、吃子、计分等术语为阿拉伯文），无方框缺字、无裁切。 |
| `guide_dara_ar.png` | 828,815 | `--ps lang ar` RTL：标题「كيف تلعب」、名「دارا」、类别与标语、「الخطوة الأولى」第 1 段 + 「النقاط الأساسية」第 2/3/4 段（5×6 棋盘、12 子、落子/走子、四连禁令、成三吃子规则、三档难度与计分）右对齐正常显示，数字与标点方向正确。 |

- 同步的 dump 文本：`guide_surakarta_zh.json`、`guide_dara_zh.json`、`guide_surakarta_ar.json`、`guide_dara_ar.json`（各含四段 >40 字符的长文本）。
- 边界：规则页真机只抽检 zh 与 ar（RTL 代表），其余 30 语以 `GameHowTo.ets` 全文（31 语 ×4 段 = 124 段/游戏）+ `check_cjk_leftovers` / `check_i18n_coverage` / `RTL` 门禁与自检为据，未逐语开页实拍。

## 三、结论与遗留
- 至此两款新游戏（RC775 #439 苏拉卡尔塔棋、RC776 #440 达拉棋）的**初始界面 9 条本地化串**完成：32 语浅色矩阵 + 32 语深色矩阵 + 深色目视（zh）+ RTL 规则页目视（ar）；规则页 HowTo 完成 zh/ar 真机实拍。
- 仍未逐语真机覆盖：成三/吃子/待吃子/和棋/结束态与其余消息的逐语实拍（由各游戏 `DARATEST`/`SURAKARTATEST` 与 zh 实拍、Python 原型对照）；`--ps diff` 每档只走 1 手；真机（非模拟器）性能未测；完整 1.04GB 最终包未设备安装（验证瘦身副本）；32 语翻译仍建议上线前母语审校。
- 本轮零代码/零构建：HAP 仍 RC776 1,041,765,562 B / SHA-256 `dd6cce24f52bd0e9fc6cc1a36cfc0a83f543fd12c385525d98716039d0a9f802`；`RC776_GUARDRAIL_SELFCHECK PASS 117/117`、`GATES PASS 51/51` 复跑保持。
- 模拟器已停；临时 dump 已清理；`out/rc775_rc776_dark_round51_meta.json` 归档截图字节/SHA 与矩阵计数。**磁盘：C 15.00 GB / D 11.56 GB 可用，均低于 20 GB 报告线（D 持续下降）**。
