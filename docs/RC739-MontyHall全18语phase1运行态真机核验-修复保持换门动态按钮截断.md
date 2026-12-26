# RC739 真机验收：Monty Hall 全18语 phase1 运行态矩阵，修复“保持／换门”动态按钮截断

> 2026-12-26｜最终包 RC739｜起点为已验证的 RC738。RC738只读验证了 Monty Hall 初始 phase0；本轮继续啃它明确遗留的运行态：在 onemore7 上每语真实点选第一扇门，等待主持人打开一扇山羊门进入 **phase1 决策界面**，再拍真实画面。结果发现 **11种语言共16处**动态按钮被省略号截断，严重程度远高于上一轮的单个日语页头。最终只给这两枚带门编号的 `保持 {0} 号门／换到 {0} 号门` 按钮加左右2vp内边距，并使用项目既有已验证的单行自适应字号（14fp上限、10fp下限、`MIN_FONT_SIZE_FIRST`）；不改译文、按钮外框、半宽等宽布局、44vp高度、配色、处理器或任何逻辑。最终 phase1 浅/深18语全部完整，新增原生图 **0张**，累计真正豆包原生入包仍 **24张/24款**。

## 一、运行态审计起点与方法

- 起点 HEAD `c7d298ec2f845326afb94f2148b76d751f3ab848`（RC738已提交推送，工作树clean）。旧被审包为 RC738 最终签名包，222,375,099 B，SHA-256 `FDFD8B4C24CD89A127E59FE429F6709DB4A6EBABE3C6EC7B14BA5114AB41D9BF`；onemore7已装 version 2.1.0 / versionCode 2100001，`updateTime=1798260777355`。
- 旧包与最终包都用同一运行态驱动：onemore7逐语冷启动 `--ps gameId monty_hall --ps lang <lang> --ps theme light|dark --ps diff easy`，先等 phase0 原生小山羊红车插画与5个Button就绪；读取第一扇门Button真实边界，发 `uitest uiInput click <centerX> <centerY>` 点选该门；等待主持人开山羊门、UIA出现7个Button并留稳帧，再保存最终UIA、原始PNG及 `THEMEDBG/MONTY_PICK/MONTY_HOST` 日志。每语都是全新随机局，只点这一扇门一次；没有伪造状态、没有直接改组件状态或日志。
- 每语日志实际记录 `MONTY_PICK round=1 pick=1` 与 `MONTY_HOST round=1 opened=2|3`，证明已通过真实交互进入 phase1，而非静态摆拍。小山羊／汽车位置与主持人打开的门是引擎随机结果；不同轮次换门目标可能为2号或3号门。原始 `tapped` 文本、坐标、结果及全部日志保存在每语JSON。
- 旧包运行态证据 `out/verify/rc739_phase1/`：18语JSON/原始PNG、`before_summary.json`、整页联系表 `audit_before_page1..3.png`、最终原尺寸决策按钮特写 `decision_before_page1..3.png`。初次驱动误用 `uiInput tap` 收到工具用法提示且画面保持phase0，已改用有效 `uiInput click` 并确认 MONTY 日志；失败探测未纳入数据。

## 二、旧 RC738 包 phase1 发现

### 2.1 缺陷汇总

每语 phase1 共7个Button：三扇门已禁用并以 `🚪/🐐` 等门面展示；中间新增两枚启用决策钮；底排 `提示(4)` 与 `重开` 仍启用。两枚决策钮为同一Row各 `layoutWeight(1)`，外框各 **423×132px**、间隔18px；左钮是主题浅底深字“保持”，右钮是紫底白字“换到”（阿语RTL时主题浅底保持钮在视觉右侧，紫色换门钮在视觉左侧）。原样式为 `FontSize.sm`14fp默认水平内边距。

原尺寸PNG与实际联系表确认：**7语完整，11语共16处被省略号截断**。UIA `text` 在旧包仍保存完整译文，因此缺陷来自真实渲染像素，不能以UIA文本冒充通过。

| 语言 | 旧包截断位置（左保持／右换门；ar按RTL） | 完整官方译文 | 旧包实际PNG可见 |
|---|---|---|---|
| en | 换门 | Switch to door 3 | `Switch to …` |
| fr | 保持 | Garder la porte 1 | `Garder la …` |
| fr | 换门 | Passer à la porte 3 | `Passer à la …` |
| es | 保持 | Quedarse con la puerta 1 | `Quedarse con…` |
| es | 换门 | Cambiar a la puerta 2 | `Cambiar a la …` |
| de | 换门 | Zu Tür 2 wechseln | `Zu Tür 2 …` |
| pt | 保持 | Ficar com a porta 1 | `Ficar com a …` |
| pt | 换门 | Trocar para a porta 3 | `Trocar para a …` |
| ru | 保持 | Остаться у двери 1 | `Остаться у …` |
| ru | 换门 | Перейти к двери 2 | `Перейти к …` |
| it | 换门 | Passa alla porta 3 | `Passa alla …` |
| tr | 换门 | Kapı 3 ile değiştir | `Kapı 3 ile …` |
| id | 换门 | Pindah ke pintu 3 | `Pindah ke …` |
| nl | 换门 | Wissel naar deur 3 | `Wissel naar …` |
| pl | 保持 | Zostań przy drzwiach 1 | `Zostań przy …` |
| pl | 换门 | Przejdź na drzwi 2 | `Przejdź na …` |

- **完全未截断的7语**：zh `保持 1 号门／换到 3 号门`（或当轮随机换到另一门）、zh-Hant、ja `ドア1のまま／ドア3に変える`、ko `문 1 유지／문 2(으)로 변경`（当轮随机）、ar RTL两枚、vi、hi。上述旧包期望换门编号对应当次实际随机 `opened`，见旧包JSON日志；这些编号仅单个数字改变，语言文案本身已完整保留，本轮没有任何DICT改写。
- 旧包其它元素：三扇门门面与禁用态正常，主持人打开的山羊门可见；回合/提示计数、胜负目标、提示消息、规则段、底排 `提示(4)/重开` 全部完整。18语旧包和最终包所有按钮外框、启用状态及插画边界完全相同，说明问题只在动态标签排版，不是布局错位。小山羊红车插画在旧包phase1仍可见且完整，但桌面/页头等其他页面不由此推导无缺陷。

## 三、最小修复

仅修改 [GMonty.ets](<D:/work/one-more/entry/src/main/ets/games/GMonty.ets>) 中 `if (this.phase === 1 && !this.over)` 分支的两枚既有决策钮：

- 保留 `Button(TG2('保持 {0} 号门', this.pick + 1))`、`Button(TG2('换到 {0} 号门', this.otherClosed(this.pick, this.opened) + 1))`、`FontSize.sm`14fp上限、`fontWeight(Bold)`、`height(44)`、`layoutWeight(1)`、Row `Space.xs`、左 `theme.surfaceAlt/theme.ink`、右 `Palette.violet/#FFFFFF`、`onClick decide(false/true)` 全部不变。
- 两枚各追加 `.padding({ left: 2, right: 2 })` 释放默认水平留白，并追加项目已在 RC686 日期选项验证过的同类 `labelStyle`：
  - `minFontSize: 10`、`maxFontSize: FontSize.sm`、`maxLines: 1`、`overflow: TextOverflow.Ellipsis`、`heightAdaptivePolicy: TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST`。
  - 先保持较大字号，只有真实超宽的标签才在10–14fp内自动缩小；短标签无需缩小。仍为单行、半宽等宽按钮，没有换行、叠放、改宽度权重、改高度或改变原有配色。
- 底排 `提示(4)/重开`、三扇门控件、标题、消息文案、DICT、GMonty阶段/概率/计分/AI/联机/日志、GameHost白名单、原生水粉插画与其它游戏全部未改。没有任何译文缩短或替换。
- `tools/selfcheck_ai_guardrails.py` 新增RC739护栏：锁定两处 `labelStyle` 的上下限与策略、两枚决策钮仍14fp/Bold/44vp/layoutWeight1及原两配色、`decide(false/true)` 与原始TG2标签保留、底排仍两枚38vp与提示/重开源码保留、插画保留。总永久检查从84增至 **85项**，此前全部护栏保留。

## 四、最终包

- 文件：[onemore-2.1.0-rc739-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc739-debug-signed.hap>)。
- 大小 **222,374,572 B ≈212.073 MiB**，较 RC738最终包 **−527 B**。
- SHA-256 **`25AFE46CCA54727C76319E4B6B2535E1FD6947ACF70961A99A134CAFF36F2C93`**。
- `HVIGOR_EXIT=0`；13:50:15.93→14:01:00.55，约 **644.62秒（10分44.62秒）**；仅GMonty与自检增量，release包与entry默认产物SHA-256相同。
- onemore7安装成功，最终证据采集时 version 2.1.0 / versionCode 2100001，`updateTime=1798265289455`。

## 五、最终 phase1 浅/深18语运行态结果

最终包用同一真实驱动逐语进入 phase1：浅色18次与深色18次独立冷启动、各点击首扇门一次并等待7个Button与插画稳帧。最终浅色在 `out/verify/rc739_final/`，深色在 `out/verify/rc739_final_dark/`。

- 36个最终样本全部 `readyPhase1=true`、`seenArt=true`；每语初始phase0有5个Button，点选后phase1为7个Button：前三门禁用，后4（保持、换门、提示、重开）全启用。日志含真实 `MONTY_PICK/MONTY_HOST`，最终深色18/18 `THEMEDBG game=monty_hall dark=true`，最终浅色18/18 `dark=false`。
- 36张最终PNG的SHA-256全局互不相同；与旧包18张phase1合共54张也全部不同。旧包与最终包之间、浅色与深色之间，18语全部7个按钮的外框坐标与启用状态、插画边界逐项相同；修复只改变动态标签实际字形排版，没移动或缩小按钮外框。
- 固定尺寸：三扇门各 **268×312px**；两枚决策钮各 **423×132px**；底排两枚各 **423×114px**。按钮等宽、两列对齐、无重叠或截掉其他内容。
- 所有18语最终原尺寸特写确认两枚动态标签完整、无省略号。原本完整的7语保留大字号外观；11种受影响语言中，较长译文以更小但仍清楚的字形完整放入原胶囊。实际自适应字号未插桩读取；可确认的契约是上限14fp、下限10fp、单行优先缩字，最终全部在按钮边界内。

| 语言 | 旧RC738 phase1 | 最终浅色“保持”／“换门”（完整） | 最终深色“保持”／“换门”（完整；随机门号可不同） |
|---|---|---|---|
| zh | 完整 | 保持 1 号门／换到 3 号门 | 保持 1 号门／换到 3 号门 |
| zh-Hant | 完整 | 保持 1 號門／換到 3 號門 | 保持 1 號門／換到 2 號門 |
| en | 换门截断 | Keep door 1／Switch to door 3 | Keep door 1／Switch to door 2 |
| ja | 完整 | ドア1のまま／ドア3に変える | ドア1のまま／ドア3に変える |
| ko | 完整 | 문 1 유지／문 2(으)로 변경 | 문 1 유지／문 2(으)로 변경 |
| fr | 两枚均截断 | Garder la porte 1／Passer à la porte 2 | Garder la porte 1／Passer à la porte 3 |
| es | 两枚均截断 | Quedarse con la puerta 1／Cambiar a la puerta 3 | Quedarse con la puerta 1／Cambiar a la puerta 3 |
| de | 换门截断 | Tür 1 behalten／Zu Tür 2 wechseln | Tür 1 behalten／Zu Tür 3 wechseln |
| pt | 两枚均截断 | Ficar com a porta 1／Trocar para a porta 3 | Ficar com a porta 1／Trocar para a porta 3 |
| ru | 两枚均截断 | Остаться у двери 1／Перейти к двери 2 | Остаться у двери 1／Перейти к двери 2 |
| it | 换门截断 | Tieni la porta 1／Passa alla porta 2 | Tieni la porta 1／Passa alla porta 2 |
| ar | RTL两枚均完整 | أبقِ الباب 1／انتقل إلى الباب 2 | أبقِ الباب 1／انتقل إلى الباب 2 |
| tr | 换门截断 | Kapı 1 kalsın／Kapı 2 ile değiştir | Kapı 1 kalsın／Kapı 2 ile değiştir |
| vi | 完整 | Giữ cửa 1／Đổi sang cửa 3 | Giữ cửa 1／Đổi sang cửa 2 |
| id | 换门截断 | Tetap pintu 1／Pindah ke pintu 2 | Tetap pintu 1／Pindah ke pintu 3 |
| hi | 完整 | दरवाज़ा 1 रखें／दरवाज़ा 3 पर जाएँ | दरवाज़ा 1 रखें／दरवाज़ा 2 पर जाएँ |
| nl | 换门截断 | Blijf bij deur 1／Wissel naar deur 3 | Blijf bij deur 1／Wissel naar deur 3 |
| pl | 两枚均截断 | Zostań przy drzwiach 1／Przejdź na drzwi 3 | Zostań przy drzwiach 1／Przejdź na drzwi 3 |

- 阿语RTL：主题浅底“保持”在视觉右侧、紫色“换门”在视觉左侧，两枚均完整；其余LTR左保持右换门。门面与提示计数/规则/底排保持正常。英文、德文、土耳其文、印尼文、荷兰文等之前只有换门被截的语言，现在左钮仍显大、右钮完整缩入；法/西/葡/俄/波两枚都完整，没有一侧以省略号冒充修复。

### 5.1 实际目视

- 旧包三张phase1整页联系表与三张原尺寸动态按钮特写已全部打开，逐语确认上表16处真实省略号。
- 最终浅色三张 `out/verify/rc739_final/final_page1..3.png`、最终深色三张 `out/verify/rc739_final_dark/dark_final_page1..3.png` 已全部实际打开逐页查看；最终浅色三张 `decision_final_page1..3.png` 与深色三张 `decision_dark_final_page1..3.png` 原尺寸特写也已打开。标题、提示消息、三扇门状态、两枚决策钮、底排两枚和规则完整，颜色未改：浅色主题浅底深字与紫底白字清楚；深色主题深灰底白字与紫底白字清楚，禁用门按既有状态淡化。
- 所有最终样本两枚决策文字都完整收在胶囊内，无双行溢出、硬切、叠压、遮盖相邻按钮或挤出插画。对长西语/葡语/俄语/波兰语等，长标签明显比短标签小；未改字号上限，也未发现文字模糊到不可辨。未做对比度数值认证或实际字号测量，不把视觉通过写成量化可访问性认证。

### 5.2 原生小山羊红车插画

- RC729原生原创水粉《三扇门后的小山羊与红车》保持 `width(144).height(144)`、`borderRadius(22)`，onemore7 phase1实测 **432×432px**，两主题18语均 `artWidth=432`、`artHeight=432`。
- phase1比phase0增加决策Row后，插画在浅深两主题都位于y=1601–1736px起，底边（不含） **2033–2168px**，各语浅/深相同且修复前后完全一致；最深日语2168仍在2340px屏内且远高于手势条约2310px阈值。
- `pixel_visibility_18lang.json` 与 `pixel_visibility_18lang_dark.json`：两主题均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**；逐像素确认top..top+431共432行均为插画，无裁切，无因新自适应文字的高度变化而受挤压。
- 本轮未生成、替换或新增插画资源，累计真正豆包原生入包仍 **24张/24款**。

## 六、门禁与证据

- 永久自检：**`RC739_GUARDRAIL_SELFCHECK PASS 85/85`**；`out/rc739_selfcheck.txt`。
- 最终仓库门禁：**`GATES PASS 51/51`**，含 `LANLINK PASS`、`DOCCHECK PASS`、`OVERVIEWSYNC PASS`、`AIDISPLAY PASS`（57款讲解有显示路径）、`I18NPH PASS keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`；`out/rc739_gates.txt`。
- 直接AI复核：`AICHECK 57/57 款有可复算讲解/建议`、`ADVISORY_INLINE 3/3`；`out/rc739_ai_direct.txt`。
- 设备证据：`out/verify/rc739_final_evidence.json`；旧包phase1 `out/verify/rc739_phase1/`，最终浅色 `out/verify/rc739_final/`、深色 `out/verify/rc739_final_dark/`含逐语JSON、UI树、PNG、`bounds_summary.json`、`pixel_visibility_18lang*.json`与联系表/原尺寸特写。构建/提交回执在 `out/rc739_meta.json`。
- 模拟器最终已停止，`hw.ramSize=3072`已恢复。

## 七、边界

- 全18语运行态浅/深只覆盖 **Monty Hall 第一轮、简单难度、onemore7单设备、实际点选第一扇门后刚进入phase1的稳帧**。每语只点首扇门一次，汽车/山羊位置由真实引擎随机；最终样本保持门号均为1、换门目标实际出现2或3，从未在运行时抽到“换到1号门”这一数值组合，虽然同一模板仅替换单个数字，仍不把它冒充已实拍。
- 本轮**没有点按两枚决策钮**；因此保持或换门之后的phase2揭晓、胜/负分支、下一轮、提示、目标达成/通关、历史/统计、AI/联机状态与多轮/其他难度均未端到端验证。源码处理器、启用状态和永久护栏已保留，但不由样式验证推导整局运行态全通过。
- 自适应字号下限10fp是项目既有机制，用于极长译文仍较紧凑；未对每语实际生效字号、对比度数值或盲文/超大系统字号另行测量认证。其他游戏及未触达的隐藏状态仍可能存在类似窄控件/长译文问题，继续逐游戏、逐状态审计；未新增语言、全局皮肤/风格包或端侧模型。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`待续，整体大目标保持active。
