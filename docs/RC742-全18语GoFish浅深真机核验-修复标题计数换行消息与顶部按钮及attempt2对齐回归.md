# RC742 真机验收：GoFish 钓鱼全18语浅/深初始态矩阵，修复共享标题、标题行计数换行、回合消息与顶部按钮，并回滚 attempt1 对齐回归

> 2026-12-26｜最终交付为 **RC742 attempt2**｜起点为已验证的 RC741。对 RC729 原生水彩插画宿主 **GoFish 钓鱼**（`go_fish`）逐语冷启动浅/深初始态，发现四项真实缺陷：① 日语共享页头 `ゴーフィッシュ` 被单行缩字截断；② 本地标题行窄列把 pt/id 标题从词中拆行、ar 标题被挤压；③ 回合提示消息在 fr/pt/ru/id/nl 两行后仍出现省略号；④ 顶部「提示／重开」两枚固定 160vp 按钮溢出内容区、被屏边切平 18px。attempt1 修复了四项缺陷，却因 `Flex` 误用 `justifyContent: Start` 使 15 个单行语种计数失去靠右对齐（zh 计数右缘 583 而非 972），**整版拒收留证**。最终 attempt2 仅把 `justifyContent` 改为 `SpaceBetween` 即恢复两端对齐；最终 36/36 浅深样本完整，本轮新增原生图 **0 张**，累计真正豆包原生入包仍 **24 张/24 款**。

## 一、审计起点、对象与方法

- 起点 HEAD `16a0a7cf9b2425a7c2356f3fc4572253e3468926`（RC741 已提交推送；工作区仅含 RC742 三文件未提交改动）。旧被审包为 RC741 最终 attempt2 签名包：222,374,358 B，SHA-256 `FAFB61014CB96DA339A3B2366745ED2BFAA9353CDBEB45BDECEB8D66BB141EA6`；onemore7 已装 version 2.1.0 / versionCode 2100001。
- 选择原因：`GGoFish.ets` 是 RC729 原生水彩《企鹅纸牌钓鱼》插画宿主，顶部有 2 枚固定 160vp 宽按钮（提示/重开）、7 张手牌按钮与两行回合消息，静态风险高。
- 旧包方法：onemore7 逐语冷启动 `--ps gameId go_fish --ps lang <lang> --ps theme light|dark --ps diff easy`，等插画与 9 个 Button 稳帧，读取完整 UIA `bounds/origBounds`、文字码点、主题日志与原始 PNG；只观察，不点任何按钮。旧包浅色 before 证据：`out/verify/rc742_lang/`（18 语 JSON/UI/PNG、`bounds_summary.json`、整页与特写联系表）。
- 说明：UIA 的 `text` 始终是完整字符串（省略号只发生在真实渲染像素上），因此截断类结论以原始 PNG 整页与原尺寸特写为准。

## 二、旧包 RC741 的四项真实缺陷

### D1｜日语共享页头标题截断

旧包 ja 共享标题 `ゴーフィッシュ`（7 个全角码点，编码长度 7 低于通用 `n.length>12` 门槛）单行缩字后仍被截成省略号；UIA 边界 `[216,184][377,219]`，文本完整。内部游戏标题完整。

修复：`GameHost.ets` 的 `narrowLongTitle()` 既有带括号全角视觉宽度白名单末尾追加 `|| (this.gameId === 'go_fish')`（半角 1／全角 2，`units>12` 走两行分支）。最终 ja 共享标题边界 `[186,149][364,253]`，两行完整。

### D2｜本地标题行拆词与挤压

旧包本地标题行为加权 `Row`（标题 `layoutWeight(1)`，计数为第二项）：

- pt `Pesca` 被从词中拆成两行（localBounds `[108,502][246,628]`，高 126px）；
- id `Memancing` 同样被拆（`[108,502][315,628]`，高 126px）；
- ar RTL 下标题被挤压（`[709,491][972,653]`，高 162px）。

修复：`GGoFish.ets` 标题行改为可换行 `Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween, alignItems: ItemAlign.Center, space: { main: LengthMetrics.vp(Space.sm), cross: LengthMetrics.vp(Space.xs) } })`；标题 `Text` 保持 `FontSize.lg/Bold` 并 `maxLines(1).flexShrink(0)`，计数 `Text` 保持 `FontSize.sm/Palette.violet` 并 `maxLines(1).flexShrink(0)`；两者可并排时标题靠起始边、计数靠末边（RTL 自动镜像），并排不下时才把整段计数移到下一行。最终：pt 标题 `[108,502][255,565]`（单行）、id `[108,510][404,573]`、ar `[708,491][972,572]`；pt/id/ar 计数整段换行：pt `[108,583][804,632]`、id `[108,591][735,640]`、ar `[401,590][972,653]`。

### D3｜回合提示消息省略

旧包回合消息（`maxLines(2)` + 默认字号 14fp + 省略回退）在 fr/pt/ru/id/nl 两行后仍截断，漏掉尾词。最终 `Text(this.msg)` 改为 `maxFontSize(FontSize.sm).minFontSize(FontSize.micro)` + `heightAdaptivePolicy(TextHeightAdaptivePolicy.MAX_LINES_FIRST)`，保留 `maxLines(2)`、`Ellipsis` 回退与颜色/宽度。最终 18 语浅/深消息特写全部两行完整无省略号（fr `…demander si l’adversaire a la même valeur`、ru `…есть ли у соперника карта того же ранга`、nl `…of de tegenstander dezelfde waarde heeft` 等）。

### D4｜顶部按钮溢出被切平

旧包两枚固定 160vp（480×114px）按钮共溢出内容区 126px：LTR 右钮右缘、ar RTL 左钮左缘被屏边切平 18px（before zh 两钮 `[108,816][588,930]` 与 `[618,816][1080,930]`；ar 两钮 `[492,892][972,1006]` 与 `[0,892][462,1006]`）。

修复：两钮保留 `FontSize.sm`、高 38vp（114px）、紫色底白字／主题底墨色、`hint()`／`reset()`／LAN 重开处理器，只把固定 `width(160)` 改为等权 `layoutWeight(1)`。最终 18 语两钮均为 `[108,816][525,930]` 与 `[555,816][972,930]`（各 417×114px），不再越界。

### D5｜attempt1 对齐回归与 attempt2 回滚

首版 attempt1（HAP 222,373,732 B，SHA-256 `53D41C70152F210E128F3F5CAF70F0C979EDFBB96E3266193590B8A33A1BBB4B`，17:50:47.36→18:14:27.10 约 1419.74 秒）四项缺陷在浅深两主题均修复通过，但 `Flex` 用了 `justifyContent: FlexAlign.Start`，使可并排的 15 个单行语种计数紧跟标题而非靠右：zh/zh-Hant 计数右缘 583（修复前 972）、en 923、ja 933、ko 661、fr 915、es 856、de 958、ru 958、it 843、tr 971、vi 754、hi 711、nl 952、pl 779。**整版拒收**，归档 `out/rc742_attempt1_rejected_counts_no_longer_right_aligned.hap`、`out/verify/rc742_attempt1_rejected/` 与 `_dark/`，不提交、不发布。

最终 attempt2 仅把 `GGoFish.ets` 中该 `Flex` 的 `justifyContent` 从 `FlexAlign.Start` 改为 `FlexAlign.SpaceBetween`，其余源码、自检与护栏不变。

## 三、实现改动与护栏

仅改以下文件（均为最小范围渲染/命名修复）：

- `entry/src/main/ets/pages/GameHost.ets`：全角视觉宽度两行标题白名单追加 `go_fish`，注释同步 RC732~RC742；不改通用门槛与其他语言判据。
- `entry/src/main/ets/games/GGoFish.ets`：引入 `LengthMetrics`；标题行自加权 `Row` 改为可换行 `Flex`（`SpaceBetween`、`flexShrink(0)`、`maxLines(1)`）；回合消息启用自适应字号（sm→micro，两行优先）；两顶部按钮由固定 `width(160)` 改为 `layoutWeight(1)`；新增三处 RC742 注释。7 张手牌按钮、168vp 原生插画、卡牌/计分/AI/联机/重开逻辑与全部 DICT 文案未动。
- `tools/selfcheck_ai_guardrails.py`：5 处旧全角标题白名单断言同步追加 `go_fish`；新增 RC742 护栏核对上述源码形态与未改项；总检查 **87 项**，横幅 `RC742_GUARDRAIL_SELFCHECK`。
- 说明：attempt1 与 attempt2 之间仅 `justifyContent` 一个词不同（`Start`→`SpaceBetween`）。

## 四、最终包（仅 attempt2）

- 文件：[onemore-2.1.0-rc742-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc742-debug-signed.hap>)
- 大小 **222,373,737 B ≈ 212.072 MiB**；较 RC741 最终包 **−621 B**，较被拒收 attempt1 **+5 B**。
- SHA-256 **`1EDBA5E22F1884C066F533E45448E6E5254E400A4AF0EC0E5D691DF099E53776`**；release 与 entry 产物同 SHA。
- 构建：attempt2 首次 18:39:56 启动的构建被宿主重启中断（日志仅 `started`）；19:45:17.02 经独立进程重新启动，`BUILD SUCCESSFUL in 22 min 10 s 518 ms`（CompileArkTS 20 min 50 s 379 ms），HAP 落盘 20:07:48.17，`WRAPPER_DONE 20:07:51.28`，`HVIGOR_EXIT=0`。
- onemore7 安装成功，version 2.1.0 / versionCode 2100001，`updateTime=1798287169264`。attempt1 的哈希与 HAP 仅作为拒收证据，不是交付包。

## 五、最终 attempt2 浅/深全 18 语结果

最终 onemore7 浅色 18 次、深色 18 次冷启动采集：**36/36 `ready=true`、`seenArt=true`**，主题日志 `THEMEDBG game=go_fish dark=false/true forcedTheme=light/dark` 逐语匹配，36 张最终 PNG SHA-256 全局互异且全部不同于 attempt1 的 36 张。采集说明（如实）：浅色 vi 首次未就绪、重试一次成功；浅色 hi 首拍恰逢发牌电脑四张同点数自动成书（玩家 7 张、电脑 3 张、成书 0:1、牌堆 38，合法随机初态），为统一初态重拍得常规 7:7/0:0/38；暗色 zh 前三次冷启动均落到桌面（`ready=false`，非应用缺陷），补拍一次成功。

### 5.1 计数右对齐恢复（15 个单行语种，浅/深一致）

| 语言 | attempt1 计数右缘（拒收） | 最终右缘 | 最终计数 bounds |
|---|---|---|---|
| zh / zh-Hant | 583 | **972** | `[635,562][972,611]` |
| en | 923 | **972** | `[377,562][972,611]` |
| ja | 933 | **972** | `[551,544][972,605]` |
| ko | 661 | **972** | `[613,544][972,605]` |
| fr | 915 | **972** | `[350,539][972,588]` |
| es | 856 | **972** | `[401,541][972,590]` |
| de | 958 | **972** | `[342,541][972,590]` |
| ru | 958 | **972** | `[385,549][972,598]` |
| it | 843 | **972** | `[414,537][972,586]` |
| tr | 971 | **972** | `[440,541][972,590]` |
| vi | 754 | **972** | `[538,541][972,590]` |
| hi | 711 | **972** | `[565,526][972,582]` |
| nl | 952 | **972** | `[325,545][972,594]` |
| pl | 779 | **972** | `[463,541][972,590]` |

- 15 语的计数水平位置（x1、x2）与修复前 RC741 旧包逐语一致（±2px）：右对齐已恢复，非新排法。
- 垂直位置：zh/en/ja/ko/es/de/it/tr/vi/hi/pl 与修复前一致；fr +2px、nl +4px、ru +8px 的行盒中心差异来自 `Row→Flex`（attempt1 已存在、非 attempt2 引入），无裁切、无叠压，消息/规则/按钮边界与 attempt1 逐项相同。
- 换行语种 3 个（pt / id / ar）：计数保持整段换到下一行且与 attempt1 完全相同——pt `[108,583][804,632]`、id `[108,591][735,640]`、ar `[401,590][972,653]`；本地标题保持单行与 attempt1 相同（pt `[108,502][255,565]`、id `[108,510][404,573]`、ar `[708,491][972,572]`）。

### 5.2 其它文案/控件/插画

- 共享标题文本与 bounds 18 语与 attempt1 逐项相同（ja `ゴーフィッシュ` `[186,149][364,253]` 两行完整；zh-Hant `釣魚` 等不变）。
- 本地标题文本、计数文本、回合消息文本、规则文本 18 语与 attempt1 相同；`sharedBounds/localBounds/msgBounds/ruleBounds` 逐项相同（±1px）。
- 9 个 Button（提示、重开、7 张手牌）：18 语两主题「提示/重开」文案与外框全部与 attempt1 相同、全部启用；手牌为随机发牌（198×210px 网格位置固定），不比较牌面文字。
- 原生插画：RC729 原创水彩《企鹅纸牌钓鱼》保持原 168vp 尺寸，实际 **504×504px**；36/36 `artBounds === origBounds`，两主题逐像素 `pixel_visibility_18lang.json` / `pixel_visibility_18lang_dark.json` 均为 `all18ArtFull=true`、`all18AboveHomeIndicator=true`，每语顶边 1488–1576px、底边（不含）1992–2080px，浅深一致。
- 整页联系表浅/深各 3 张、回合消息原尺寸特写浅/深各 3 张逐页目视：18 语标题、计数、两行消息、规则、9 个按钮、504px 插画全部完整无省略号/裁切；「提示/重开」原尺寸特写 `top_final_page2/3` 与 `top_dark_final_page2/3`（12 语）目视完整，`top_final_page1`/`top_dark_final_page1` 已生成未逐张另称目视；`headers_*`、`locals_*` 特写已生成未逐张另称目视（整页联系表与消息特写已覆盖）。

## 六、门禁、回归与证据

- 永久自检：**`RC742_GUARDRAIL_SELFCHECK PASS 87/87`**。最终文档同步后门禁：**`GATES PASS 51/51`**（含 LANLINK、DOCCHECK、OVERVIEWSYNC、AIDISPLAY 57、I18NPH keys 7180/placeholderKeys 2036）；直接 **`AICHECK 57/57`**（`ADVISORY_INLINE 3/3`）。输出 `out/rc742_selfcheck.txt`、`out/rc742_gates.txt`、`out/rc742_ai_direct.txt`。
- 验收断言 `out/rc742_accept.cjs`：`EVIDENCE_PASS true`，`issues=none`；逐语回执 `out/verify/rc742_final_evidence.json`。
- 证据：旧包 before `out/verify/rc742_lang/`；attempt1 拒收 `out/verify/rc742_attempt1_rejected/` 与 `_dark/`；最终浅色 `out/verify/rc742_final/`、深色 `out/verify/rc742_final_dark/`（各 18 语 JSON/UI/PNG、`bounds_summary.json`、`pixel_visibility_18lang*.json`、`audit_*_final_page1..3.png`、`messages_*_final_page1..3.png`、`top_*_final_page1..3.png`、`headers_*`、`locals_*`）；脚本 `out/rc742_audit_lib.cjs`、`rc742_run_matrix.cjs`、`rc742_summarize.cjs`、`rc742_accept.cjs`、`analyze_rc742_final.py`、`contact_rc742_final.py`、`contact_rc742_dark.py`、`rc742_top_final.py`、`rc742_top_dark.py`、`rc742_details_final.py`、`rc742_details_dark.py`；回执 `out/rc742_meta.json`。
- 模拟器收尾：onemore7 已停止（`start_emu7b.cmd` 冷启动，`hw.ramSize=3072` 未改）。

## 七、边界

- 全 18 语浅/深只覆盖 **GoFish 第一轮 easy 的初始紧凑态、onemore7 单设备**：未点任何手牌/「提示」/「重开」，未验证问牌后 AI 应手、成书、牌堆耗尽、胜负/平局、提示文案、重开、多局统计、存档、其他难度、联机或折叠设备（onemore_fold）；不把初始态通过外推为整局验证。
- `Flex` 换行分支只在 pt/id/ar 三语实际触发；其它 15 语只测并排单行分支。消息自适应字号的具体缩放值未插桩；省略号消失以原始 PNG 目视与原尺寸特写为证。`hi` 首拍的四张同点数自然成书是随机发牌合法结果，已重拍为常规初态，仅此说明不构成缺陷。
- 其它游戏/页面/新语言仍在长期目标内；`rc1723-all-languages-matrix` 继续 active，`rc1731-art-remaining-spaces` 待续，整体大目标 active。
