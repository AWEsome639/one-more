# 参与 One More

先说清楚这个项目的性质：HarmonyOS NEXT 原生（ArkTS / ArkUI）、**完全离线、零采集、无广告、无内购**。没有服务端、没有账号系统，用户拿到的是一个装在本地、不联网的 `.hap`。所以这里的大部分工程约束，都是从这个前提出发长出来的。

贡献前建议先读 [`docs/2.1.0-交付总览-20261211.md`](docs/2.1.0-交付总览-20261211.md) 和 [工程笔记 #3](https://github.com/AWEsome639/one-more/issues/3)，能省掉很多来回问的时间。

---

## 一条总原则

> **只写能复算的事实；每条都给出复算命令或证据路径。已知缺口单列，不美化。**

这不只是文档风格，也是验收方式。项目里所有"完成了"的结论，都应该能被一条命令重跑出来。

---

## 本地环境与复算入口

开发路径示例 `D:\work\one-more`（DevEco Studio / HarmonyOS 6.0，API 20）：

```powershell
python tools\check_all.py                 # 一键门禁
python tools\check_howto_langs.py         # 每款游戏规则页 ≥12 语
python tools\check_cjk_leftovers.py       # 译文中残留中文
python tools\check_key_coverage.py         # 字典缺键
python tools\check_review_compliance.py   # 审核合规
python tools\check_achievements.py        # 成就统计
python tools\check_ai_explain.py          # AI 讲解是否真的被调用
bash build.sh assembleHap                 # 构建
```

提 PR 前请至少跑 `check_all.py`（聚合 `tools/check_all.py` 里 `GATES` 列出的 51 项文本门禁：纯标准库、只读仓库内文件，不编译、不开模拟器，本机实测约 150 秒、CI 的 `ubuntu-latest` 约 76 秒，其中 `check_i18n` 单独约 79 秒）。**「一键门禁」不等于全覆盖**：仓库里共 52 个 `check_*.py`（`tools/` 下 51 个 + `工具/check_howto.py`），只有 1 个未接入，且不是「假通过」而是「本地素材」：

- **1 个未接入：`check_submission_assets`**——提审材料本地素材 dry-run。它要核对的 `上架材料/截图-1080x2340/` 与 1024/512/216 图标**没有入库**（`.gitignore` 白名单未放行），干净克隆里必然缺、如实退出 1，接进 `GATES` 就是永久假红。它已去掉顶层 `PIL` 依赖（改标准库读 PNG 的 IHDR，0/1 退出码，精确包名缺失时兜底 `release/` 下最新 `onemore-2.0.1-release-signed-*.app`），本机有素材时单独跑 `python3 tools/check_submission_assets.py`，0 = `ALL PASS`、1 = `HAS FAIL`。

清单与数字都写在 `tools/check_all.py` 顶部注释里。「有退出码但存量为红」与「只报告、退出码不表达结果」两类都已清零：红着的时候不接进门禁，免得一条永远红的门禁被大家学会忽略；修绿了、退出码能表达结果了才接。

**2026-12-15 第二轮：原先红着的 6 个里有 4 个修绿并接进门禁（40 → 44 项）**

| 门禁 | 原存量 | 实际改了什么 |
|---|---|---|
| `check_rtl` | 3 处单边绝对边距 | `Common.ets`、`GamesTab.ets` 徽标 `.margin({ left: 8 })` → `start: LengthMetrics.vp(8)`；`GShogi.ets` 持子行 `.margin({ right: Space.xs, … })` → `end: LengthMetrics.vp(Space.xs)`（持子行是 UI，不是棋盘坐标系，不在白名单内） |
| `check_reset_leak` | 1 处（`GTicTacToe` 的 `bombArmed`） | `reset()` 里补 `bombLeft = 1; bombArmed = false`。原 bug：点了「干扰」进入待选但没落子就重开，新局 `tap()` 先命中炸弹分支、空棋盘无对手子可炸，点任何格都只回一句提示并 return，先手直接软锁 |
| `check_hud_consistency` | 1 处（`GConnectFour` 第 4 块标签） | 4 块 HUD 标签统一为 `.maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow(Ellipsis)`，与仓库里 167 个文件同一写法 |
| `check_state_from_text` | 3 处（`GJunqi4` ×1、`GMorris` ×2） | `GMorris.hint()` 把 `bestMill` 记进新状态字段 `hintMill`，自检改读字段而不是 `msg.indexOf(TG('（能成三）'))`；`GJunqi4` 那 1 处是只写 `console.log` 的 i18n 自检（期望值就是英文词条本身），按白名单机制登记理由 |

四把尺子都先跑 `--self-test` 通过，再实跑退出 0，才接进 `GATES`。

**2026-12-15 第三轮：最后 2 把红的也修绿并接进门禁（44 → 46 项）**

| 门禁 | 原存量 | 实际改了什么 |
|---|---|---|
| `check_focusable` | 4 处可点非交互组件缺 `.focusable`（白名单仍放行 2 处） | 照各文件已有写法补焦点三件套（`.focusable(Tv.on())` + `onFocus/onBlur` + `outline`/`border` + `onKeyEvent(Tv.handleKey)`）：`SettingsTab.ets` 「试一句」`S696`、皮肤色块 `S1217-<d.id>`；`GameHost.ets` 新手提示行沿用顶栏 `focusIdx` 接第 5 位（`focusIdx === 5`，在 0–4 的 4 个顶栏按钮之后）；`LanLobby.ets` 表情 `LL200-<emoji>`（`onKeyEvent` 回调参数改名 `k`，避免遮住 `ForEach` 的表情串 `e`） |
| `check_i18n` | 字典缺 58 条（70 个译文槽） | `I18n.ets` 的 `EXTRA` 逐条补齐：ja 57 / ru 9 / fr 4；游戏名与日/俄文译名对齐 `GameRegistry` 已有写法（如 究極の三目並べ、ナインホール、秩序と混沌、Цзюньци на четверых、Хаул）。补齐后 573 条 × 9 语言无缺，退出码 0；余下「裸中文 12 处 / `@Builder` 传变量 1 处」是警告，不参与退出码，仍如实打印 |

两把尺子都先过自检（`check_focusable --self-test` 5 条反证；`check_i18n` 内建 11 条解析器反证）再实跑退出 0，才接进 `GATES`。`check_all.py` 的单项超时同时从 120 s 提到 300 s：`check_i18n` 要解析 `GameI18n`（5238 条 × 10 语言）并全仓扫裸中文，本机实测约 79 秒，120 s 余量太薄。

**2026-12-15 第四轮：6 个「只报告」补上退出码语义与反证自检，5 个接进门禁（46 → 51 项）**

| 门禁 | 原来只报告的问题 | 改了什么 / 实跑结果 |
|---|---|---|
| `check_hardcoded_zh` | 无 `sys.exit`，跑完必为 0；正则只认单引号 | 补双引号与模板串两种写法，自检 9 条反证；全仓 **0** 处，退出 0 |
| `check_howto_langs` | `main()` 显式 `return 0`（docstring 自己写着「只报告」） | 不足 12 语返回 1，自检 2 条；**394 款全部 ≥12 语**，退出 0 |
| `check_howto_latin_terms` | 列出 29 条疑似未译，但恒退出 0，且没区分正当借用 | 9 个正当拉丁 token 进白名单（`AEIOU` `GOAL` `brunch` `emoji` `tihs` `Enter` `minimax` `Spoonerism` `anagram`，逐条写了理由），白名单外 token 退出 1；**29 处全在白名单**，退出 0 |
| `check_howto_untranslated` | 判据对 9 语一律「含汉字就算没翻」——日文 **1191/1193 条假阳性**，恒退出 0 所以没人发现 | 按语言分开判：ja 必须含假名（1193 条 **0 条无假名**）；ko 汉字只放行 3 处有意的（麻将 `萬`/`筒`、三国棋 `三方`）；其余 7 语仍按 CJK 汉字；任一语言与 zh 原文逐字相同也算。9 语 `bad` 全 0，退出 0，自检 9 条 |
| `check_threshold_expr` | 无 `sys.exit`，跑完必为 0 | 有违反返回 1，自检 4 条；**88 文件 153 条表达式 0 违反**，退出 0 |
| `check_submission_assets` | 算出 `ok` 却只 print；顶层 `import PIL`，缺 Pillow 直接 ImportError 退出 1 | 见上：退出码 0/1 + 去掉 Pillow + 包名兜底；**因素材未入库仍不接入** |

5 个接入脚本都先过 `--self-test` 再实跑退出 0 才接线；在干净克隆上 `python3 tools/check_all.py` 输出 `GATES PASS 51/51`（150 秒）。

**2026-12-15 第五轮：自查发现 `check_rtl` 的目录级白名单在静默放行**

`check_rtl` 长期报「① 方向符号 0 处」，但 `DIR_WHITELIST` 里那条 `entry/src/main/ets/games/*.ets` 一直在放行——实测把这条删掉重跑，①立刻变成 **5 处**（`GContinuousPairedAssociate:418`、`GTidalFour:477/503`、`GWordAssociationRecall:408/418`）。放行明细原本只在 `--verbose` 分支打印，CI 跑的是默认模式，所以**「检查通过」和「检查没看」在日志里长得一样**。

这轮没有把 glob 换成逐条 pin（`games/` 不镜像是 2026-11-08 确认的产品决策，逐条 pin 只会让下一个人重新粘回 glob），改的是它的不可见性：

| 改动 | 效果 |
|---|---|
| 默认输出新增「豁免放行 N 处 / 白名单共 M 条」 | 放行规模进 CI 日志，不再需要 `--verbose` 才看得见 |
| 新增 `EXPECTED_RELEASED = {'dir': 5, 'align': 0, 'edge': 2}` | 只减不增：放行数超额 → **退出 1** 并提示「改 start/end / isRTL 分支，或逐条写理由后再上调」；低于预算 → 提示回收空转名额 |
| 自检 3 条 → 8 条 | 补「非白名单路径不放行」「`games/` 下箭头确被 glob 放行」「`components/` 下不被放行」「预算判定」。此前豁免匹配路径**零覆盖**：目录改名会让检查静默失效而日志全绿 |
| 自检临时目录 `os.remove`+`os.rmdir` → `TemporaryDirectory` | 原写法处理不了嵌套目录 |

负测过：把预算调成 `dir: 3` 时输出 `🔴 豁免放行 5 处 > 预算 3 处` 且退出 1；恢复后 `--self-test` 8/8、实扫 448 个 `.ets` 退出 0、`check_all.py` 仍 `GATES PASS 51/51`，CI run [#5171](https://github.com/AWEsome639/one-more/actions/runs/49440221288) success。

**用 API 提交时两个接口的 base64 语义是相反的**（这轮踩过）：`PUT /contents/{path}` 的 `content` **要 base64**；而 `POST /git/blobs` 的 `content` 默认按 `encoding=utf-8` 当**原文**存——传 base64 进去，GitHub 就把 base64 字符串本身存成文件（`b11b851b` 的 CI #5170 因此 SyntaxError 报红，修正提交 `478f41b8` 加 `-f encoding=base64` 后 #5171 转绿，未改写历史）。对账最可靠的办法是比 blob sha：`git rev-parse origin/main:<path>` 应等于本地 `git hash-object <path>`；`wc -l` 异常小但字节数很大，基本就是无换行的编码文本。

**CI 与本地门禁的分工**：`.github/workflows/ci.yml` 的 `Code Structure Check` 现在跑 4 项仓库结构检查（JSON 语法、`.ets` 非空、LOC 统计、签名口令扫描）+ `tools/check_ci_whitelist.py` 白名单自校验 + **`tools/check_all.py` 的 51 项文本门禁**。2026-12-15 起在 `ubuntu-latest` 上实跑通过：接线时跑出 `GATES PASS 40/40`（run [#5157](https://github.com/AWEsome639/one-more/actions/runs/49428371866)），第二轮把 4 把修绿的门禁接进来后为 `GATES PASS 44/44`（run [#5161](https://github.com/AWEsome639/one-more/actions/runs/49430269672)），第三轮两把接完为 `GATES PASS 46/46`（run [#5163](https://github.com/AWEsome639/one-more/actions/runs/49432976935)），第四轮 5 个只报告脚本接完为 `GATES PASS 51/51`（run [#5165](https://github.com/AWEsome639/one-more/actions/runs/49436089031)，text gates 一步 76 秒）。这些检查要么读 `entry/`、`docs/` 等仓库内文件，要么是自包含的矩阵/表检查，干净克隆就能跑——此前「这些脚本读本机 DevEco 工作区、放不上 runner」的判断对它们不成立。

**仍不在 CI 里的是需要真机与工具链的部分**：`tools/verify_*.sh` 共 7 个脚本仍写着本机 `hdc` 路径（如 `verify_all.sh` 里 `$HOME/Library/Huawei/command-line-tools/...` 与 `/Users/.../One More/...`），PR [#42](https://github.com/AWEsome639/one-more/pull/42) 只清理了 22 个 `tools/*.py` 的仓库内路径。所以**构建、装机、真机验收仍以本地为准**；文本门禁这条线，CI 与本地现在是同一套。

**CI 的 `Verify no secrets committed` 一步**会检查 `storePassword` / `keyPassword` 字段。DevEco 生成的本地密钥密文（`0000001B...` 与 `0000003A...` 两种前缀）在白名单内，不算明文泄漏；本地构建请用 `build-profile.json5.example` 模板，不要提交真实凭据或签名证书（`.p12` / `.p7b` / `.cer`）。这一步的诊断过程和"为什么不放宽门禁"写在 [#2](https://github.com/AWEsome639/one-more/issues/2) 和 [#4](https://github.com/AWEsome639/one-more/issues/4)。白名单正则与本地签名口令前缀是否仍然一致，由 CI 里的 `Verify CI whitelist matches local signing ciphertext` 一步跑 `tools/check_ci_whitelist.py` 自校验——签名材料换前缀时，它会在 push 前报出来，而不是等 Secret scan 连发失败邮件。

---

## 关于数字：请先读这一节

这个项目每天都在推进，**不同文档里的数字是各自交付时点的快照，不是同一时刻的口径**，看着对不上是正常的。例如：

- Profile README / 本仓库 README 顶部：已发布 **355 款（v2.0.1）**，开发中 **v2.1.0 → 394 款 / 18 语言 / 143 个成就**
- `docs/2.1.0-交付总览-20261211.md`：某一 RC 时点的门禁结果
- README 里的规则页语种、`.ets` 文件数表格：另一个 RC 时点

**判定标准只有一个：`tools/check_*.py` 的实跑输出。** 不要为了"让文档看起来一致"去跨文档改数字，也不要把开发中的数字当成已发布事实往外写。对外表述保持"已发布 355 / 开发中 394"双口径。

改了游戏数、语种或成就，请顺带更新对应文档的**时点标注**，而不是只改数字。

---

## 文案与多语言

- 规则页每款 **≥12 语**，UI 文案走 18 语言词表；改文案后跑 `check_howto_langs.py`、`check_cjk_leftovers.py`、`check_key_coverage.py`。
- 译文里残留中文、缺字典键，门禁都会直接拦下，不需要人眼逐条核。
- 新增游戏时，规则页、名称、AI 讲解（若接入）要同步；`check_ai_explain.py` 检查的是**真的被调用**，不只是函数存在。

---

## Issue 与 PR

- Bug / 功能请求用现有模板：`.github/ISSUE_TEMPLATE/`，PR 用 `.github/PULL_REQUEST_TEMPLATE.md`。
- 工程记录类长文用 `[工程笔记]` / `[工程复盘]` 前缀（见 [#3](https://github.com/AWEsome639/one-more/issues/3)、[#4](https://github.com/AWEsome639/one-more/issues/4)），开头注明"不是 bug 报告，不需要处理"。
- **安全问题不要开公开 issue**，按 [`SECURITY.md`](SECURITY.md) 里的私下渠道联系。

---

## 写作索引怎么更新

63 篇工程笔记发在三个仓库的 issue 里，个人站 [`writing.html`](https://awesome639.github.io/writing.html) 按 8 个系列给它们做索引。索引是**派生数据**，不是手写清单：

```sh
# 在 AWEsome639.github.io 仓库里
python3 tools/build_writing_index.py            # 从实时 issue 标题重生成 writing.html
python3 tools/build_writing_index.py --check    # 只校验，不写文件；漂移则退出 1
```

脚本只用标准库 + `gh` CLI，从 `one-more`、`data-science-competitions`、`shihai-nfl-figs` 的实时 issue 标题生成页面，只收 open 且带 `[` 前缀的笔记 issue（网关重试产生的重复 #25 已关闭，以 #21 为准）。`--check` 校验四件事：页面与实时标题逐字节一致；每篇笔记的 `notes:*` label 与所属系列一致；`index.html`（「N notes across 8 series」「Browse all N notes」）和 Profile README（「一共 **N 篇**」）里手写的篇数与实际篇数一致；每个 `notes:*` label 描述尾部的 `(N)` 与该系列条目数一致（这是体系里最后一个手写数字，2026-12-15 纳入校验，负测把 `notes:readme` 改成 `(9)` 时会报 `says 9, index has 3` 并退出 1）。个人站的 `.github/workflows/check-writing-index.yml` 在 push（改到 `writing.html` / `index.html` / `tools/**`）与每周一都会跑 `--check`，漂移会红。

**新增笔记后要做的事**：发 issue 并打上对应系列的 `notes:*` label；把编号加进 `tools/build_writing_index.py` 里该系列的清单；如果该系列 label 描述尾部的 `(N)` 因此变了，一并改掉；重跑索引脚本，并同步 `index.html` 与 Profile README 里手写的篇数。漏掉任何一步 `--check` 都会红——第 61 篇（#41）当时就漏了篇数同步，才补上计数校验；第 62–66 篇（#43–#47）按这几步走完，个人站门禁四项 OK。

---

## 一点期望

这是个一人 + AI 协作的长周期项目，最稀缺的不是代码量，而是**上下文不丢**。所以比起"改得快"，更看重：结论带复算命令、已知缺口照写、降级路径有可观测信号。这三条在前面两次复盘里都付出过代价，写在这里是为了不重复交学费。
