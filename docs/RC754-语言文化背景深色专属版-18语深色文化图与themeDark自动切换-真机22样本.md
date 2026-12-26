# RC754：语言文化背景 · 18 语深色专属版 —— 豆包新生成 18 张深色文化背景，`LangCultureBg.art()` 按 `themeDark` 自动切换（真机 22/22：深色全 18 语 + 浅色抽查 4 语）

> 2026-12-27 凌晨｜起点为已验证的 RC753（`f685d33b`，26/26 背景化宿主全部接入 `LangCultureBg` 浅色版 18 语）。本轮按 `out/artscale/lang_culture_backgrounds.md` §1.2–1.3 的深色主题方案（各语 `paletteNotes.dark` 的深底色 + 点缀色细线），用豆包官方 CLI 并发生成 **18 张深色专属版**文化背景（`culture_bg_<key>_dark.png`），逐张目视复核后统一处理入库；`core/LangCultureBg.ets` 的 `art()` 读全局 `AppStorage 'themeDark'`（ProgressStore 维护，与各游戏 `@Prop theme.isDark` 同一来源）在深色主题自动切到深色版——**26 款已接入游戏零改动自动获得深色深底细线文化背景**，浅色版完全不受影响。累计语言文化背景图 **36 张**（浅 18 + 深 18，共 96,600,481 B）。

## 一、最终包与构建

- 起点 HEAD `f685d33b884b30275b789c6796d67d416b2e4188`（RC753，clean）。旧包 RC753：263,218,677 B，SHA `f0e14372…d3dd0792`。
- 最终 [onemore-2.1.0-rc754-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc754-debug-signed.hap>)：**316,187,467 B ≈ 301.54 MiB**，SHA-256 **`3aabf1ceca5c5f9ced5e54cc198515e14d6bcd84c225c46d387a72b8722bb8ab`**，release 与 entry 同 SHA，较 RC753 **+52,968,790 B**（18 张深色 PNG 共 52,963,945 B + 代码 ~4.8 KB）。
- 构建：`HVIGOR_EXIT=0`，增量 `BUILD SUCCESSFUL in 1 min 300 ms`（05:37:01.35→05:38:07.33；CompileArkTS 33.1s、CompileResource 1.8s、PackageHap 4.6s）。onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798321243171`。

## 二、改动（20 个文件：2 代码/自检 + 18 新深色图）

- **`core/LangCultureBg.ets`**：`art(fallback: Resource): Resource` 开头新增 `const dark: boolean = AppStorage.get<boolean>('themeDark') ?? false;`；`if (dark) { …18 个深色分支 if (t === '<lang>') { return $r('app.media.culture_bg_<key>_dark'); } … return fallback; }`；其后保留原 18 个浅色分支 + `return fallback;`。`SLICE`（18 语）与 `tag()` 不变 → 26 款游戏调用点、`LANGBG` 日志、透明度样式（深 0.16 / 浅 0.62）全部无需改动。
- **新增 18 张深色专属文化背景**（`entry/src/main/resources/base/media/culture_bg_<key>_dark.png`，均 1080×1920、8-bit RGB PNG、无 alpha）：
  - 生成：豆包官方 CLI 2.40.2 `scripts/run.cjs`，三波 6 并发 + `fr` 单独补跑（第一次切波漏掉索引 6，已补），每波约 1–2 分钟；提示词 = `深色版本：` + 各语 `promptZh` + 重绘要求（底色换深色，参考该语 `paletteNotes.dark`；纹样改低饱和细线/淡彩、相对深底清晰可辨约 35%；构图/留白不变；无文字/水印/符号/人物）。
  - 处理：PIL+numpy 转 RGB、统一 1080×1920 LANCZOS；以中央留白区中位色为底色计算偏差 p99.5，自适应增益 `clamp(105/p99.5, 1, 5)` —— 实测 18 语 p99.5 = 166–221 → **全部 gain=1.0（模型深色版纹样已足够清晰，无需放大）**；PNG optimize。原始图、提示词、18 个豆包会话 ID、原始/入库 SHA-256、底色中位色、0.16 合成校验见 `out/art_rc754_dark/PROVENANCE.json` / `PROVENANCE.md`。
  - 目视复核：两张 3×3 联系表（`sheet_dark_1/2.png`）逐张检查 18 张——深底 + 细线/淡彩文化纹样、中央留白干净、无文字/字母/数字/印章/水印/logo/旗帜/宗教或政治符号/人物/第三方 IP。各语深色底中位色如 zh [28,45,52]、zh-Hant [32,48,73]、ja [37,56,70]、ko [31,46,51]、fr [49,40,55]、de [27,42,38]、ar [35,50,68]、pl [34,50,45] 等。
  - 0.16 层合成校验（叠在 App 深色底 (13,19,32) 上）：纹样峰值相对底色 p99.5 **+28.8~+38.7**、max +38.6~+38.7。
- **`tools/selfcheck_ai_guardrails.py`**：
  - RC749/RC750 护栏：`$r('app.media.culture_bg_` 计数 18→36；加 `themeDark` 读取语句与 `if (dark) {` 恰 1 次断言；
  - 新增 **RC754 护栏**：核对 `LangCultureBg.ets` 的 `themeDark` 读取 / `if (dark) {` / 36 个资源引用 / 18 个深色分支 / 18 个浅色分支 / 2 个 fallback / SLICE 18 语，并对 18 张 `culture_bg_<key>_dark.png` 逐张校验 bytes + SHA-256 + PNG 头 + 1080×1920 + bitDepth 8 + colorType 2。总检查 **96→97**，横幅 `RC754_GUARDRAIL_SELFCHECK`。
- 未改：26 款游戏文件、浅色版 18 张图、文案/按钮/规则/DICT/AI/计分/状态机；累计原生游戏插画 24/24、背景化 26/26 不变；语言文化背景图 18→**36 张**（浅 18 共 43,636,536 B + 深 18 共 52,963,945 B）。

## 三、真机冒烟（onemore7，猜球 GShellGame；深色 × 全部 18 语 + 浅色抽查 zh/ja/ar/fr = 22 样本）

驱动 `out/rc754_smoke.cjs`（由 RC750 驱动参数化：part1 `light×[zh,ja,ar,fr]` 4 样本、part2 `dark×前 9 语`、part3 `dark×后 9 语`）：冷启动 `--ps gameId shell_game --ps lang <lang> --ps theme light|dark --ps diff easy`，等「大背景 Image + 按钮 ≥2」就绪，dumpLayout + screenCap，读 `hilog -x | grep LANGBG` 的 `art=<tag>` 核对。

- **22/22 `ready=true`、22/22 `art` 与当前语言一致、22/22 `bigOk`**（`out/verify/rc754_smoke/summary.json`）：
  - 浅色 4 语（zh/ja/ar/fr）：`art` 各为自身语言、背景层 `[60,285][1020,1995]`（960×1710）eq=true、截图 `light_<lang>.png`（浅色观感与 RC750 一致，未受深色改动影响）；
  - 深色 **全部 18 语**（zh、zh-Hant、en、ja、ko、es、fr、de、pt、ru、it、ar、tr、vi、id、hi、nl、pl）：`art` 各为自身语言、背景层 `[60,285][1020,1995]` eq=true、截图 `dark_<lang>.png`。
- 22 张截图 SHA 全部互异（编码字节数 1,208,817 / 1,246,878 / 1,274,720 / 1,490,369 四组属编码现象）；背景区角采样亮度 浅色 190.2–195.2、深色 36.5–51.1（`lumina.json`）。
- 目视 4 张深色真机截图：`dark_zh.png`（墨青底 + 顶部隐约远山轮廓 + 右下竹与月洞门漏窗 + 底部水波，中文/按钮清晰）、`dark_ja.png`（墨蓝底 + 顶部浮世绘海浪 + 底部樱花瓣/麻叶纹/手鞠球/折纸鹤，日文清晰）、`dark_en.png`（墨绿底 + 顶部花园花境 + 底部蕨叶/忍冬藤蔓，英文清晰）、`dark_ar.png`（深蓝底 + 角部星纹 + 顶部沙丘棕榈 + 底部蔓藤星形边带/咖啡壶，RTL 正常）。其余 18 张（14 张深色 + 4 张浅色）仅程序冒烟，未逐张目视。
- 自检 **97/97 PASS**、门禁 **51/51 PASS**、AICHECK **57/57**（ADVISORY_INLINE 3/3），I18N keys 7180/placeholderKeys 2036 不变。

## 四、边界与后续

- 深色真机矩阵只在 **猜球（GShellGame）** 上做了全 18 语：其余 25 款已接入游戏共用同一 `LangCultureBg.art()` 与同一透明度样式，理论自动切换，但未逐款实拍深色态；浅色只抽查 4 语（未重拍 18 语全矩阵）。
- 深色版为模型按深色方案重绘的「同主题、近似同构图」，并非与浅色版逐像素同构图；深色图在 0.16 层下呈深底+细线淡彩，视觉对比经目视确认，未做逐像素对比度数值测量；深色 18 张中仅 4 张在真机目视，其余 14 张深色真机截图仅程序冒烟（生成原图已通过两张联系表逐张目视）。
- 展开规则/演示/结算等状态、横屏/折叠/矮屏未验；`fallback` 仍仅服务未收录语言码。
- 后续：多游戏 × 深浅 × 18 语矩阵回归；逐语实拍微调透明度；i18n 扩容 A 批（uk+sv）与豆包放量生图（游戏 × 风格包提示词矩阵 74 条）继续。
