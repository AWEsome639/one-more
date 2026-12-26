# RC744 真机验收：冷启动直达开屏动画（去掉豆包静态启动图）、猜球底部插画改淡色背景、ru 状态值补全

> 2026-12-27 凌晨｜最终交付为 **RC744 attempt3**｜起点为已验证的 RC742。回应奥森两条视觉反馈：① 开屏动画前先出现一张图（其实是豆包 CLI 生成的 `startIcon.png` 被系统启动窗 `startWindowIcon` 显示）——改为透明 64×64 启动图标，`startWindowBackground` 保持 `#0D1320`（= Splash 首帧 `OM_INK`），冷启动直接进入开屏动画；② 小游戏底部小插画构图太丑——先拿 **猜球 shell_game** 做竖切片：RC730 豆包水彩插画从页面底部 100vp 小图改为铺满游戏区的淡色背景层（深色 0.10 / 浅色 0.14，`HitTestMode.None`，演示/自动代打时仍隐藏）。验收时目视发现 **ru「状态」值被截成 `Быстрый ...`**（旧包既有），两次修法后以 `minFontSize(8)` 修好。累计真正豆包原生入包仍 **24 张/24 款**（本轮新增 0；被替换的 startIcon 不计入 24）。

## 一、起点与最终包

- 起点 HEAD `d31f36448af14a0189298abd273816187e5c2ec5`（RC742 已提交推送）；旧包 RC742：222,373,737 B，SHA-256 `1EDBA5E2…53776`。
- **最终 attempt3**：[onemore-2.1.0-rc744-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc744-debug-signed.hap>)，**219,538,566 B ≈ 209.37 MiB**，SHA-256 **`866efb5c7f35eb86aee515cfc3e0129fc8ad0fe350cdfb7b08069304f7b893d1`**，release 与 entry 同 SHA；较 RC742 **−2,835,171 B**（主要来自 2.83MB 的 startIcon 换成 96B 透明图）。
- 构建：`HVIGOR_EXIT=0`，23:53:20.33→00:14:11.01（`BUILD SUCCESSFUL in 20 min 43 s 429 ms`）。onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798301863588`。
- **两次被取代的尝试（均归档 out，只保留 attempt3 为最终包）**：
  - attempt1 HAP 219,538,633 B SHA `6faa6aef…f4fef5`（21:52:46→22:26:38.65，33 分 38.74 秒，CompileArkTS 32 分 11 秒）：完成去启动图 + 猜球背景化 + `heightAdaptivePolicy(MIN_FONT_SIZE_FIRST)`；目视浅色联系表发现 ru「状态」仍为 `Быстрый ...`。归档 `out/rc744_attempt1_before_ru_fix.hap`、`out/verify/rc744_attempt1/`、`_dark/`。
  - attempt2 HAP 219,538,575 B SHA `c066de78…986225`（23:31:39.68→23:41:55.55，10 分 11.18 秒）：仅加 `heightAdaptivePolicy` 证明无效——ru 状态值 UIA 边界与 attempt1 完全相同 `[750,599][990,634]`（字号已压到 `minFontSize(10)` 仍放不下）。归档 `out/rc744_attempt2_before_ru_minfont8.hap`、`out/verify/rc744_attempt2/`。
  - attempt3：同一 Text 的 `minFontSize(10)` → `minFontSize(8)`（其余一律不动）。最终 ru「Быстрый выбор」边界 `[754,600][987,634]`，目视完整无省略。

## 二、代码改动（仅 3 个文件）

- `entry/src/main/resources/base/media/startIcon.png`：原为 RC682 入包的豆包 CLI 生成 1024×1024 插画（2,834,370 B，备份于 `out/art_rc682_startIcon_original_1024.png`），现替换为 64×64 RGBA 全透明 PNG（96 B，SHA-256 `ee5f4ae0aae66a3d9ad8166933132bf2fad25da6220d8f02127f69546b5a4795`）。`module.json5` 不改：`startWindowIcon → $media:startIcon`，`startWindowBackground → $color:start_window_background = #0D1320`（= `Splash.ets` 的 `OM_INK`，开屏首帧同色）。
- `entry/src/main/ets/games/GShellGame.ets`：
  - `build()` 根由 `Column` 改为 `Stack({ alignContent: Alignment.Top })`；在既有 `if (this.demoId < 0 && this.autoId < 0)` 内放背景层 `Image($r('app.media.shell_game_meerkats_cups_ball_art')).width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.10 : 0.14).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')`；原底部 100vp 小图块删除；内容 `Column` 的 `.onTouch/.width/.height/justifyContent` 原样保留。
  - 状态卡值 `Text(...).minFontSize(10)...` → `minFontSize(8)` 并带 `heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)`（`快选` 等长译文自动缩字，短译文仍为 18vp）。
  - 玩法/常量/洗牌/猜杯/提示/演示/联机/计分/DICT 未改。
- `tools/selfcheck_ai_guardrails.py`：RC730 插画断言更新为背景层样式；新增 RC744 护栏（透明 startIcon 字节/SHA/尺寸/RGBA、module.json5 两键、#0D1320、Stack 背景 Image 单行样式、旧 100vp 小图样式不存在、状态机常量与 adaptive 状态值样式）；总检查 **88/88**。

## 三、最终 attempt3 真机验收（onemore7，浅/深各 18 语）

- 采集：逐语冷启动 `--ps gameId shell_game --ps lang L --ps theme light|dark --ps diff easy`，等到稳定 **pick 阶段**（`球在哪个碗下？` 对应译文出现 + 300px 原插画区 + ≥3 按钮）再拍。**36/36 ready/seenArt/pickOk**；浅色一次通过（zh 首次未就绪重试一次成功）；暗色 18/18 一次通过。
- **背景层证据**：36/36 背景 Image bounds = `[60,285][1020,1995]`（962×1712px）且 `origBounds === bounds`（旧版为 300×300 的 `[390,1634][690,1934]`）。
- **UI 与旧版逐项一致**：18 语浅色与 RC743 旧包证据（`out/verify/rc743_final/`）对比：`texts[0..10]` 完全相同、3 个按钮文案/边界/启用态完全相同、所有文本节点 bounds 逐项相同（±1px）——**唯一预期变化是 ru「Быстрый выбор」** `[750,599][990,634]→[754,600][987,634]`；暗色 18 语同样与浅色逐项相同。
- **主题独立判定**：截图边角亮度 浅色 18/18 = 249.7、深色 18/18 = 0.0（`out/rc744_themepix.json`；hilog 过滤的 `SHELL` 关键字会混入系统 `C02c05/SHELL` 噪声，故用像素亮度作独立证据）。
- **截图**：36 张 PNG SHA-256 全局互异；`out/rc744_eval.cjs` 输出 `EVIDENCE_PASS true / issues none`（回执 `out/verify/rc744_final_evidence.json`）。
- **目视**：attempt1 浅色联系表 3 页 + 暗色联系表第 2 页 + zh 浅/深全尺寸；attempt3 ru 浅色全尺寸（`Быстрый выбор` 完整）。其它 17 语 attempt3 由程序断言与 attempt1/旧版等价（texts、按钮、bounds、背景层、主题像素），不宣称逐张重新目视。
- **开屏 after 连拍**（attempt1 包，`out/verify/rc744_splash/after/`）：`01-d0.25`、`04-d0.70` 等帧为深蓝底 OM 光晕 + “One More / 437 款小游戏 / 碎片时间，随时开局” 的开屏动画，**没有豆包静态图**；`00/02/03` 为上一轮 force-stop 后的桌面。before 连拍在旧包上因模拟器 hdc 卡死只得到黑屏（3 帧 40,611 B），旧状态证据用 RC682 留档 `out/rc682_final_cold_splash_doubao_hero.png` 与 2.83MB `startIcon.png` 本身。注：`snapshot_display` 连拍两次后模拟器 hdc 桥接均卡死（已重启恢复），之后改用 `uitest screenCap` 未再发生。

## 四、门禁与边界

- 自检 **`RC744_GUARDRAIL_SELFCHECK PASS 88/88`**；文档同步后门禁 **51/51 PASS**（含 LANLINK、DOCCHECK、OVERVIEWSYNC、AIDISPLAY57、I18NPH keys7180/placeholderKeys2036）；AICHECK **57/57**（ADVISORY_INLINE 3/3）。证据：`out/rc744_selfcheck.txt`、`out/rc744_gates.txt`、`out/rc744_ai_direct.txt`、`out/rc744_meta.json`、`out/verify/rc744_final_evidence.json`。
- RC743 审计（RC742 包上的猜球初态）：浅色 18/18 通过（`out/verify/rc743_final/`），暗色仅 4 语通过（zh-Hant、en、ja、ko）即因锁屏/hdc 问题中止；其发现并入本轮修复（ru 截断），最终以 RC744 attempt3 全 36 样本为准。
- **边界**：只覆盖猜球第 1 关 easy 的稳定 pick 阶段初始态、onemore7 单设备；未点手牌/杯/提示/AI/重开，未测猜中/过关/失败/连中/统计/其他难度/LAN/折叠；背景观感只做了 0.10/0.14 一档（深浅色各一）确认，未做对比度测量；仅猜球一款完成背景化，其余 25 个 `_art` 宿主的推广方案见 `out/artscale/bg_rollout_inventory.md`（11 可直改 / 13 需注意 / GMemory 暂缓）。开屏 after 帧未在 attempt3 上重拍（attempt3 与 attempt1 的 Splash/startIcon 完全相同，仅 ShellGame 一行字体下限不同）。
