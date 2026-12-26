# RC734 真机验收：Blackjack 全18语浅/深矩阵，修复底部按钮截断、日语标题与繁体中文漏译

> 2026-12-26｜最终包 **RC734 attempt3**｜起点为已验证的 RC733。本轮按「每个改动覆盖全部随包语言」继续审计近期加过原生插画的 **21点 Blackjack**。真机发现：顶部“要牌/停牌”18语完整，但底部“提示/下一局/收手”在 **11语共17处**被省略号截短；日语页头标题被截；繁体中文还有 **5条既有文案直接显示英文**（3个按钮+自然21点/平局两条结果消息）。最终只改通用按钮布局/字号权重、扩展已有全角标题白名单并修正繁体中文译文值，无新词条、无玩法逻辑或插画改动。**最终第三版包**在浅/深各18语初始态全部通过，真实自然21点结算的繁体中文实拍也全中文。本轮新增原生图0张，累计真正豆包原生入包仍 **24张/24款**。

## 一、审计起点与旧包真机结果

- RC733已提交推送，HEAD `ae5b3ec4c7e1377c4035a237d7f43978fddc8942`，工作树clean；其最终包SHA-256 `AA3D037AF64CFA1E7053F566150CECD1395677ADA14FE3F0E6DEA1F3A9716624`。
- 静态检查 `GBlackjack.ets` 发现顶部两按钮虽宽417px，底部三按钮却只268px且 `FontSize.xs13`、没有缩小默认内边距；译文含俄语 `Следующий раунд`、`Забрать выигрыш`、印尼语 `Putaran berikutnya`、荷兰语 `Volgende ronde` 等长词。它也保留RC730新增的小海豹纸牌原生水粉图，因此作为下一款全语种压力样本。
- 修复前固定使用旧RC733最终包在onemore7（1080×2340，3x密度）逐语执行 `aa start ... --ps gameId blackjack --ps lang <lang> --ps theme light --ps diff easy`；等待小海豹图与五个按钮就绪，让初始牌局稳定后取UIA实拍。旧包18语均到达 ready 初始态、`下一局`均禁用。旧包图、UIA、结果与原生分辨率特写在 `out/verify/rc734_lang/`：`before_summary.json`、`audit_before_page1..3.png`、`headers_before_page1..3.png`、`buttons_before_page1..3.png`。

### 1.1 修复前真实截断与繁体中文漏译

原生分辨率按钮特写与最终旧包PNG目视确认，UIA文本虽保存完整译文，但以下标签视觉上带省略号。**顶部两枚“要牌/停牌”18语均完整；底部修复前只有 zh、en、ja、fr、es、de、pt 七语全完整。**

| 控件（既有词条） | 视觉截断语言数 | 修复前实际显示的截断 |
|---|---:|---|
| 底部 `提示` | 3 | ru `Подсказка`→`Подск…`；it `Suggerimento`→`Sugge…`；pl `Podpowiedź`→`Podpo…` |
| 底部 `下一局` | 7 | zh-Hant `Next round`→`Next …`（且是英文漏译）；ko `다음 라운드`→`다음 라…`；ru `Следующий раунд`→`Следу…`；vi `Tiếp theo`→`Tiếp …`；id `Putaran berikutnya`→`Putara…`；nl `Volgende ronde`→`Volgen…`；pl `Następna runda`→`Nastę…` |
| 底部 `收手` | 7 | ru `Забрать выигрыш`→`Забра…`；ar `سحب الأموال` 被省略号截断；tr `Para çekme`→`Para …`；id `Tarik tunai`→`Tarik …`；hi `नकद निकालें`→`नकद …`；nl `Uitbetalen`→`Uitbet…`；pl `Wypłać się`→`Wypła…` |

- 合计 **17处底部按钮显示**，涉及 zh-Hant、ko、ru、it、ar、tr、vi、id、hi、nl、pl 共 **11语**。俄语“提示/下一局/收手”三枚全截；波兰语“提示/下一局/收手”三枚全截；印尼语、荷兰语各有两枚。初始“下一局”因未到结算阶段而禁用淡化，仍可清楚看到省略号；启用态由真实自然21点结算截图复核完整。
- **页头标题**：原生成标题栏特写确认仅日语 `ブラックジャック`→`ブラック…` 被截；其余17语标题完整（长名原本已走两行分支）。游戏内容里的正式大标题是完整日文，问题仅在共享顶栏。
- **繁体中文英文漏译**：旧包按钮实际显示 `Hit`、`Stand`、`Next round`，而同一界面筹码、提示、收手、脚注均为繁体中文。词典审计还发现该游戏两条结果消息的 `zh-Hant` 值也是英文：`Blackjack！1.5 倍`→`Blackjack! Pays 1.5×`；`平局，退回下注`→`Push — bet returned`。其中自然21点英文在调试中真实起手A+K时被自动结算实拍到（归档 `out/verify/rc734_attempt2_superseded_zhHant_message/bonus_natural_blackjack_zh-Hant.png`）。印尼语 `Hit/Stand`、土耳其语 `Stand` 属既有借词，本轮不改；只纠正明确同界面混用英文的繁体中文值。
- 其余正文、筹码/下注、脚注、牌面数字在初始态目视完整；小海豹图原本底边2060–2138px，在屏内未裁切。

## 二、最终修复：两行对齐加宽、按字宽分配底部三列、修繁体中文

### 2.1 `entry/src/main/ets/games/GBlackjack.ets`

仅改两行操作按钮的留白/字号/权重，保留全部既有 `TG('要牌')`、`TG('停牌')`、`TG('提示')`、`TG('下一局')`、`TG('收手')`，无新文案、无缩写译文：

- **两行左右内边距均从 `Space.md`（16vp）收为 `Space.xxs`（2vp）**。外层 GameHost 原本已有20vp侧距，两行现在都从x66延伸到1014px、外缘对齐，不再内缩到x108–972。
- **顶部两按钮**：原 `FontSize.sm`（14）、`layoutWeight(1)`、行距 `Space.sm`（10vp）均不变；因行更宽，每枚由417px（139vp）变 **459px（153vp）**，高仍120px（40vp）。背景/描边/字色与启用态完全保留：要牌 `phase===1 && !over → hit()`；停牌同条件 → `stand()`。
- **底部三按钮**：仍单行、等高120px（40vp）、等总宽312vp，不再相等列宽。`FontSize.xs`（13）→**`FontSize.xxs`（12）**，三枚都加 `.padding({ left: 2, right: 2 })`，行距 `Space.sm`（10vp）→`Space.xxs`（2vp）。按实际译文宽度分配权重：**提示 `layoutWeight(0.88)`、下一局 `1.14`、收手 `1.10`**（总和3.12，对应88/114/110vp）。UIA实测宽 **提示264px、下一局342px、收手330px**，LTR x依次 `[66,330]`、`[336,678]`、`[684,1014]`，高均120px；阿拉伯语RTL镜像顺序为提示最右 `[750,1014]`、下一局居中 `[402,744]`、收手最左 `[66,396]`。颜色/描边来自 `Skin.altBg(this.theme.surfaceAlt)` 与 `this.theme.ink` 未改；提示保持始终可点→`hint()`；下一局保持 `phase===3 && !over → nextRound()`；收手保持始终可点→`cashOut()`。
- 牌靴/发牌/点数/庄家17停/自然21点1.5倍/保险或下注/提示算法/日志/存档均未动；RC730 `blackjack_seal_pups_cards_art` 188vp原生图未动；无新权限/资源。

### 2.2 `entry/src/main/ets/pages/GameHost.ets`

RC732加入的全角视觉宽度判据（窄屏、原有 `n.length>12` 不命中时，仅对白名单游戏按半角1/全角2累计，>12走既有 `xxs12` 紧凑两行分支）仅把 `blackjack` 加入带括号的白名单。日语 `ブラックジャック` 8个片假名/促音共计16>12，命中后页头完整两行显示，UIA边界由 `[216,184][377,219]` 变 `[186,149][331,253]`；其余17语标题边界与旧包逐一相同。未改其他游戏、其他语言判据或官方译名。带括号条件保持 `check_lan_lobby_sync.py` 的挂载分支解析正确，**LANLINK PASS**。

### 2.3 `entry/src/main/ets/core/GameI18n.ets`（仅5个 zh-Hant 既有值）

不改键数量或其它语言，只把繁体中文漏译改回中文：

| 既有键 | 修复前 zh-Hant | 最终 zh-Hant |
|---|---|---|
| `要牌` | Hit | **要牌** |
| `停牌` | Stand | **停牌** |
| `下一局` | Next round | **下一局** |
| `Blackjack！1.5 倍` | Blackjack! Pays 1.5× | **21 點！賠 1.5 倍** |
| `平局，退回下注` | Push — bet returned | **平手，退回下注** |

前三条在最终包所有 zh-Hant 初始/结算实拍可见；第四条在最终包真实自然21点实拍显示为「**21 點！賠 1.5 倍（115）**」；第五条的“平手”结果没有刻意刷出，由自检锁定词典值并在最终包编译/gates验证，未冒充已实拍平局。`tools/selfcheck_ai_guardrails.py` 的RC734护栏同时锁定五个 zh-Hant 值、布局/权重/处理器/颜色/顶部字体、RC730资源和标题白名单，并保留所有旧护栏，自检从80项扩到 **81项**。

### 2.4 试错与拒收记录（未把第一版当最终品）

- **attempt1 拒收**：HAP 222,371,625 B / SHA-256 `01367C66CE843D9E5C41D3085E11CD98BA5A5B202F82F032E0720C949BDB9349`。第一版已把底部三枚都改 `xxs12`、加左右2vp内边距与2vp间距，但保持等宽104vp。UIA字符串全是完整，实际PNG特写仍看见俄语 `Следующий …`、`Забрать …` 与印尼语 `Putaran …` 三处省略号；不接受为最终，归档 `out/rc734_attempt1_rejected_ru_id_trunc.hap` 与 `out/verify/rc734_attempt1_rejected_ru_id_trunc/`。它修复了其余处、确认问题只在最长三列宽度分配。
- **attempt2 不发布**：HAP 222,371,613 B / SHA-256 `644DA3107529A29C2DA136728F9BD796A8E0699DD6C8A8E830E5636A8D6A438E`。改用权重0.88/1.14/1.10后，关键语种原尺寸图确认全部初始态标签完整；但补拍期间真实自然21点暴露 zh-Hant 动态赔付消息仍为英文，并审计出“平局”亦英文。因词典尚需改动，第二版不冒充终版，归档 `out/rc734_attempt2_superseded_zhHant_message.hap` 与 `out/verify/rc734_attempt2_superseded_zhHant_message/`，仅作拒收/比较证据。
- **attempt3 最终**：保持第二版布局样式，只修正上述两条 zh-Hant 结果消息；最终包重新完整安装并重拍所有36样本，以下数据全部来自attempt3。

## 三、最终包

| 项目 | 最终值 |
|---|---|
| 包 | `release/onemore-2.1.0-rc734-debug-signed.hap`（attempt3） |
| 大小 | **222,371,568 B ≈ 212.070 MiB** |
| SHA-256 | `F5E0997B2DC136591CAE35872CEBFEF95C9E06B5CEF38675ED3E929DA09ACC01` |
| release / entry | 同SHA，`entrySame=true` |
| 最终构建 | `HVIGOR_EXIT=0`；attempt3 08:31:59.66→08:33:11.72（+08:00），**72.06秒**（相对首版只改词典值，增量很快）；首版全量编译为07:23:02.17→07:46:01.82约1379.65秒，attempt2布局重建约668.62秒 |
| 相对RC733最终 | 222,363,711→222,371,568，**+7,857 B**（源码/词典改动，无新增媒体资源）；相对attempt2 −45 B |
| 真机 | onemore7，versionName 2.1.0 / versionCode 2100001，安装 `updateTime=1798245602041` |

## 四、最终真机矩阵：浅色18语 + 深色18语

最终第三版安装后，逐语新启动 Blackjack，18语浅色+18语深色全部取初始稳定态：`ready=true`、`seenArt=true`、`下一局`禁用、`提示/收手`可按、顶部“要牌/停牌”可按。每主题18张PNG与36份UIA/JSON完整，36张最终PNG SHA-256全局不同。证据：

- 浅色 `out/verify/rc734_final/`：`final_page1..3.png`、`<lang>.png`、`<lang>_ui.json`、`bounds_summary.json`、`pixel_visibility_18lang.json`；另含 `bonus_natural_blackjack_zh-Hant.png/.json`。
- 深色 `out/verify/rc734_final_dark/`：`dark_final_page1..3.png`、同套UIA/像素；另含 `bonus_natural_blackjack_hi_dark.png/.json`。
- 总证 `out/verify/rc734_final_evidence.json`、`out/rc734_meta.json`、`out/rc734_selfcheck.txt`、`out/rc734_gates.txt`及副本。

### 4.1 每语最终显示的完整文案

三行按钮大小/坐标见2.1：顶排x `[66,525]`与`[555,1014]`，底排LTR x `[66,330]`/`[336,678]`/`[684,1014]`；阿拉伯语镜像。下表为浅色最终实测，深色18语标题/按钮UIA边界与文本逐项相同。每语纵向位置由标题/脚注换行决定、证据JSON逐语保留。

| 语言 | 页头标题 | 顶部上排（两枚） | 底部左→右（LTR；ar按RTL语义） |
|---|---|---|---|
| zh | 21 点 | 要牌 / 停牌 | 提示 / 下一局 / 收手 |
| zh-Hant | 21 點 | 要牌 / 停牌 | 提示 / 下一局 / 收手 |
| en | Blackjack | Hit / Stand | Hint / Next / Cash out |
| ja | ブラックジャック（两行完整） | ヒット / スタンド | ヒント / 次の局へ / 回収 |
| ko | 블랙잭 | 히트 / 스탠드 | 힌트 / 다음 라운드 / 현금화 |
| fr | Blackjack | Tirer une carte / Rester | Indice / Suiv. / Cash |
| es | Blackjack | Pedir carta / Plantarse | Pista / Sig. / Cobrar |
| de | Blackjack | Karte ziehen / Stehen bleiben | Hinweis / Neu / Kasse |
| pt | Blackjack | Pedir carta / Parar | Dica / Seg. / Sacar |
| ru | Блэкджек | Взять карту / Остановиться | Подсказка / Следующий раунд / Забрать выигрыш |
| it | Blackjack | Carta / Stai | Suggerimento / Avanti / Cassa |
| ar | بلاك جاك | ضربة / حامل | تلميح / التالي / سحب الأموال |
| tr | Blackjack | Vuruş / Stand | İpucu / İleri / Para çekme |
| vi | Xì dách | Cú đánh / Giá đỡ | Gợi ý / Tiếp theo / Rút tiền |
| id | Blackjack | Hit / Stand | Petunjuk / Putaran berikutnya / Tarik tunai |
| hi | ब्लैकजैक | हिट / स्टैंड | संकेत / अगला दौर / नकद निकालें |
| nl | Blackjack | Pakken / Stoppen | Hint / Volgende ronde / Uitbetalen |
| pl | Blackjack | Dobierz kartę / Stój | Podpowiedź / Następna runda / Wypłać się |

- **浅色目视**：三张最终浅色联系表全部打开逐图检查，并对 ru、id、it 等长译文打开1080px原始截图复核。原17处省略号全部消失；俄语三枚底部和三枚顶部均完整显示，印尼语 `Putaran berikutnya`、土耳其语 `Para çekme`、波兰语 `Następna runda`/`Wypłać się`、印地语 `नकद निकालें`、荷兰语 `Volgende ronde`/`Uitbetalen`、意大利语 `Suggerimento` 等完整可读。zh-Hant 顶栏正式标题“21 點”、顶部“要牌/停牌”、底部“提示/下一局/收手”均为繁体中文，不再见 `Hit/Stand/Next`。日语页头完整两行、与图标无重叠。禁用“下一局”淡化仍完整，其余启用按钮字色清晰、无叠压牌面/脚注/插画。
- **深色目视**：三张最终深色联系表均已打开。18/18主题日志 `THEMEDBG game=blackjack dark=true forcedTheme=dark ...`；顶部/底部按钮的深色描边与浅色文字清楚，禁用“下一局”按原设计淡化但译文完整无省略号；阿拉伯语RTL按钮次序、牌列镜像正常；插画暖色水粉在黑底完整。浅/深36个样本的标题/按钮/插画UIA边界数组逐项相同。

### 4.2 自然21点结算的真实运行态（繁体中文修正的最终包证据）

- 最终第三版zh-Hant浅色新启动时真实发到玩家 **A♣ + K♥ = 21点**，庄家3、5、10，自动自然21点结算。实拍 `out/verify/rc734_final/bonus_natural_blackjack_zh-Hant.png`：标题`21 點`，结果 **「21 點！賠 1.5 倍（115）」**，筹码115，顶部按钮禁用淡化仍为“要牌/停牌”，底部“提示/下一局/收手”全部启用且完整、全部繁体中文，脚注为中文，插画完整。这既证明赔付结果消息修复已进入最终包并实际渲染，也证明结算状态长标签在启用明亮态可读。原图已打开目视。
- 最终第三版深色补拍中，印地语一次真实自然21点也自动结算，实拍保存 `bonus_natural_blackjack_hi_dark.png`：`ब्लैकजैक! 1.5 गुना भुगतान（115）` 完整，随后重新冷启动拍得 clean 初始态用于矩阵。其余正常初始样张均确认`下一局`禁用，不把随机自然21点误当初始态。
- 本轮没有编写自动化点击“要牌/停牌/收手”的对局脚本；自然发牌由最终包引擎实际结算，按钮处理器/计分/文案判定均未改。真实运行态证据只覆盖这两种自然结果，不声称手动完整打完全部18语。

### 4.3 小海豹插画完整性

- RC730的 `blackjack_seal_pups_cards_art` 保持188vp=**564×564px**，根Column底部常驻，无裁切/让位条件变化。浅色18语UIA底边范围 **2060–2138px**，最靠下为日语（正文换行最多）；深色逐语完全相同。屏幕高2340px、底部手势条约自2310px，最大2138px仍在其上方。
- 逐行像素：每语在插画x `[258,822]` 从UIA顶边前4px测到后4px，与背景色差有效行精确覆盖 `top..top+563` 共 **564行**，宽高564且完整。`pixel_visibility_18lang.json` 与 `pixel_visibility_18lang_dark.json` 均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**。本轮按钮行只改横向宽度/字重，不改变纵向高度，插画安全边界未退化；小海豹画仍为RC730原资源，无新图。

## 五、门禁、累计与边界

- 最终静态复核（文档同步后同一工作树）：永久自检 **`RC734_GUARDRAIL_SELFCHECK PASS 81/81`**；`tools/check_all.py` **`GATES PASS 51/51`**，含DOCCHECK、OVERVIEWSYNC、LANLINK大厅接线、AIDISPLAY57、I18NPH `keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`；直接 `tools/check_ai_explain.py` **`AICHECK 57/57`**。证据 `out/rc734_selfcheck.txt`、`out/rc734_gates.txt`、`out/rc734_ai_explain_direct.txt`、`out/verify/rc734_final_evidence.json`。
- 本轮为**质量修复与Blackjack单游戏全语种矩阵**，不是新增插画批次：新增原生图0张，累计真正豆包原生入包 **24张/24款**，历史备用2张仍备用。改动仅一个游戏按钮布局样式、共享标题白名单、5个既有 zh-Hant 译文值与护栏；无新/删除词条，无规则/概率/发牌/下注/payout算法/计分/日志/权限/网络/存档改动。
- 未完成边界：全18语浅/深只覆盖 **Blackjack初始新局简单难度，onemore7单设备**。真实自然21点结算只捕获最终包zh-Hant浅色与hi深色两个随机会话；平手消息仅词条/代码/编译验证未实拍，其他爆牌、连续要牌停牌、保险/加注/多局过渡、AI/联机与其余游戏未逐语全覆盖。印尼语/土耳其语既有借词风格未改。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`仍待续，整体大目标保持active。
- 模拟器已停，`hw.ramSize=3072`已恢复；尝试1拒收与尝试2不发布的包/证据见2.4及 `out/rc734_meta.json`，绝不作为最终交付；最终提交SHA与远端见 `out/rc734_meta.json`、`out/verify/rc734_final_evidence.json`。
