# RC740 只读运行态审计：Monty Hall 全18语 phase2 揭晓与下一轮，真实换门／保持均走通，未发现新缺陷

> 2026-12-26｜本轮**只读验证切片**｜被审包仍是 RC739 最终签名包；无新源码/DICT/资源改动、无新RC740 HAP。RC739修复了phase1“保持／换到”动态按钮；本轮在 onemore7 上逐语真实操作：点第一扇门→点决策按钮→观察phase2揭晓→点“下一轮”回到第二轮。**浅色18语逐语点紫色换门 `decide(true)`，深色18语逐语点主题底保持 `decide(false)`**，36次真实流程全部成功到phase2并成功返回第二轮；揭晓消息、汽车/山羊门面、下一轮、底排与插画目视完整，未发现新截断、漏译、裁切或布局回归。累计真正豆包原生入包仍 **24张/24款**。

## 一、对象、安装包与方法

- 工程起点 HEAD `2ad4bb92da893699e7ba9eb55a9f65660b933b54`（RC739已提交推送，工作树clean）。最新可安装包仍是 `release/onemore-2.1.0-rc739-debug-signed.hap`：**222,374,572 B**，SHA-256 `25AFE46CCA54727C76319E4B6B2535E1FD6947ACF70961A99A134CAFF36F2C93`；onemore7已装 version 2.1.0 / versionCode 2100001，`updateTime=1798265289455`。
- 运行态驱动 `out/rc740_phase2_lib_v2.cjs`（深色保持采样用同逻辑索引3的 `out/rc740_phase2_stay_lib.cjs`）：逐语冷启动 `--ps gameId monty_hall --ps lang <lang> --ps theme light|dark --ps diff easy`。
  1. 等 phase0 五扇门/按钮与小山羊红车插画稳帧，读取第一扇数字门按钮真实UIA边界。
  2. 用有效 `uitest uiInput click <centerX> <centerY>` 点该门一次，核对出现7个Button、三扇禁用的主持人已开山羊门状态，等待真实phase1稳帧。
  3. **浅色18次点phase1按钮列表第4项（index4）的紫底“换到”钮**，即 `decide(true)`；**深色18次点index3的主题浅底“保持”钮**，即 `decide(false)`。阿语RTL下仍按各自UIA真实边界点击，主题保持钮位于视觉右侧、紫色换门钮位于视觉左侧。
  4. 等phase2出现6个Button：三扇结果门禁用，新的全宽紫色 `下一轮` 启用，底排 `提示(4)` 与 `重开` 仍启用。保存UIA、原始PNG、`MONTY_CHOICE` 日志。
  5. 再真实点击phase2的下一轮Button，轮询直到回到第二轮phase0：5个Button全部启用，回合计数与消息更新为第二轮。此阶段以UIA和文本验证，不另拍运行态主图；phase2 PNG在点击下一轮前已保存。
- 每语都重新冷启动随机局；只点首扇门一次，因此保持对象均为1号门，换门对象为随机留下的2或3号门。**同一语种浅色只实测换门、深色只实测保持**；两者合起来覆盖18语各自至少一次真实决策点击，且两种处理器、两种结果文案均跨语覆盖。
- 有效运行态证据最终在 `out/verify/rc740_phase2/`（浅色换门）与 `out/verify/rc740_phase2_dark/`（深色保持）。早期驱动一次将 hdc 参数分开传递，应用未启动只采到桌面，未纳入任何数据；改为单条shell启动后36个有效样本齐全。另一个证据拼图问题仅发生在最终消息条：首版用首行高度导致法语第三行在“拼图”中被截，已改为逐页取最大行高并重生成、重新打开确认；应用原图从未截断，见§5。

## 二、总体结果

- **缺陷0、源码改动0、新HAP0**。本轮是读取真实运行态的验收切片，不伪造RC740新包。
- 浅色18/18：最终样本均成功点换门、到phase2、点下一轮回第二轮。`MONTY_CHOICE` 全部 `switch=true`，其中 **8语实际获胜、10语实际未中奖**。
- 深色18/18：最终样本均成功点保持、到phase2、点下一轮回第二轮。`MONTY_CHOICE` 全部 `switch=false`，其中 **8语实际获胜、10语实际未中奖**。
- 因此不是只抽中一种结局：浅/深两套主题下都实际看到赢与输两类结果、看到了换门与保持两种“你的选择”原因后缀；没有以预设截图或硬改状态代替游戏引擎判定。

| 语言 | 浅色：真实点换门 → 实际揭晓结果 | 深色：真实点保持 → 实际揭晓结果 | phase2“下一轮”实际完整标签 |
|---|---|---|---|
| zh | 换到 3 号门；汽车3；赢，已赢1 | 保持 1 号门；汽车3；未赢，已赢0 | 下一轮 |
| zh-Hant | 換到 3 號門；汽車1；未贏，已贏0 | 保持 1 號門；汽車1；贏，已贏1 | 下一輪 |
| en | Switch to door 3；car3；win，wins1 | Keep door 1；car1；win，wins1 | Next Round |
| ja | ドア2に変える；車1；負け，勝利0 | ドア1のまま；車3；負け，勝利0 | 次のラウンド |
| ko | 문 3(으)로 변경；자동차1；미승리，승리0 | 문 1 유지；자동차1；승리，승리1 | 다음 라운드 |
| fr | Passer à la porte 3；voiture3；gagné，gagnées1 | Garder la porte 1；voiture3；perdu，gagnées0 | Manche suivante |
| es | Cambiar a la puerta 2；coche2；gana，ganadas1 | Quedarse con la puerta 1；coche3；sin premio，ganadas0 | Siguiente ronda |
| de | Zu Tür 3 wechseln；Auto1；kein Gewinn，gewonnen0 | Tür 1 behalten；Auto1；gewonnen，gewonnen1 | Nächste Runde |
| pt | Trocar para a porta 3；carro1；sem vitória，vitórias0 | Ficar com a porta 1；carro3；sem vitória，vitórias0 | Próxima rodada |
| ru | Перейти к двери 2；автомобиль1；без выигрыша，побед0 | Остаться у двери 1；автомобиль1；выиграли，побед1 | Следующий раунд |
| it | Passa alla porta 3；auto3；vinto，vittorie1 | Tieni la porta 1；auto1；vinto，vittorie1 | Round successivo |
| ar | انتقل إلى الباب 3；سيارة3；فوز،1 | أبقِ الباب 1；سيارة1；فوز،1 | الجولة التالية |
| tr | Kapı 3 ile değiştir；Araba1；kazanç yok，0 | Kapı 1 kalsın；Araba2；kazanç yok，0 | Sonraki tur |
| vi | Đổi sang cửa 3；xe1；không thắng，0 | Giữ cửa 1；xe2；không thắng，0 | Vòng tiếp theo |
| id | Pindah ke pintu 2；mobil2；menang，1 | Tetap pintu 1；mobil1；menang，1 | Ronde berikutnya |
| hi | दरवाज़ा 2 पर जाएँ；कार1；नहीं जीता，0 | दरवाज़ा 1 रखें；कार3；नहीं जीता，0 | अगला राउंड |
| nl | Wissel naar deur 2；auto1；geen winst，0 | Blijf bij deur 1；auto3；geen winst，0 | Volgende ronde |
| pl | Przejdź na drzwi 2；auto2；wygrana，1 | Zostań przy drzwiach 1；auto2；brak wygranej，0 | Następna runda |

- 精确引擎日志、随机汽车/开门/最终门号与当时胜场在每语JSON `choiceLogAtPhase2`/最终日志与 `out/verify/rc740_phase2_evidence.json`；上表只摘录实际发生的结果，不把18个随机样本当概率统计。

## 三、phase2 结构与多语文本

### 3.1 揭晓画面

- 真实决策点击后，两个界面均出现 **6个Button**：前三扇门禁用并显示结果（汽车为红车图标/绿色底开门，其他为山羊图标/关闭门）；中间一枚全宽紫色 `下一轮` 启用；底排两枚 `提示(4)`、`重开` 启用。形态在浅色换门与深色保持两组36样本全部一致。
- 固定外框：三扇结果门各 **268×312px**；下一轮按钮 **864×132px**（满内容宽、`FontSize.md`16fp、Bold、紫底白字、height44vp）；底排每枚 **423×114px**。全宽按钮没有被底部或两侧切掉。
- 揭晓消息为引擎真实TG4动态文案：汽车门号 + 赢/未赢结果句 + “你选择了换门／保持原门”原因括号。在浅/深各18语原尺寸消息裁图中均完整显示，最多3行自动居中换行，无省略号、硬切或行尾丢字。法语换门三行 `Vous avez choisi de changer de porte.`、法语保持三行 `Vous avez gardé votre porte.`，德语/葡语/俄语/波兰语等三行括号原因与标点都完整；阿语RTL两行与表情符号显示正常。
- 顶部共享标题和内部标题、回合计数、奖杯胜场、提示次数在phase2仍完整；普通正文与规则段、底排、下一轮按钮无互相叠压。未发现需要新增DICT、缩短译文或再改样式的问题。

### 3.2 下一轮真实点击与第二轮

- 每语真实 `uitest uiInput click` 点击phase2的 index3 全宽下一轮按钮后，18语浅色与18语深色全部 `round2Ready=true`：UIA恢复 **5个Button且全部启用**，即三扇门重新可选、底排提示/重开可用；中间下一轮与两枚决策钮消失，状态回到 phase0。
- 第二轮UIA文本确认轮次更新为2、首轮已赢场次保留（胜者显示已赢1/目标5，未胜者保留已赢0）。例如中文浅色实拍后UIA：`轮次 2 / 10`、`🏆 已赢 1 / 5`、消息回到 `点 1、2、3 号门中的一扇…`；深色未胜样本回到对应第二轮且胜场0。全部语言 `round2Texts` 与按钮对象保存在各自JSON/`bounds_summary.json`。
- 本轮没有截图第二轮，不宣称第二轮之后也已测试；只以真实点击后的UIA状态机证据确认首轮到第二轮的转换。

## 四、原生插画、证据与门禁

- 小山羊红车原生水粉插画在phase2保持 `width(144).height(144)`、圆角22，实测 **432×432px**。因揭晓消息长短与结果不同，浅/深分布顶边1576–1674px、底边（不含） **2008–2106px**；两主题范围内各语均完整可见，未与按钮/规则重叠。
- `out/verify/rc740_phase2/pixel_visibility_18lang.json` 与 `out/verify/rc740_phase2_dark/pixel_visibility_18lang_dark.json`：浅/深两主题均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**；逐像素确认top..top+431共432行均为插画，无裁切。本轮无新插画，累计真正豆包原生入包仍 **24张/24款**。
- 36张最终phase2 PNG的SHA-256全局互异；浅色18/18主题日志 `dark=false`，深色18/18 `dark=true`。36次 `MONTY_CHOICE` 日志与两组各18次成功回第二轮为有效运行态凭证。
- 只读门禁：`RC739_GUARDRAIL_SELFCHECK PASS 85/85`（代码包与上轮相同，横幅沿用RC739）；`GATES PASS 51/51`含 `LANLINK`、`DOCCHECK`、`OVERVIEWSYNC`、`AIDISPLAY57`；直接AI复核 `AICHECK 57/57`；I18N `keys=7180 / placeholderKeys=2036` 不变。输出存 `out/rc740_selfcheck.txt`、`out/rc740_gates.txt`、`out/rc740_ai_direct.txt`。
- 设备证据：`out/verify/rc740_phase2_evidence.json`；`out/verify/rc740_phase2/`与`out/verify/rc740_phase2_dark/`包含每语JSON、phase2 UI树、round2 UI树、PNG、`bounds_summary.json`、像素报告、整页联系表与原尺寸特写。提交/只读元数据在 `out/rc740_meta.json`。模拟器已最终停止，`hw.ramSize=3072`已恢复。

### 4.1 实际目视清单

- 浅色：三张整页 `phase2_page1..3.png` 全部打开；三张原尺寸揭晓消息 `message_page1..3.png` 全部打开；三张原尺寸控件 `controls_page1..3.png`全部打开。逐语确认赢/输消息原因括号、全宽下一轮、底排与规则完整。
- 深色：三张整页 `dark_phase2_page1..3.png` 全部打开；三张原尺寸揭晓消息 `dark_message_page1..3.png` 全部打开。深色消息、白色/淡色文字、紫色下一轮、绿底红车/山羊门面清楚；控件在整页联系表可见完整。深色原尺寸控件拼图也已生成在`dark_controls_page1..3.png`，不虚称另行逐张打开。
- 证据拼图修正说明：消息首版拼图按第一行高度裁切，导致法语第三行只在证据条被截；已重生成`message_page1..3.png`与`dark_message_page1..3.png`并重新查看，完整三行均在。该问题属于审计拼图脚本，非One More渲染，旧拼图未用于结论或对外展示。

## 五、边界

- 本轮仅覆盖 **Monty Hall 第一轮、简单难度、onemore7单设备**。浅色18次全部走换门，深色18次全部走保持；同一语言没有在两种主题各点两种决策，不能宣称18语×2决策×2主题四象限全部实测。
- 仅实际测试 **第一轮到第二轮**：hit提示、重开、连续第二轮决策、多轮推进、每轮随机所有组合（尤其运行时尚未抽到换到1号门/保持2或3号门）、目标5胜达成或未达成、10轮终局over后的 `下一轮` 隐藏、最终通关结果浮层、分数回传/XP/成就/统计持久化均未在本轮点击验证。不把phase2首轮通过推导整局完整。
- 本轮没有修改任何源码、DICT、资源或HAP；最新可安装仍是RC739。其他游戏和新语言继续由后续审计推进；`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`待续，整体大目标仍active。
