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

提 PR 前请至少跑 `check_all.py`（聚合 `tools/check_all.py` 里 `GATES` 列出的 34 项文本门禁，不编译、不开模拟器）。**「一键门禁」不等于全覆盖**：`tools/` 下另有 18 个 `check_*.py` 尚未接入（6 个只报告、无失败退出码；12 个有退出码但还没逐个确认存量为绿），清单与原因写在 `tools/check_all.py` 顶部注释里。

**CI 与本地门禁的分工要分清**：`.github/workflows/ci.yml` 的 `Code Structure Check` 只做 4 项仓库结构检查（JSON 语法、`.ets` 非空、LOC 统计、签名口令扫描），外加一项 `tools/check_ci_whitelist.py` 白名单自校验；**并不调用**其余 `tools/check_*.py`。原因是这些脚本读的是本机 DevEco 工作区的数据与 RC 快照，`tools/verify_all.sh` / `verify_*.sh` / `工具/` 等脚本里仍有硬编码的本机路径与 hdc 工具链依赖（PR [#42](https://github.com/AWEsome639/one-more/pull/42) 已把 22 个 `tools/*.py` 的仓库内路径改为相对脚本位置，其余尚未清理），放到 ubuntu runner 上不成立。所以 **CI 绿 ≠ 文本门禁过**：前者保证结构与凭据，后者以本地 `check_all.py` 的实跑输出为准。这层覆盖差异是已知缺口，明确写在这里而不是含糊带过。

**CI 的 `Verify no secrets committed` 一步**会检查 `storePassword` / `keyPassword` 字段。DevEco 生成的本地密钥密文（`0000001B...` 与 `0000003A...` 两种前缀）在白名单内，不算明文泄漏；本地构建请用 `build-profile.json5.example` 模板，不要提交真实凭据或签名证书（`.p12` / `.p7b` / `.cer`）。这一步的诊断过程和"为什么不放宽门禁"写在 [#2](https://github.com/AWEsome639/one-more/issues/2) 和 [#4](https://github.com/AWEsome639/one-more/issues/4)。白名单正则与本地签名口令前缀是否仍然一致，由 CI 里的 `Verify CI whitelist matches local signing ciphertext` 一步跑 `tools/check_ci_whitelist.py` 自校验——签名材料换前缀时，它会在 push 前报出来，而不是等 Secret scan 连发失败邮件。

---

## 关于数字：请先读这一节

这个项目每天都在推进，**不同文档里的数字是各自交付时点的快照，不是同一时刻的口径**，看着对不上是正常的。例如：

- Profile README / 本仓库 README 顶部：已发布 **355 款（v2.0.1）**，开发中 **v2.1.0 → 394 款 / 18 语言 / 100 个成就**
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

61 篇工程笔记发在三个仓库的 issue 里，个人站 [`writing.html`](https://awesome639.github.io/writing.html) 按 8 个系列给它们做索引。索引是**派生数据**，不是手写清单：

```sh
# 在 AWEsome639.github.io 仓库里
python3 tools/build_writing_index.py            # 从实时 issue 标题重生成 writing.html
python3 tools/build_writing_index.py --check    # 只校验，不写文件；漂移则退出 1
```

脚本只用标准库 + `gh` CLI，从 `one-more`、`data-science-competitions`、`shihai-nfl-figs` 的实时 issue 标题生成页面，只收 open 且带 `[` 前缀的笔记 issue（网关重试产生的重复 #25 已关闭，以 #21 为准）。`--check` 校验三件事：页面与实时标题逐字节一致；每篇笔记的 `notes:*` label 与所属系列一致；`index.html`（「N notes across 8 series」「Browse all N notes」）和 Profile README（「一共 **N 篇**」）里手写的篇数与实际篇数一致。个人站的 `.github/workflows/check-writing-index.yml` 在 push（改到 `writing.html` / `index.html` / `tools/**`）与每周一都会跑 `--check`，漂移会红。

**新增笔记后要做三件事**：发 issue 并打上对应系列的 `notes:*` label；把编号加进 `tools/build_writing_index.py` 里该系列的清单；重跑索引脚本，并同步 `index.html` 与 Profile README 里手写的篇数。漏掉任何一步 `--check` 都会红——第 61 篇（#41）当时就漏了最后一步，才补上这项计数校验。

---

## 一点期望

这是个一人 + AI 协作的长周期项目，最稀缺的不是代码量，而是**上下文不丢**。所以比起"改得快"，更看重：结论带复算命令、已知缺口照写、降级路径有可观测信号。这三条在前面两次复盘里都付出过代价，写在这里是为了不重复交学费。
