# RC814：蜡烛走势形态推广 III —— 统计页「近 7 天」三行蜡烛（游玩局数 / 通关局数 / 游玩时长）+ 手机竖屏真机验证（第 102 轮）

> 2027-01-02 第 102 轮｜**最终包 `release/onemore-2.1.0-rc814-debug-signed.hap` 1,103,759,517 B（1052.63 MiB，较 RC813 +6,648 B）/ SHA-256 `b29a349a278ac0014aea93f31f6019f840eee2e94d1dc28042193ee4e876b7cd`**；**457 款 / 32 语 / 52 道门禁**；`GATES PASS 52/52`；`RC804_GUARDRAIL_SELFCHECK PASS 151/151`（新增 RC814 检查块）；**零新增 i18n 键**（复用既有「游玩局数」「通关局数」「游玩时长」×32 语）；界面与代码不出现那两个字连写。

## 一、背景（奥森 2027-01-01 深夜：「K 线在 One More 里多放，别放别的形式，界面不用写出来」）

- RC811（复盘节奏卡）→ RC812（共享 `CandleChart` + 统计页「近 7 天」单行）→ RC813（一局到底「近7日」+ 结算弹窗「最近 7 局」）之后，本轮把统计页「近 7 天」升级成一组蜡烛小仪表：**主图「游玩局数」+ 副图「通关局数」+ 副图「游玩时长」**（像行情软件的主图 + 量能副图）。
- 同一次 `computeTrend()` 扫描同时产出三条序列（同一 7 个自然日、同一批日号），零新增网络/存储/权限。
- 本轮同时补上 **手机竖屏（onemore7 1080×2340 → 360×780vp）真机验证**：RC811 复盘、RC812 近 7 天蜡烛、RC813 结算「最近 7 局」与一局到底「近7日」首次在手机竖屏实拍成立（此前只有折叠托盘 712×800 证据）。

## 二、实现（`entry/src/main/ets/components/StatsTab.ets`）

- 字段：新增 `private trendSolved: number[] = [];`、`private trendMins: number[] = [];`（与既有 `trendKey/trendValues/trendLabels/trendCaption` 同一记忆化缓存）。
- `computeTrend()`：在一次 `GameLog.recent(LOG_WINDOW)` 扫描里，对落在「今天及前 6 个自然日」的记录同时累计：
  - `vals[idx] += 1`（局数，同 RC812）；`if (recs[i].ok) { solved[idx] += 1; }`（通关局数）；`msSum[idx] += Math.max(0, recs[i].ms)`（毫秒）；
  - 扫描后 `mins[k] = Math.round(msSum[k] / 600) / 100`（分钟，0.01 分钟精度 = 0.6 秒，非负）；
  - 末尾 `this.trendSolved = solved; this.trendMins = mins;`。
- 访问器：`trendSolvedVals()`、`trendMinVals()`（复用 `computeTrend()` 缓存）。
- `recentStats()` 卡片（非 tiny / 非手表分支，`this.weekStat().total > 0` 内）：
  - 小标签 `this.t('游玩局数', 'Rounds played')`（xxs inkFaint）→ 主图 `CandleChart(values: trendVals(), labels: trendLbls(), chartH: 50, spacing: 2, showLabels: true)` → 既有「最活跃的一天」说明；
  - 小标签 `this.t('通关局数', 'Rounds cleared')` → 副图 `CandleChart(values: trendSolvedVals(), chartH: 34, spacing: 2, showLabels: false)`；
  - 小标签 `this.t('游玩时长', 'Time played')` → 副图 `CandleChart(values: trendMinVals(), chartH: 34, spacing: 2, showLabels: false)`；
  - 三行共用同一批日号刻度（只在主图下画一次）；平盘在浅色为灰蓝短横线、深色为浅灰短横线（`CandleChart` 既有 `flat` 逻辑）。
- `I18n.ets` **未改动**：三条标签均为 RC811 已入库的 32 语键（`游玩局数` / `通关局数` / `游玩时长`）；457 款 / 32 语不变。

## 三、`tools/selfcheck_ai_guardrails.py`
- 新增 **RC814 检查块**：`StatsTab` 含 `trendSolved/trendMins` 字段、三项累计语句（`solved[idx] = solved[idx] + 1;`、`msSum[idx] = msSum[idx] + (recs[i].ms > 0 ? recs[i].ms : 0);`、`mins[k] = Math.round(msSum[k] / 600) / 100;`）、赋值与访问器、三条标签 `Text(this.t('游玩局数', 'Rounds played'))` / `Text(this.t('通关局数', 'Rounds cleared'))` / `Text(this.t('游玩时长', 'Time played'))`、`values: this.trendSolvedVals(),` / `values: this.trendMinVals(),`、`CandleChart({` 恰 3 处、`chartH: 34,` 与 `showLabels: false` 各 2 处、`K线` 不在文件；并检查三条键在 I18n EXTRA 行 30 语齐全。

## 四、验证

- `tools/selfcheck_ai_guardrails.py` → **RC804_GUARDRAIL_SELFCHECK PASS 151/151**（`out/verify/rc814_selfcheck.log`）。
- `tools/check_all.py` → **GATES PASS 52/52**（`out/verify/rc814_gates.log`）。
- 构建：hvigor `BUILD SUCCESSFUL in 1 min 26 s 478 ms`（无 I18n 改动，增量构建；对比 RC813 改 I18n 时 40 分钟）。
- **手机竖屏真机（onemore7 phone AVD，1080×2340 → 360×780vp，480dpi；1024MB/4 核临时配置验后恢复 3072/4；131 秒开机）**：
  - 注入 `playlog.jsonl` 70 条（62 条基础 + 6 条 `choice_reaction_time` 12-31 + 2 条 01-02 凌晨 宝石迷阵 6600 / 数独 1300）与 prefs `omrDailyHistory` 7 天 + `recent`。期望窗口（今天 2027-01-02，12-27…01-02）：**局数 1,2,3,4,8,3,2 = 23；通关 1,1,3,3,6,2,2 = 18；时长分钟 1.67,12,12,19.5,11.47,13.5,8.95**；最活跃 12月31日 8 局。
  - **zh 浅色统计页**：文本 `📊 近 7 天`、`游玩局数`、`最活跃的一天：12月31日，8 局`、`通关局数`、`游玩时长`、`今日`、`通关率`；实拍三行蜡烛（主图红红红红红绿绿带刻度 27 28 29 30 31 1 2；通关副图 28/30/2 为灰十字平盘；时长副图 29 为灰十字平盘），下方 `今日 8 分 57 秒`、`通关率 78% (18/23)`、`23 局` 全部与注入数据一致。截图 `out/verify/rc814/rc814_stats3_phone_zh.jpeg`。
  - **en 深色统计页**：`📊 Last 7 days` / `23 rounds` / `Rounds played` / `Busiest day: Dec 31, 8 rounds` / `Rounds cleared` / `Time played` / `Today 8 min 57 sec` / `Clear rate 78% (18/23)`；暗底红绿蜡烛与浅灰平盘十字清晰。截图 `rc814_stats3_phone_en_dark.jpeg`。
  - **周期复盘（手机竖屏，RC811 补证）**：周 `22 局 / 1 小时 17 分钟 / 17 通关 / 6 活跃天数 / 比上期多玩 13 局 / 新尝试 3 款 / 最高 宝石迷阵 22100`；节奏蜡烛 28–3（红红红红绿绿绿，31 日 8 局最高红烛、1 日大绿烛…）；`最活跃的一天：12月31日，8 局`；最常玩 选择反应 6 局 / 4 分钟 / 最高 1680、宝石迷阵 5 局 / 17 分钟 / 最高 22100…；单列纵向布局正常。截图 `rc814_recap_phone_zh.jpeg`。
  - **结算弹窗「最近 7 局」（手机竖屏，RC813 补证 + 守卫验证）**：① 全新设备无日志 → 从首页「玩过的」分段（prefs `recent` 注入）进「选择反应」，答完 10 题 → 结算弹窗**不显示**蜡烛，日志 `SCORETREND gid=choice_reaction_time n=0 max=0`（<2 局不画守卫）；② 推入 70 条日志后再玩一局 → 结算弹窗 `最近 7 局` + 7 根蜡烛（红红绿红绿红 + 最后一根 1680→0 大绿烛）+ `SCORETREND gid=choice_reaction_time n=7 max=1680`；窄屏（宽<460）下按既有 `tinyScreen` 规则隐藏成就区与提示区，蜡烛照常显示（只按高度 ≥480 守卫）。截图 `rc814_result_phone_zh.jpeg`。
  - **一局到底「近7日」（手机竖屏，RC813 补证）**：首页「经典」分类 → 滚动到「再来一局」→ idle 界面 `近7日` 7 根蜡烛（27–2，红红绿红绿红红）+ 刻度 `27 28 29 30 31 1 2`，`OMRTEST self=PASS / flow=PASS`；maxWidth 260 在 360vp 宽居中。截图 `rc814_omr_phone_zh.jpeg`。
  - 备注（真机环境）：全新 AVD 首次启动弹 App 自身「隐私说明」对话框（`privacyAgreed` 缺失）；`files/` 目录不可由 hdc 新建文件 —— 先真玩一局让应用自己创建 `playlog.jsonl`，之后 hdc 覆盖成功（70 条校验 sha `b6049019d2997958`）。
  - 验后恢复：prefs 推回原始 296B（sha 一致）、playlog 置空（0B）；停模拟器、config 恢复 3072/4、tmp qcow2 删、迷你包删。

## 五、包与文件

- 最终包：`release/onemore-2.1.0-rc814-debug-signed.hap` **1,103,759,517 B（1052.63 MiB，+6,648 B vs RC813）/ sha256 `b29a349a278ac0014aea93f31f6019f840eee2e94d1dc28042193ee4e876b7cd`**；`outputs` 2,230,273,261 B 已删；迷你包 153,241,685 B（sha256 `204a00a7535100bfba97868338bdad752105d9b4bef2e62d00c5fb500b0b3993`）仅真机验证用，验后删。
- 改动文件：`entry/src/main/ets/components/StatsTab.ets`、`tools/selfcheck_ai_guardrails.py`；新增本文件；`I18n.ets` 零改动；457 款 / 32 语不变。
- 证据：`out/verify/rc814/`（5 张截图：`rc814_stats3_phone_zh.jpeg`、`rc814_stats3_phone_en_dark.jpeg`、`rc814_recap_phone_zh.jpeg`、`rc814_result_phone_zh.jpeg`、`rc814_omr_phone_zh.jpeg`；`texts_*.json`；`probe814.py`；注入数据与回读）。

## 六、遗留

- 本轮三行蜡烛只在**手机竖屏 onemore7（360×780vp）**实拍验证过；折叠托盘 712×800 未复拍三行版本（RC812 已在折叠托盘验过主图单行；代码为同一列布局、`Bp.isSm()/tiny` 分支未改）。
- 副图「游玩时长」按 0.01 分钟精度取整；单日总时长 < 0.6 秒时该日仍为 0（淡横线）——正常游玩不会出现。
- 结算弹窗蜡烛仍只在高 ≥480vp 屏幕显示；7 局全 0 分的游戏不画（有意守卫）；手机竖屏宽度<460 时成就列表按既有 `tinyScreen` 规则隐藏（非本轮引入）。
- 手机 AVD 首次启动需 `privacyAgreed`（测试注入）；其 `files/` 目录不可由 hdc 新建文件（需先由应用创建）。
- 环境：C 16.38GB / D 13.5GB（均 <20GB 需报；D 降因 onemore7 AVD 本次运行写入）；cleanup 记 `cleanup-20270102-rc814.json` 与 `_NOW.txt`。
- **2027-01-05 晚饭前**把 v2.1.0 最终正式包放 HP 桌面 `C:\Users\Administrator\Desktop`（不提前、非迷你包）。
