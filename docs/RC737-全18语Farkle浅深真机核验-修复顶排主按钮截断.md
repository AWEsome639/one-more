# RC737 真机验收：Farkle 全18语浅/深矩阵，修复顶排主按钮省略号截断

> 2026-12-26｜最终包 RC737｜起点为已验证的 RC735，RC736 为只读审计未产生新包。本轮继续按「每个改动覆盖全部随包语言」审计 RC730 新增原生小鸭水粉图的 **贪心骰子 Farkle**。旧 RC735 包真机发现真实缺陷：顶排两枚半宽主按钮中 **4 种语言各1处**被省略号截短——日语、韩语、俄语左钮 `锁定并再掷`，波兰语右钮 `停手记分`；其余14语按钮完整，18语页头标题完整。最终仅给顶排两枚按钮各加左右2vp内边距，保留14fp字号、40vp高度、颜色、权重、启用条件与处理器；底排不动，不改文案、DICT、玩法、AI或插画。最终浅/深18语全部通过，新增原生图 **0张**，累计真正豆包原生入包仍 **24张/24款**。

## 一、审计起点与旧包实测

- 起点 HEAD `857e21683c52131c862d1e65c7a3481fc6f403e7`（RC736只读审计已提交，工作树clean）。旧被审包为 RC735 最终签名包，222,371,211 B，SHA-256 `162F374A957C1AB758D8FB93141AE51A3AC1987CE78242EA813E4B0EDF40A38B`；onemore7 已装 version 2.1.0 / versionCode 2100001，`updateTime=1798250807032`。
- 选择原因：`GFarkle.ets` 是 RC730 原生水粉小鸭骰子宿主，主操作两枚各约半宽、`FontSize.sm`14fp、高40vp，无显式水平内边距；静态上存在长译文截断风险。底排提示/重开为 `FontSize.xs`13fp、高32vp。
- 旧包方法：onemore7 逐语冷启动 `--ps gameId farkle --ps lang <lang> --ps theme light --ps diff easy`，拍初始新局稳帧；不手动点骰子/不点主按钮，避免改变初始状态。旧证据保存在 `out/verify/rc737_lang/`：18语 JSON、原始PNG、`before_summary.json`、整页联系表 `audit_before_page1..3.png`、页头特写 `headers_before_page1..3.png`、原尺寸按钮特写 `buttons_before_page1..3.png`。

### 1.1 修复前确认的缺陷

四按钮在旧包每语均为顶排两枚各 **423×120px**（x范围 `[108,531]`、`[549,972]`）、底排两枚各 **423×96px**。旧包三张联系表、三张页头特写及三张原尺寸按钮特写均已实际打开逐页目视。

| 语言 | 既有按钮词条 | 完整译文 | 旧包实际PNG可见 | 位置/初始状态 |
|---|---|---|---|---|
| ja | 锁定并再掷 | ロックして振り直し | `ロックして振…` | 顶排左，主按钮紫色，初始禁用淡化 |
| ko | 锁定并再掷 | 잠그고 다시 굴리기 | `잠그고 다시 굴…` | 顶排左，主按钮紫色，初始禁用淡化 |
| ru | 锁定并再掷 | Оставить, бросить | `Оставить, …` | 顶排左，主按钮紫色，初始禁用淡化 |
| pl | 停手记分 | Zabezpieczyć punkty | `Zabezpiecz …` | 顶排右，主题浅底按钮，初始禁用淡化 |

- UIA `text`/`originalText` 始终是完整译文，省略号只在真实PNG像素中可见，因此以原始截图与特写为准，不把UIA字符串完整误当渲染通过。
- 波兰语这枚是初始禁用状态：按原设计文字与底色一起淡化，但像素特写清楚显示 `Zabezpiecz …`；启用后同样是该标签与宽度，属于真实截断，不因禁用而忽略。
- 其余14语顶/底四按钮目视完整，包括意大利语 `Suggerimento`、葡萄牙语 `Guardar pontos`、印地语 `पुनः आरंभ करें`、土耳其语 `Yeniden başlat`；阿语顶/底均保持RTL正确顺序。18语页头 `贪心骰子/貪心骰子/Farkle/ファークル/파클/Фаркл/फार्कल/فاركل` 等全部完整；未发现新漏译或DICT错误。

## 二、最小修复

仅修改 [GFarkle.ets](<D:/work/one-more/entry/src/main/ets/games/GFarkle.ets>) 顶排两枚既有 `Button(TG('锁定并再掷'))` 与 `Button(TG('停手记分'))`：在 `.fontSize(FontSize.sm)` 后各追加 `.padding({ left: 2, right: 2 })`，释放按钮默认水平留白。

- **不动**：14fp字号、`height(40)`、`layoutWeight(1)`、两行各两枚、`Space.xs` 行/列间距、紫色 `Palette.violet`/白字与 `theme.surfaceAlt`/`theme.ink`、启用条件 `this.isMyTurn() && !this.over && this.previewScore() > 0`、`lockAndRoll()`/`bank()` 处理器。
- **底排不改**：`Hint/Restart` 原13fp、高32vp、颜色、`hint()` 与 `reset()` 处理器保留；其18语在旧包与新包都完整。没有缩字号，也没有改成不等宽或叠放。
- **其它文件**：未改 `GameHost.ets` 标题逻辑、`GameI18n.ets`/DICT、规则、骰子、计分、概率、AI、联机、日志、存档、权限、资源或RC730小鸭插画。
- `tools/selfcheck_ai_guardrails.py` 新增 RC737 永久护栏：核对顶排两枚仅增加2vp内边距，仍14fp/40vp/layoutWeight1及两种原配色，启用条件与处理器不变，底排仍13fp，原192vp小鸭资源保留。总检查从82增至 **83项**，此前所有永久断言保留。

## 三、最终包

- 文件：[onemore-2.1.0-rc737-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc737-debug-signed.hap>)。
- 大小 **222,375,145 B ≈212.073 MiB**，较 RC735最终包 **+3,934 B**。
- SHA-256 **`26351BCB1E0411FA186FADF9CAE2EE97D8A2CB789BAEE227B9E3EDE7821FFE10`**。
- `HVIGOR_EXIT=0`；11:26:50.98→11:38:09.26，约 **678.28秒（11分18.28秒）**；release包与entry默认产物SHA-256相同。
- onemore7 安装成功，version 2.1.0 / versionCode 2100001，最终证据采集时 `updateTime=1798256498486`。

## 四、最终浅/深18语真机结果

方法：最终包在同一 onemore7 上逐语冷启动初始新局 easy，浅色18次与深色18次独立采集；每语等待小鸭插画出现并留稳帧，保存UIA、PNG与主题日志。最终浅色在 `out/verify/rc737_final/`，深色在 `out/verify/rc737_final_dark/`。

- 36个最终样本全部 `ready=true`、`seenArt=true`，四按钮均存在；顶排两枚在全部36样本均禁用，底排提示/重开均启用，符合新局无可计分选择的稳定初始态。
- 深色日志 **18/18** `THEMEDBG game=farkle dark=true`，浅色 **18/18** `dark=false`。
- 最终36张PNG的SHA-256全局互不相同；与旧包18张浅色合共54张也全部不同。
- 修复前后以及浅/深之间UIA的标题边界、四按钮文本/边界/启用状态、插画边界逐项相同；仅释放按钮内边距，不改变外框尺寸或布局位置。

| 语言 | 页头标题（完整） | 顶排左 / 右；底排左 / 右（最终全部完整） | 小鸭插画边界（浅深相同） |
|---|---|---|---|
| zh | 贪心骰子 | 锁定并再掷 / 停手记分；提示 / 重开 | `[252,1422][828,1998]` |
| zh-Hant | 貪心骰子 | 鎖定並再擲 / 停手記分；提示 / 重開 | `[252,1422][828,1998]` |
| en | Farkle | Lock & roll / Bank points；Hint / Restart | `[252,1422][828,1998]` |
| ja | ファークル | ロックして振り直し / 得点を確定；ヒント / リスタート | `[252,1508][828,2084]` |
| ko | 파클 | 잠그고 다시 굴리기 / 점수 확정；힌트 / 재시작 | `[252,1477][828,2053]` |
| fr | Farkle | Garder, relancer / Encaisser；Indice / Recommencer | `[252,1446][828,2022]` |
| es | Farkle | Guardar y tirar / Asegurar puntos；Pista / Reiniciar | `[252,1446][828,2022]` |
| de | Farkle | Behalten & neu / Punkte sichern；Hinweis / Neustart | `[252,1475][828,2051]` |
| pt | Farkle | Travar e rolar / Guardar pontos；Dica / Reiniciar | `[252,1446][828,2022]` |
| ru | Фаркл | Оставить, бросить / Сохранить очки；Подсказка / Заново | `[252,1467][828,2043]` |
| it | Farkle | Blocca & lancia / Incassa punti；Suggerimento / Rigioca | `[252,1446][828,2022]` |
| ar | فاركل | تثبيت وإعادة / تسجيل النقاط；تلميح / إعادة اللعب（RTL，视觉右列在前） | `[252,1488][828,2064]` |
| tr | Farkle | Kilitle & at / Puanı bank et；İpucu / Yeniden başlat | `[252,1425][828,2001]` |
| vi | Farkle | Khóa & gieo lại / Giữ điểm；Gợi ý / Khởi động lại | `[252,1446][828,2022]` |
| id | Farkle | Kunci & lempar / Kunci poin；Petunjuk / Mulai ulang | `[252,1467][828,2043]` |
| hi | फार्कल | लॉक कर फेंकें / अंक बचाएं；संकेत / पुनः आरंभ करें | `[252,1429][828,2005]` |
| nl | Farkle | Vast & gooien / Punten banken；Hint / Herstarten | `[252,1450][828,2026]` |
| pl | Farkle | Zablokuj, rzuć / Zabezpiecz punkty；Podpowiedź / Restart | `[252,1467][828,2043]` |

### 4.1 实际目视

- 最终浅色三张整页联系表 `out/verify/rc737_final/final_page1..3.png`、深色三张 `out/verify/rc737_final_dark/dark_final_page1..3.png` 已全部实际打开逐页查看。
- 另生成并打开六张原尺寸按钮特写：`out/verify/rc737_final/buttons_final_page1..3.png`、`out/verify/rc737_final_dark/buttons_dark_final_page1..3.png`，覆盖全部18语浅/深两排四钮。
- 结果：旧包4处截断全部消失——日语 `ロックして振り直し`、韩语 `잠그고 다시 굴리기`、俄语 `Оставить, бросить`、波兰语 `Zabezpiecz punkty` 在浅/深两主题均完整显示，无省略号；其余14语按钮无回退，底排与阿语RTL顺序保持正常。深色禁用主按钮仍按既有启用状态淡化，字色较暗但四个标签像素均完整，未改配色或禁用规则；启用的提示/重开浅深对比清楚。
- 18语初始标题、目标/得分行、规则说明、骰子点数与风险提示均在画面内；小鸭插画为无字纯装饰，未遮挡控件或脚注。

### 4.2 原生小鸭插画

- RC730原生原创水粉《小鸭宝宝的六颗圆点骰子》保持 `width(192).height(192)`、`borderRadius(28)`，onemore7实测 **576×576px**，两主题18语均 `artWidth=576`、`artHeight=576`。
- 因各语标题/正文换行高度不同，插画顶边在浅深两主题都分布于1422–1508px，底边（不含）1998–2084px；浅/深每语边界一致。
- `pixel_visibility_18lang.json` 与 `pixel_visibility_18lang_dark.json`：两主题均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**；逐像素确认top..top+575共576行均为插画，无裁切、无让位缺失，最低底边2084px也远在2340px屏内与手势条上方。
- 本轮未生成、替换或新增插画资源，累计真正豆包原生入包仍 **24张/24款**。

## 五、门禁与证据

- 永久自检：**`RC737_GUARDRAIL_SELFCHECK PASS 83/83`**；`out/rc737_selfcheck.txt`。
- 最终仓库门禁：**`GATES PASS 51/51`**，含 `LANLINK PASS`、`DOCCHECK PASS`、`OVERVIEWSYNC PASS`、`AIDISPLAY PASS`（57款讲解有显示路径）、`I18NPH PASS keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`；`out/rc737_gates.txt`。
- 直接AI复核：`AICHECK 57/57 款有可复算讲解/建议`、`ADVISORY_INLINE 3/3`；`out/rc737_ai_direct.txt`。
- 设备证据：`out/verify/rc737_final_evidence.json`；修复前 `out/verify/rc737_lang/`，最终浅色 `out/verify/rc737_final/`、深色 `out/verify/rc737_final_dark/`均含逐语JSON、UI树、PNG、`bounds_summary.json`与像素可见性报告。构建/提交回执在 `out/rc737_meta.json`。
- 模拟器最终已停止，`hw.ramSize=3072`已恢复。

## 六、边界

- 全18语浅/深仅覆盖 **Farkle 初始新局、简单难度、onemore7单设备**。本轮未实际点骰子、锁定并再掷、停手记分或提示，也未逐语覆盖启用的主按钮、计分预览、爆骰、AI/联机回合、多局/结算、历史或其他界面；不把初始态通过写成整局运行态全测。
- 深色禁用主按钮较暗是原设计启用状态淡化，本轮只保证像素标签完整与既有配色不回退，不额外宣称禁用态对比度认证。
- 其他原生插画宿主及未覆盖界面仍可能存在同类窄控件或长译文省略问题，继续逐游戏审计；未新增随包语言、全局皮肤/风格包或端侧模型。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`待续，整体大目标保持active。
