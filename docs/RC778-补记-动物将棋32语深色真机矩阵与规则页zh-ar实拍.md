# RC778 补记：动物将棋 × 32 语**深色主题**真机矩阵 + 规则页 HowTo（zh / ar）实拍

> 2026-12-29 第 54 轮｜**零代码、零构建，HAP 不变 RC778**（最终包仍 `release/onemore-2.1.0-rc778-debug-signed.hap` 1,042,342,195 B / SHA-256 `9404b5c0817b164be4be41a27d6185b834665766dab339e579b9f976d2048f64`；onemore_fold 上为验证瘦身副本 885,306,898 B，代码 / i18n / HowTo / 图标与最终包一致）。第 53 轮动物将棋的真机矩阵只覆盖浅色；本轮在**深色主题**下逐语重跑全部 32 语，并补拍规则页（GuidePage）zh / ar 实拍。

## 一、32 语深色真机矩阵（32 语 × 9 串 = 288 格）
- 方法：`out/verify/rc778/rc778_dark_matrix.cjs`（与浅色矩阵同一驱动，仅启动参数 `--ps theme dark`，输出 `results_dark.json` / `progress_dark.log`）。每语：`aa force-stop` → `aa start -b com.andrewoscar.onemore -a EntryAbility --ps lang <code> --ps theme dark --ps gameId dobutsu_shogi` → 等 12.5s → `uitest dumpLayout` 精确匹配 9 条期望串（标题、标语、你 4 子、电脑 4 子、提示 2/2、状态、初始消息、提示按钮、重开按钮；期望串由仓库真实译文生成 `rc778_expected.json`）；未命中自动 +5s 重试一次。
- **结果：32/32 语言 `allOk=true`，288/288 串命中** —— zh、zh-Hant、en、ja、ko、fr、de、es、pt、it、nl、ru、uk、el、pl、cs、ar、fa、ur、he、hi、mr、tr、id、ms、fil、vi、sv、da、nb、fi、ro。
- 唯一重试：**zh** 为安装后首次冷启动，27s 内 9 条全 miss（冷启动时延，非渲染错误）；单独重跑 `zh` 16s 后 9/9 通过。zh-Hant 在冷机下 30s 内重试一次通过（30s 含两次等待）；其余 30 语 16–17s 一次命中、零重试（含全部 4 种 RTL 语言 ar / fa / ur / he 与天城文 hi / mr、希腊文 el、西里尔文 ru / uk）。
- 加上第 53 轮浅色矩阵 32/32（288/288，`results.json`）：动物将棋初始界面 9 条本地化串在 **32 语 × 浅色 / 深色** 全部真机通过（共 64 语次、576 格）。深色视觉对比度由 `zh_dark_final.png`（第 53 轮）与本轮 `ar_dark_final.png` 目视复核。

## 二、规则页 GuidePage 实拍（zh / ar RTL）
- 入口：安装后首启的「第一次玩？先看第一步」提示行「去看看」按钮（zh 位于 (2091,452)；ar RTL 镜像到左侧 (125,458) 的「اعرض」）→ `pages/GuidePage`（`params.id = 'dobutsu_shogi'`，读取 `core/GameHowTo.ets` 的 `HOW_TO['dobutsu_shogi']`）。
- **zh `guide_dobutsu_zh.png`** 2,673,874 B（原始 jpeg 565,352 B）：标题「怎么玩」、原创图标卡片「动物将棋 / 棋类」、一句话「3×4 迷你将棋：吃子入持驹，抓住对手的狮子！」、「第一步」1 棋盘与棋子、「玩法要点」2 走子与持驹 / 3 升变与胜负 / 4 难度、提示与计分（四段完整；第 4 段末行在首屏下方，页面为 Scroll 可上滑，非截断）；文本 dump 21 节点、逐段 >40 字符。
- **ar `guide_dobutsu_ar.png`** 1,835,911 B（原始 jpeg 400,872 B）：RTL 整页镜像——标题「كيف تلعب」、名称「شوغي الحيوانات」、类别「لوحية」、标语卡片、编号 1–4 的 HowTo 段落右对齐；阿拉伯文与数字 3×4 显示正常、无缺字、无截断迹象；文本 dump 19 节点。

## 三、ar 深色首屏（RTL × 深色叠加）
- **`ar_dark_final.png`** 850,608 B（原始 jpeg 221,728 B）：深蓝底、暖金（你）/ 淡紫（电脑）棋子牌、白色描边按钮「إعادة اللعب / تلميح」；与深色矩阵 ar 的 9/9 文本命中互为印证。

## 四、环境与收尾
- onemore_fold（2224×2496）开机 120s（先关闭豆包桌面与残留 Edge，主机空闲 3.7 GB）；卸载旧装后安装瘦身副本 59s；深色矩阵 32 语合计 532 秒（zh 单独重跑 16s）。模拟器已停、`out/rc778_slim_verify.hap` 已删、临时 dump 已清。
- 宿主机：C 14.86 GB / D 19.56 GB 可用。
- 门禁 / 自检复跑（纯文档变更）：`GATES PASS 51/51`、`RC778_GUARDRAIL_SELFCHECK PASS 119/119`。

## 五、遗留（更新）
- 动物将棋：**深色 32 语矩阵与规则页 zh / ar 实拍已补齐**；仍余：规则页其余 30 语未逐语开页实拍（以 31 语 HowTo 全文 + 门禁为据）；完整 1.04GB 包未在设备安装（仅验证瘦身副本 885,306,898 B）；更小分辨率手机布局未实测；32 语翻译建议上线前母语审校；`dobutsu_shogi` 未接 LAN（仍 55 款）与风格包；深色矩阵只覆盖初始界面 9 条串，对局中状态（吃子 / 持驹 / 升变 / 终局）仅在 zh 初版实拍与日志覆盖。
- 既有大方向遗留不变：真机（非模拟器）性能、真实 GRAVITY 方向实机、LanLobby 房间行 / StatsCard 桌件真机展示、皮肤 / 风格包 / 端侧 AI / 周期任务、其余候选新游戏（法诺罗纳 / 鬼手棋 / 克里比奇等）。
