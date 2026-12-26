# RC735 真机验收：VideoPoker 全18语浅/深矩阵，修复俄语/印尼语按钮与日语页头标题截断

> 2026-12-26｜最终包 RC735｜起点为已验证的 RC734 最终attempt3。本轮继续按「每个改动覆盖全部随包语言」审计RC730新添原生孔雀宝宝纸牌水粉图的 **视频扑克 VideoPoker**。旧包真机发现范围较小但真实的缺陷：四枚按钮中仅 **2种语言共3处**被省略号截断——俄语顶排 `Следующий раунд`、底排 `Забрать выигрыш`，印尼语顶排 `Putaran berikutnya`；日语页头 `ビデオポーカー` 被截。其余14语按钮全部完整。最终只给四枚既有按钮增加左右2vp内边距、扩展已有全角标题白名单到 `video_poker`，不改字号、两行两枚布局、文案、逻辑或插画。最终浅/深18语全部通过。本轮新增原生图 **0张**，累计真正豆包原生入包仍 **24张/24款**。

## 一、审计起点与旧包结果

- RC734最终attempt3已提交推送，HEAD `73435d470eb47e15ab01349277cdf5603989e432`，工作树clean；最终包SHA-256 `F5E0997B2DC136591CAE35872CEBFEF95C9E06B5CEF38675ED3E929DA09ACC01`。
- `GVideoPoker.ets`两行各两枚按钮，均 `layoutWeight(1)`，顶排Draw/Next用 `FontSize.sm14`，底排Hint/Cash out用 `FontSize.xs13`，未设水平padding；旧包实测每枚417×120px，两列UIA x为`[108,525]`与`[555,972]`。是RC730原生图宿主，因此逐语审计。
- 修复前用旧RC734最终包在onemore7逐语 `aa start ... --ps gameId video_poker --ps lang <lang> --ps theme light --ps diff easy`，拍初始新牌局。旧证据 `out/verify/rc735_lang/`：`before_summary.json`、`audit_before_page1..3.png`、`headers_before_page1..3.png`、原生按钮特写 `buttons_before_page1..3.png`。旧18语 `下一局`均禁用，`换牌/提示/收手`可按。

### 1.1 修复前缺陷

| 控件既有词条 | 语言 | 完整译文 | 修复前PNG可见 |
|---|---|---|---|
| `下一局`（顶排右） | ru | Следующий раунд | `Следующий ...` 被截 |
| `收手`（底排右） | ru | Забрать выигрыш | `Забрать ...` 被截 |
| `下一局`（顶排右） | id | Putaran berikutnya | `Putaran ...` 被截 |
| 页头游戏名 | ja | ビデオポーカー | `ビデオポー…` 被截 |

- UIA文本一直是完整译文，省略号以旧包PNG/原生特写目视确认。其余zh、zh-Hant、en、ja内容区、ko、fr、es、de、pt、it、ar、tr、vi、hi、nl、pl的按钮全部完整；ar RTL布局正常。初始`下一局`按规则禁用淡化但省略号仍可见。
- 未发现本轮VideoPoker界面出现新的漏译/英文值；未修改任何DICT键值。

## 二、修复：只释放四枚宽按钮默认水平内边距 + 标题白名单追加video_poker

### 2.1 `entry/src/main/ets/games/GVideoPoker.ets`

- 既有四个 `Button(TG('换牌'))`、`TG('下一局')`、`TG('提示')`、`TG('收手')` 全部保留。顶排两枚保持 `.fontSize(FontSize.sm).padding({ left: 2, right: 2 }).layoutWeight(1)`；底排两枚保持 `.fontSize(FontSize.xs).padding({ left: 2, right: 2 }).layoutWeight(1)`。**只新增左右2vp padding**，没有缩字号、没有改两行两枚结构、宽度/高度、间距、颜色、描边、圆角或可用条件。
- 真机UIA前后每枚仍 **417×120px**、x `[108,525]`/`[555,972]`：顶排y依语言在981–1016附近，底排比顶排低150px；ar RTL仍是右列Draw/Cash out、左列Next/Hint的镜像顺序。字号仍sm14/xs13。四按钮内容可用宽度因释放默认水平留白而增大，刚好容纳三条最长译文。
- 原处理器均不动：顶排左 `phase===1&&!over → drawPhase()`；顶排右 `phase===2&&!over → next()`；底排左 `hint()`始终可点；底排右 `finish()`始终可点。手牌/持牌/换牌/牌型奖金/J满足及更好规则/资金/统计/日志/存档不改；RC730 `video_poker_peacock_chicks_cards_art` 192vp原生图未改；无新权限/资源。

### 2.2 `entry/src/main/ets/pages/GameHost.ets`

- RC732起已有的全角视觉宽度判据（窄屏原 `n.length>12` 不命中时，仅白名单游戏按半角1/全角2累计>12走既有`xxs12`紧凑两行分支）仅将 `video_poker` 加入带括号白名单。日语 `ビデオポーカー` 7个全角假名/长音=14>12，命中后页头完整两行显示；UIA边界由`[216,184][377,219]`变`[186,149][367,253]`，其余17语标题边界逐一不变。未缩短官方译名，其他游戏/语言不受影响；带括号条件仍让大厅接线解析通过。

### 2.3 护栏

`tools/selfcheck_ai_guardrails.py`更新旧标题白名单断言并新增RC735：锁定四按钮保留既有TG、顶排sm14/底排xs13、layoutWeight1、只加左右2vp padding、drawPhase/next/hint/finish、阶段条件与RC730孔雀资源；检查带括号标题白名单含video_poker。RC725–RC734全部旧护栏保留，自检从81项扩到 **82项**。

## 三、最终包

| 项目 | 最终值 |
|---|---|
| 包 | `release/onemore-2.1.0-rc735-debug-signed.hap` |
| 大小 | **222,371,211 B ≈ 212.070 MiB** |
| SHA-256 | `162F374A957C1AB758D8FB93141AE51A3AC1987CE78242EA813E4B0EDF40A38B` |
| release / entry | 同SHA，`entrySame=true` |
| 构建 | `HVIGOR_EXIT=0`；2026-12-26 09:19:27.96→10:01:53.34（+08:00），**2545.38秒 / 42分25.38秒**；改到共享页头，仍需更广重编译（本轮宿主/磁盘负载使耗时比前几轮长，但产物一次成功） |
| 相对RC734最终 | 222,371,568→222,371,211，**−357 B**；只改源码，无新增媒体 |
| 真机 | onemore7，versionName 2.1.0 / versionCode 2100001，安装 `updateTime=1798250807032` |

## 四、最终真机矩阵

最终包安装后逐语冷启动，浅色18张+深色18张实拍与完整UIA。每语`ready=true`、`seenArt=true`、新局初始且`下一局`禁用；深色18/18日志 `THEMEDBG game=video_poker dark=true ...`。最终36张PNG的SHA-256全局不同；浅/深标题、按钮、插画UIA边界数组逐项相同。证据：

- 浅色 `out/verify/rc735_final/`：`final_page1..3.png`、各语PNG/JSON/UI、`bounds_summary.json`、`pixel_visibility_18lang.json`；
- 深色 `out/verify/rc735_final_dark/`：`dark_final_page1..3.png`、各语证据、`pixel_visibility_18lang_dark.json`；
- 总证 `out/verify/rc735_final_evidence.json`、`out/rc735_meta.json`、`out/rc735_selfcheck.txt`、`out/rc735_gates.txt`及verify副本。

### 4.1 18语最终显示（浅深相同UIA，以下为实际文案）

按钮布局：LTR顶排`换牌`在左`[108,525]`、`下一局`在右`[555,972]`；底排`提示`在左、`收手`在右。ar RTL右列为Draw/Cash out、左列为Next/Hint。

| 语言 | 页头标题 | 换牌/顶左 | 下一局/顶右 | 提示/底左 | 收手/底右 |
|---|---|---|---|---|---|
| zh | 视频扑克 | 换牌 | 下一局 | 提示 | 收手 |
| zh-Hant | 視訊撲克 | 換牌 | 下一局 | 提示 | 收手 |
| en | Jacks or Better | Draw | Next | Hint | Cash out |
| ja | ビデオポーカー（两行完整） | ドロー | 次の局へ | ヒント | 回収 |
| ko | 비디오 포커 | 드로우 | 다음 라운드 | 힌트 | 현금화 |
| fr | Poker vidéo | Piocher | Suiv. | Indice | Cash |
| es | Póker de vídeo | Cambiar | Sig. | Pista | Cobrar |
| de | Video-Poker | Ziehen | Neu | Hinweis | Kasse |
| pt | Póquer de vídeo | Trocar | Seg. | Dica | Sacar |
| ru | Видеопокер | Обменять | Следующий раунд | Подсказка | Забрать выигрыш |
| it | Video poker | Cambia | Avanti | Suggerimento | Cassa |
| ar | بوكر الفيديو | سحب | التالي | تلميح | سحب الأموال |
| tr | Video Poker | Çek | İleri | İpucu | Para çekme |
| vi | Poker video | Đổi bài | Tiếp theo | Gợi ý | Rút tiền |
| id | Video Poker | Tarik | Putaran berikutnya | Petunjuk | Tarik tunai |
| hi | वीडियो पोकर | बदलें | अगला दौर | संकेत | नकद निकालें |
| nl | Videopoker | Wisselen | Volgende ronde | Hint | Uitbetalen |
| pl | Wideo poker | Dobierz | Następna runda | Podpowiedź | Wypłać się |

- **浅色目视**：三张最终浅色联系表均已打开逐图检查。俄语顶右`Следующий раунд`、底右`Забрать выигрыш`与印尼语顶右`Putaran berikutnya`全部完整，不再有省略号；其余原本完整的长标签（如意大利语`Suggerimento`、土耳其语`Para çekme`、波兰语`Następna runda`/`Wypłać się`、荷兰语`Volgende ronde`/`Uitbetalen`、阿拉伯语RTL `سحب الأموال`）仍完整。没有因缩字号造成视觉退化——四枚字号与高度完全未改。日语页头两行完整，其他标题/说明/牌面/脚注/插画无重叠或回退。
- **深色目视**：三张最终深色联系表均已打开。深色背景上四枚按钮描边/浅字清楚，禁用`下一局`按原设计淡化但完整可读；俄语/印尼语修复保持在深色同样生效，阿语RTL顺序正常；孔雀宝宝尾羽、奶油空白纸牌与绿白花叶完整，无叠压。
- 初始提示脚注在各语正常换行；俄语较长的持牌提示换为两行但位于按钮下方与插画之间，无裁切/重叠。未声称运行中持牌/换牌/结算态在全部18语实测；本轮仅初始新牌局矩阵。

### 4.2 孔雀水粉插画完整性

- RC730 `video_poker_peacock_chicks_cards_art` 保持192vp=**576×576px**、圆角28vp，位于按钮/说明下方根Column底部。浅/深每语UIA均576×576，底边范围 **1968–2048px**（ja最大2048），在2340px屏内且远高于手势区域。
- 逐行像素：每语在x `[252,828]` 由顶边前4px到后4px测量，有效行精确 `top..top+575` 共 **576行**；浅/深 `pixel_visibility_18lang*.json` 均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**。本轮仅增水平padding，不影响纵向布局或图片尺寸，原图无裁切。

## 五、门禁、累计与边界

- 最终（文档同步后同一工作树）：**`RC735_GUARDRAIL_SELFCHECK PASS 82/82`**；`tools/check_all.py` **`GATES PASS 51/51`**，含DOCCHECK、OVERVIEWSYNC、LANLINK、AIDISPLAY57；直接`tools/check_ai_explain.py` **AICHECK57/57**；I18NPH `keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`。正式输出 `out/rc735_selfcheck.txt`、`out/rc735_gates.txt`、`out/rc735_ai_explain_direct.txt`。
- 本轮为**质量修复与VideoPoker单游戏全语种矩阵**，新增原生图0张，累计真正豆包原生入包仍 **24张/24款**，历史备用2张仍备用。无新词条、无DICT改动、无规则/牌局/持牌/换牌/奖金/计分/AI/日志/权限/网络/存档改动。
- 未完成边界：全18语浅/深仅覆盖 **VideoPoker初始新牌局、简单难度、onemore7单设备**；未编写真实点按持牌/换牌/下一局/收手的整局运行态脚本，未逐语覆盖结算、奖金、持牌/换牌、多局、联机、折叠屏或其他游戏。其他游戏仍可能存在同类小宽度控件/漏译，继续逐页审计；未新增语言/全局皮肤/端侧模型。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`待续，大目标active。
- 模拟器已停止，`hw.ramSize=3072`恢复；提交SHA与远端核对见 `out/rc735_meta.json`、`out/verify/rc735_final_evidence.json`。
