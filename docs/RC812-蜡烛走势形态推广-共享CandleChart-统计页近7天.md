# RC812：蜡烛走势形态推广 I —— 共享 CandleChart + 统计页「近 7 天」每日走势（第 100 轮）

> 2027-01-01 第 100 轮｜**最终包 `release/onemore-2.1.0-rc812-debug-signed.hap` 1,103,736,795 B（1052.61 MiB，较 RC811 +30,900 B）/ SHA-256 `6cf560def98d0442bbcdcb8b2fd7317f2ddaabc5ccc9caa56b814af75c51eea1`**；**457 款 / 32 语 / 52 道门禁**；`GATES PASS 52/52`；`RC804_GUARDRAIL_SELFCHECK PASS 149/149`（新增 RC812 检查块）；**零新增 i18n 键**；界面与代码（含注释）不出现那两个字的连写。

## 一、背景（奥森 2027-01-01 深夜）

- 奥森：「我最喜欢 K 线了……在 One More 里之类的地方多放呗，就别放别的形式了（当然……K 线两个字多余，One More 里不用写出来~）」
- 落点：把 RC811 复盘节奏卡里的蜡烛几何**抽成共享组件**，让 One More 的图表统一走这种形态；本轮先把它放进统计页「近 7 天」卡片——每一天一根蜡烛（open = 前一天局数，close = 当天局数），周视图外又多一处会呼吸的红绿。
- 界面不写那两个字（代码/注释亦无连写；CandleChart 头部注释按奥森原话写作带空格的「K 线」）；玩家端零新增文案。

## 二、实现

### 新增 `entry/src/main/ets/components/CandleChart.ets`（177 行）
- `export struct CandleChart`，`@Prop values: number[]`、`@Prop labels: string[]`、`@Prop chartH: number = 50`、`@Prop spacing: number = 2`、`@Prop showLabels: boolean = true`、`@StorageProp('themeDark') private dark: boolean = false`。
- 几何：open = 前一格的值（首格 0）、close = 本格值；可画区高 `chartH-10`，基线 `chartH-4`，上下影线各 4vp；上涨珊瑚红 `#E0565F`、下跌翠绿 `#2FA57A`；平盘（open=close 且有值）画短横线，零值画淡横线；有值才有真实影线，零值只留淡横线。
- 响应式：`ForEach` key 含 `i|values[i]|prev|chartH|showLabels`，值或长度变化即重建蜡烛；`showLabels=false` 时整行刻度不画（月视图改用下方首尾日号）。
- 组件无日志、无副作用、不读业务状态（只读 `themeDark`）。

### `components/RecapPanel.ets` 重构（25,549 B）
- 删除本地 `candleScale/candleOpen/candleClose/candleActive/candleFlat/candleColor/candleBodyH/candleWickH/barH/bucketLabel` 等助手，改 `import { CandleChart } from './CandleChart'`；节奏卡改为：
  `CandleChart({ values: this.data().buckets, labels: this.chartLabels(this.data()), chartH: 50, spacing: 2, showLabels: this.data().kind !== RecapStats.MONTHLY })`。
- 新增 `private chartLabels(d: RecapData): string[]`：周 = 7 个日号（`RecapStats.civilOfSerial(startSerial + i)` 取日）；年 = 1…12 月号；月 = 空（保留下方首尾 `1 … 31` 行）。

### `components/StatsTab.ets`（62,635 B）
- 新增 `import CandleChart`、`import RecapStats`；常量 `RECAP_MONTH_EN`（Jan…Dec，与复盘同一组 32 语键「1月…12月」配套）。
- 新增 `computeTrend()`：记忆化 key = `langCode|plays|GameLog.count()|dayStart()`；扫 `GameLog.recent(LOG_WINDOW)`，用 `RecapStats.daySerialFromMs(recs[i].t)` 归属到「今天及前 6 个自然日」共 7 桶，同时产出日号刻度（`Digits`）与说明文案——复用 RC811 已有键：`最活跃的一天：{d}，{n} 局` + `{m}{d}日` + `1月…12月`；`trendVals()/trendLbls()/trendCap()` 供渲染。
- `recentStats()` 非 tiny/非手表分支：在空态判断 `if (this.weekStat().total === 0)` 之前插入
  `if (this.weekStat().total > 0) { CandleChart({ values: this.trendVals(), labels: this.trendLbls(), chartH: 50, spacing: 2, showLabels: true }); if (this.trendCap().length > 0) { Text(this.trendCap()) … } }`
  —— 与卡片右上角局数同窗口（`weekStart()` = 今天零点 − 6 天），7 根蜡烛之和恒等于右上角总局数。
- `I18n.ets` **未改动**：本轮 0 条新键，全部复用 RC811 的 32 语文案。

### `tools/selfcheck_ai_guardrails.py`
- RC811 块改为指向共享组件：断言 `RecapPanel` 引入 `CandleChart` 并调用、`private chartLabels` 存在、`this.barH(` 与本地 `private candleOpen` 已移除；并读取 `CandleChart.ets` 断言几何/颜色/平盘/`wickTop`/`bodyTop` 等。
- 新增 **RC812 检查块**：`export struct CandleChart` 与各 `@Prop`、`bodyTop/wickTop/wickH`、`o(i) === c(i)`、`console.info` 不在组件内、那两个字连写不出现在 `CandleChart/StatsTab/RecapPanel`；`StatsTab` 含 `computeTrend`、`GameLog.recent(LOG_WINDOW)`、`RecapStats.daySerialFromMs(recs[i].t)`、`CandleChart({` 调用与 `values: this.trendVals(),`/`labels: this.trendLbls(),`/`chartH: 50,`/`showLabels: true`、`this.weekStat().total > 0` 守卫、既有键 `最活跃的一天：{d}，{n} 局` 与 `{m}{d}日` 复用及 `近 7 天` 等 6 个既有键仍在。

## 三、验证

- `tools/selfcheck_ai_guardrails.py` → **RC804_GUARDRAIL_SELFCHECK PASS 149/149**（`out/verify/rc812_selfcheck.log`；RC811 时 148）。
- `tools/check_all.py` → **GATES PASS 52/52**（`out/verify/rc812_gates.log`）。
- 真机 onemore_fold（712×215 折叠托盘；1024MB 临时配置验后恢复 3072/4；`hdc` 从 D 盘 junction 的 AVD 启动，172 秒开机）：
  - 注入 62 局 `playlog.jsonl`（sha `4F08470F695BA864`，与 RC811 同一份，验后未改）。近 7 天（自然日 12-26…01-01）局数为 **2 / 1 / 2 / 3 / 4 / 2 / 3 = 17**。
  - **zh 浅色**：统计页滚动至「📊 近 7 天」→ 右上「17 局」，实拍 7 根蜡烛（红绿红红红绿红：0→2 涨、2→1 跌、1→2 涨、2→3 涨、3→4 涨、4→2 跌、2→3 涨）均带 4vp 上下影线；刻度日号 `26 27 28 29 30 31 1`；说明「最活跃的一天：12月30日，4 局」。截图 `out/verify/rc812/rc812_stats_trend_zh.jpeg`、文本 `texts_zh_trend.json`。
  - **en 深色**：`📊 Last 7 days` / `17 rounds` / `Busiest day: Dec 30, 4 rounds`，蜡烛与刻度和中文一致；截图 `rc812_stats_trend_en.jpeg`。
  - **共享组件复验（RecapPanel）**：周复盘截图 `rc812_recap_week_zh.jpeg`（14 局 / 1 小时 5 分钟 / 10 通关 / 5 活跃天 / 比上期多玩 5 局 / 新尝试 2 款 / 最高 22100；蜡烛 28–3，与 RC811 一致）、月复盘 `rc812_recap_month_zh.jpeg`（3 局 / 14 分钟 / 2 / 1 / 比上期少 27 局；1 日红烛、2 日绿烛、其余淡线，首尾刻度 1…31）、英文周复盘 `rc812_recap_week_en.jpeg`；日志 `RECAP_OPEN kind=weekly … plays=14 solved=10 ms=3870000 days=5 games=7 new=2 prev=9`、`RECAP_TAB kind=monthly … plays=3 solved=2 ms=810000 prev=30`、`RECAPTESTS RECAP_ARK_SELFTEST PASS 27/27`。

## 四、包与文件

- 最终包：`release/onemore-2.1.0-rc812-debug-signed.hap` **1,103,736,795 B（1052.61 MiB，+30,900 B vs RC811）/ sha256 `6cf560def98d0442bbcdcb8b2fd7317f2ddaabc5ccc9caa56b814af75c51eea1`**；`outputs` 2,230,214,417 B 已删；迷你包 153,223,441 B（sha256 `060d93f2e91276bf06015f25cf19121819244e7640cf25ea440b599c3a6a4683`）仅真机验证用，验后删。
- 改动文件：新增 `entry/src/main/ets/components/CandleChart.ets`；修改 `components/RecapPanel.ets`、`components/StatsTab.ets`、`tools/selfcheck_ai_guardrails.py`；`I18n.ets` 零改动；457 款游戏不变。
- 证据：`out/verify/rc812/`（4 张关键截图 + `rc812_recap_week_en.jpeg`、文本 JSON、`rc812_device.json`、`trend_probe.py`）。

## 五、遗留

- 蜡烛形态目前覆盖：复盘节奏卡（周/月/年）与统计页「近 7 天」；其余统计展示（四宫格/通关率/最常玩）仍为数字与非图表卡片，暂无其它新增图表。后续新图表继续统一用 `CandleChart`、界面不写那两个字。
- 「近 7 天」卡片内蜡烛与上方「今天玩了 N 局」chips、右上 17 局同源同窗口；tiny/手表分支仍只用一行摘要文字（不画蜡烛，避免小屏裁切）。
- 本轮只真机验了折叠托盘 712×215 的 zh 浅色 / en 深色；手机竖屏、其余 30 语与 RTL 未逐语截图（文案均为既有 32 语键，已在 RC811 逐语覆盖）。
- 环境：C 16.4GB / D 15.57GB（均 <20GB 需报）；C/D 已记账 `cleanup-20270101-rc812.json` 与 `_NOW.txt`。
- **2027-01-05 晚饭前**把 v2.1.0 最终正式包放 HP 桌面 `C:\Users\Administrator\Desktop`（不提前、非迷你包）。
