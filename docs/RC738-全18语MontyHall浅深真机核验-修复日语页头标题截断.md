# RC738 真机验收：Monty Hall 全18语浅/深矩阵，修复日语页头标题截断

> 2026-12-26｜最终包 RC738｜起点为已验证的 RC737。本轮继续按「每个改动覆盖全部随包语言」审计 RC729 新增原生水粉插画《小山羊与红车》的 **Monty Hall 三门问题**。旧 RC737 包全18语浅色初始新局真机实测：仅发现 **1种语言、1处真实可见截断**——日语共享页头标题 `モンティ・ホール` 被省略为 `モンティ・…`。官方译文本身已正确，游戏内标题、18语三扇门按钮与底部 `提示(4)/重开` 均完整，未发现其他按钮截断或漏译。最终只在 `GameHost.ets` 既有窄屏全角视觉宽度两行标题白名单追加 `monty_hall`，不改官方译名、字号规则、控件、玩法、DICT或插画。最终浅/深18语全部通过，新增原生图 **0张**，累计真正豆包原生入包仍 **24张/24款**。

## 一、审计起点与旧包发现

- 起点 HEAD `46f8198c685fa3ea7d51ac0ef6aba276df7a0b3f`（RC737已提交推送，工作树clean）。旧被审包为 RC737 最终签名包，222,375,145 B，SHA-256 `26351BCB1E0411FA186FADF9CAE2EE97D8A2CB789BAEE227B9E3EDE7821FFE10`；onemore7已装 version 2.1.0 / versionCode 2100001，`updateTime=1798256498486`。
- 选择原因：`GMonty.ets` 是 RC729 原生144vp水粉插画宿主；初始有三扇可点门与底排提示/重开。其共享页头标题在多种语言较长，需检查窄屏换行、省略号和控件文案是否完整。
- 旧包方法：onemore7逐语冷启动 `--ps gameId monty_hall --ps lang <lang> --ps theme light --ps diff easy`，等待小山羊红车插画出现并取初始新局稳定帧；不点门、不点提示/重开。旧证据 `out/verify/rc738_lang/`：18语JSON/原始PNG、`before_summary.json`、整页联系表 `audit_before_page1..3.png`、共享页头原尺寸特写 `headers_before_page1..3.png`、底部提示/重开原尺寸特写 `bottom_before_page1..3.png`，以及三扇门按钮特写 `buttons_before_page1..3.png`。

### 1.1 修复前唯一确认的缺陷

| 位置 | 语言 | 官方既有译文 | 旧RC737实际PNG | 旧UIA标题边界 |
|---|---|---|---|---|
| 共享页头标题 | ja | モンティ・ホール | `モンティ・…` 单行省略 | `[216,184][377,219]` |

- 完整日文名共 **8个码点**：モ、ン、テ、ィ、・、ホ、ー、ル，逐字符全角视觉宽度合计16。`GameHost.narrowLongTitle` 先检查 `n.length > 12`，8个码点不命中；通用路径随后单行缩字仍不足，以省略号截断。此前仅 Mastermind、ShutBox、Blackjack、VideoPoker 被加入「按全角视觉宽度判断」白名单。
- 同一UIA `text`/`originalText` 始终保存完整官方名 `モンティ・ホール`，所以必须以真实PNG和原尺寸特写判截断，不能只看UIA文本。
- 游戏内部日文标题 `モンティ・ホール`、状态/回合/提示计数、玩法说明与规则段落显示完整，并非DICT缺译或错误译名。

### 1.2 其余控件与文案

- 每语初始可见 **5个Button**：三扇门 `1 / 2 / 3`，以及 `提示 (4)`、`重开`。旧包与新包全部启用，本轮没有点按任何游戏按钮。
- 三扇门按钮各 **268×312px**；底部两枚各 **423×114px**，为 `FontSize.sm`14fp、高38vp、默认水平内边距、`layoutWeight(1)`。尽管底排在旧包静态上存在长译文风险，逐语实拍与三张底部原尺寸特写确认18语全部完整：包括俄语 `Подсказка (4)`、意大利语 `Suggerimento (4)`、波兰语 `Podpowiedź (4)`、德语 `Hinweis (4)`、土耳其语 `Yeniden başlat` 等，未发现省略号。
- 除日语共享页头外，其余17语共享标题旧包均完整：拉丁短名单行；德语 `Monty-Hall-Problem`、西/葡/意 `Problema de Monty Hall`、俄语 `Парадокс Монти Холла`、越南语 `Bài toán Monty Hall`、土耳其语 `Monty Hall Problemi`、印地语 `मॉन्टी हॉल समस्या` 等按既有长名分支完整换行；阿语RTL单行完整。未发现新漏译、缺字或规则截断。

## 二、最小修复

仅修改 [GameHost.ets](<D:/work/one-more/entry/src/main/ets/pages/GameHost.ets>) 的 `narrowLongTitle()`：

- 在原本带括号的全角视觉宽度白名单末尾追加 `|| (this.gameId === 'monty_hall')`，仍紧接在 `video_poker` 后；同步更新上方RC732~RC738说明注释。
- 既有判据原样复用：窄屏 `Bp.width < 420` 且码点数不超过12时，仅对本分支游戏逐字符计算视觉宽度（半角1、全角2），`units > 12` 才走已有两行标题路径。日文 `モンティ・ホール` 16>12命中，恢复完整两行。
- **没有**修改字体、字号阈值、窄屏条件、其他游戏的既有白名单分支或长标题通用规则；**没有**缩短/重写 `モンティ・ホール` 或其他官方名称。
- `GMonty.ets`、`GameI18n.ets`、DICT、门、主持人逻辑、保持/换门按钮、提示、概率、计分、AI、联机、日志、存档、权限与RC729原生插画全部未改；无新词条、无译文值变化。
- `tools/selfcheck_ai_guardrails.py`：原有4处对标题白名单的永久断言同步为新条件；新增RC738永久断言核对仅追加 `monty_hall`、仍用半角1/全角2且`units>12`、官方日文名仍是 `モンティ・ホール`、内部本地化标题与144vp小山羊红车图保留、底部控件源码保留。总检查从83增至 **84项**，此前所有护栏保留。

## 三、最终包

- 文件：[onemore-2.1.0-rc738-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc738-debug-signed.hap>)。
- 大小 **222,375,099 B ≈212.073 MiB**，较 RC737最终包 **−46 B**。
- SHA-256 **`FDFD8B4C24CD89A127E59FE429F6709DB4A6EBABE3C6EC7B14BA5114AB41D9BF`**。
- `HVIGOR_EXIT=0`；12:17:30.80→12:47:03.85，约 **1773.05秒（29分33.05秒）**；共享GameHost重编译耗时较长，但一次成功。release包与entry默认产物SHA-256相同。
- onemore7安装成功，最终证据采集时 version 2.1.0 / versionCode 2100001，`updateTime=1798260777355`。

## 四、最终浅/深18语真机结果

方法：最终包在同一onemore7上逐语冷启动初始新局easy，浅色18次与深色18次独立采集，保存UIA、PNG、主题日志并等待原生插画出现。最终浅色在 `out/verify/rc738_final/`，深色在 `out/verify/rc738_final_dark/`。

- 36个最终样本全部 `ready=true`、`seenArt=true`；每语5按钮全部存在、全部启用，游戏仍处 phase0 初始选门稳定态，未点任何门。
- 深色日志 **18/18** `THEMEDBG game=monty_hall dark=true`，浅色 **18/18** `dark=false`。
- 36张最终PNG的SHA-256全局互不相同；加旧包18张浅色合共54张也全部不同。最终重建后截图字节/哈希均不同，但结构核对表明仅日语的UIA可见边界发生变化，其余17语UIA标题/按钮/插画边界与旧包逐项相同。
- 浅/深之间全部18语的标题边界、按钮文本/边界/启用状态、插画边界逐项相同。
- **唯一UIA变化是日语共享标题**：`[216,184][377,219]` → `[186,149][364,253]`，由单行窄字恢复为完整两行，未改其他语言边界。
- 按钮外框在36样本中一致：三扇门各 **268×312px**；底部两枚各 **423×114px**，所有5枚启用。未改按钮样式或处理器。

| 语言 | 共享页头标题最终实际显示 | 底部按钮完整文案（LTR左/右；ar为RTL） | 小山羊红车插画边界（浅深相同） |
|---|---|---|---|
| zh | 三门问题 | 提示 (4) / 重开 | `[324,1596][756,2028]` |
| zh-Hant | 三門問題 | 提示 (4) / 重開 | `[324,1596][756,2028]` |
| en | Monty Hall | Hint (4) / Restart | `[324,1620][756,2052]` |
| ja | モンティ・ホール（修复后完整两行） | ヒント (4) / リスタート | `[324,1669][756,2101]` |
| ko | 몬티 홀 | 힌트 (4) / 재시작 | `[324,1643][756,2075]` |
| fr | Monty Hall | Indice (4) / Recommencer | `[324,1596][756,2028]` |
| es | Problema de Monty Hall | Pista (4) / Reiniciar | `[324,1627][756,2059]` |
| de | Monty-Hall-Problem | Hinweis (4) / Neustart | `[324,1596][756,2028]` |
| pt | Problema de Monty Hall | Dica (4) / Reiniciar | `[324,1627][756,2059]` |
| ru | Парадокс Монти Холла | Подсказка (4) / Заново | `[324,1673][756,2105]` |
| it | Problema di Monty Hall | Suggerimento (4) / Rigioca | `[324,1639][756,2071]` |
| ar | مسألة مونتي هول | تلميح (4) / إعادة اللعب（RTL；视觉右列为提示、左列为重开） | `[324,1624][756,2056]` |
| tr | Monty Hall Problemi | İpucu (4) / Yeniden başlat | `[324,1596][756,2028]` |
| vi | Bài toán Monty Hall | Gợi ý (4) / Khởi động lại | `[324,1575][756,2007]` |
| id | Masalah Monty Hall | Petunjuk (4) / Mulai ulang | `[324,1596][756,2028]` |
| hi | मॉन्टी हॉल समस्या | संकेत (4) / पुनः आरंभ करें | `[324,1586][756,2018]` |
| nl | Monty Hall-probleem | Hint (4) / Herstarten | `[324,1596][756,2028]` |
| pl | Problem Monty Halla | Podpowiedź (4) / Restart | `[324,1596][756,2028]` |

### 4.1 实际目视

- 旧包三张浅色整页联系表、三张原尺寸共享页头特写、三张原尺寸底部按钮特写以及三扇门特写全部已打开。旧包日语页头确认显示 `モンティ・…`，其余17语页头完整；所有18语底部 `提示计数` 与 `重开` 完整。
- 最终浅色三张 `out/verify/rc738_final/final_page1..3.png`、深色三张 `out/verify/rc738_final_dark/dark_final_page1..3.png` 已全部实际打开逐页查看。
- 最终浅色三张原尺寸页头 `headers_final_page1..3.png` 与三张原尺寸底部按钮 `bottom_final_page1..3.png` 已打开；深色原尺寸页头/底部也生成在最终深色目录，深色三张整页联系表已逐页确认。
- 结果：RC738日语共享页头完整两行显示 `モンティ・` / `ホール`，不再有省略号；游戏内部日文标题仍完整，回合/胜利/提示计数、正文、规则与小山羊红车插画均无被新两行标题挤压或遮挡。其他17语共享标题与旧包逐项不变，未出现新截断或回退。阿语RTL保持右侧返回/提示与门序列视觉 `3,2,1`，控件均可读；其余语言三扇门 `1,2,3` 与底部两枚完整，浅深配色清楚。

### 4.2 原生小山羊红车插画

- RC729原生原创水粉《三扇门后的小山羊与红车》保持 `width(144).height(144)`、`borderRadius(22)`，onemore7实测 **432×432px**，两主题18语均 `artWidth=432`、`artHeight=432`。
- 各语标题与说明换行高度不同，插画顶边在浅深两主题位于1575–1673px，底边（不含）2007–2105px；浅/深每语边界一致，修复前后也完全一致，日语新两行页头未挤动插画。
- `pixel_visibility_18lang.json` 与 `pixel_visibility_18lang_dark.json`：两主题均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**；逐像素确认top..top+431共432行均为插画，无裁切，最低底边2105px仍远在2340px屏内与手势条上方。
- 本轮未生成、替换或新增插画资源，累计真正豆包原生入包仍 **24张/24款**。

## 五、门禁与证据

- 永久自检：**`RC738_GUARDRAIL_SELFCHECK PASS 84/84`**；`out/rc738_selfcheck.txt`。
- 最终仓库门禁：**`GATES PASS 51/51`**，含 `LANLINK PASS`、`DOCCHECK PASS`、`OVERVIEWSYNC PASS`、`AIDISPLAY PASS`（57款讲解有显示路径）、`I18NPH PASS keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`；`out/rc738_gates.txt`。
- 直接AI复核：`AICHECK 57/57 款有可复算讲解/建议`、`ADVISORY_INLINE 3/3`；`out/rc738_ai_direct.txt`。
- 设备证据：`out/verify/rc738_final_evidence.json`；旧包before `out/verify/rc738_lang/`，最终浅色 `out/verify/rc738_final/`、深色 `out/verify/rc738_final_dark/`含逐语JSON、UI树、PNG、`bounds_summary.json`与像素可见性报告。构建/提交回执在 `out/rc738_meta.json`。
- 模拟器最终已停止，`hw.ramSize=3072`已恢复。

## 六、边界

- 全18语浅/深仅覆盖 **Monty Hall 初始新局、简单难度、onemore7单设备、phase0选门界面**。本轮未点击任何门或控件；三扇门与底部按钮初始均已启用，但启用后的结果状态未实拍。
- `GMonty`的phase1主持人开山羊门后的两枚动态决策按钮（保持原门/换到另一扇门）、phase2揭晓/下一轮、三扇门的实际选择、提示、概率讲解、胜利/结算、其他难度、AI/联机、多局/历史均未在本轮运行态逐语验证；这些隐藏状态的按钮另有带门编号的长文案，仍需后续专项审计，不能由本轮phase0通过推导它们也无截断。
- 其他原生插画宿主及未覆盖页面仍可能存在同类窄标题/窄控件问题，继续逐游戏审计；未新增随包语言、全局皮肤/风格包或端侧模型。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`待续，整体大目标保持active。
