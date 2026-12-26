# RC741 真机验收：Goofspiel 全18语浅/深矩阵，修复日语与繁体中文共享标题及原生插画底部裁切

> 2026-12-26｜最终交付为 **RC741 attempt2**｜起点为已验证的 RC739。对 RC727 原生双猫水粉图宿主 **Goofspiel 竞价战争**做紧凑已读态全18语浅/深初始矩阵，发现并修复三类真实问题：① 日语共享页头 `グーフシュピール` 截成 `グーフシュ…`；② 繁体中文共享页头是混用字形的 `竞價戰争`，而词典及游戏内标题已是正确的 `競價戰爭`；③ 旧包及首版修复包的纵向留白过长，使 **fr/de/pt/ru/it/ar/id/pl 共8语**在浅深两主题的初态底部都硬裁掉原生双猫插画的一部分（最多45px）。最终 attempt2 同时修正共享名取用、日语全角标题分支与紧凑态 Column 间距；保留372×372px插画、全部字号/按钮外框及玩法。**首版 RC741 因图片裁切被拒收归档，绝不冒充最终包。** 最终浅/深36样本全部完整；本轮新增原生图 **0张**，累计真正豆包原生入包仍 **24张/24款**。

## 一、审计起点、对象与方法

- 起点 HEAD `462950a815024c1ec67d4e0fe34079b0a2ac7388`（RC740只读审计已提交推送，worktree clean）。旧被审包仍 RC739最终签名包：222,374,572 B，SHA-256 `25AFE46CCA54727C76319E4B6B2535E1FD6947ACF70961A99A134CAFF36F2C93`；onemore7已装 version 2.1.0 / versionCode 2100001，`updateTime=1798265289455`。
- 选择原因：`GGoofspiel.ets` 是 RC727 原生124vp双猫举牌插画的宿主；初始紧凑态有5枚仅31%宽的出价钮及会自适应的“怎么玩”按钮，静态风险高。实际逐语发现动态出价钮全部能容纳（包括紧贴边缘但完整的法语 `Enchérir 1..5`），反而暴露共享标题与底部插画的真实缺陷。
- 旧包方法：onemore7先完成首次进入的已读状态（`RULESINTRO ... introSeen=true showHelp=false`），随后逐语冷启动 `--ps gameId goofspiel --ps lang <lang> --ps theme light|dark --ps diff easy`，等8个Button及原插画稳帧，读取完整 UIA `bounds/origBounds`、文字码点、主题日志、原始PNG。只观察、不点出价/提示/重开。
- 旧包唯一首轮 warm-up 用于标记已读；正式证据18语均日志确认 `introSeen=true showHelp=false`，无展开规则隐藏插画状态混入。最终两轮修复验证均重新安装真实签名包并重拍，不复用旧包像素。

## 二、发现的真实缺陷

### D1｜日语共享页头标题截断

旧 RC739 原尺寸页头 `headers_before_page1.png` 显示：`グーフシュピール` → **`グーフシュ…`**；UIA仍保存完整官方译名，内部游戏标题也完整。日文名8个全角码点（グ、ー、フ、シ、ュ、ピ、ー、ル），编码长度8低于通用 `n.length>12`，全角视觉宽度16却未进入既有全角宽度分支，单行缩字不够。

修复：`GameHost.ets` 的 `narrowLongTitle()` 原有带括号全角宽度白名单末尾追加 `|| (this.gameId === 'goofspiel')`，沿用半角1/全角2、`units>12`分支。最终日语共享标题UIA边界 `[216,184][377,219]` → **`[186,149][364,253]`**，实拍分两行完整显示 `グーフシュ`／`ピール`。

### D2｜繁体中文共享标题混用字形

旧包 `lang zh-Hant` 共享页头文字为 **`竞價戰争`**：U+7ADE（竞，简体）、U+50F9（價，繁体）、U+6230（戰，繁体）、U+4E89（争，简体）；游戏内 `TG('竞价战争')` 用 `GameI18n` 显式值显示正确 **`競價戰爭`**：U+7AF6、U+50F9、U+6230、U+722D。根因是 `I18n.gameName()` 对繁体无条件 `toTrad(zh)`，绕过 `GAME_NAME` 中已审校的显式zh-Hant；自动转换单字表缺“竞/争”两字，于是留下混合字形。

修复：
- `I18n.ets` 的 `GAME_NAME["goofspiel"]` 增补显式 `"zh-Hant": "競價戰爭"`。
- `gameName()` 对 `Lang.ZHTW` 改为先查 `GAME_NAME[id]['zh-Hant']`，仅当缺省或空串才退回 `toTrad(zh)`；不动自动转换表、不改其他语言列。
- 静态核对：显式表原有25条中5条与旧自动输出不同，其中4条（domineering `縱衡棋`、video_poker `視頻撲克`、santorini `聖托里尼`、backgammon `西洋雙陸`）在真机用 `lang zh-Hant` 启动后UIA共享页头均已是表内审校值，证明显式优先生效且未回退；Oware的旧自动值也本应为显式 `奧瓦雷`，但本轮两次有界尝试未进入其游戏画面（一次只读到系统时钟，一次回到首页），**不声称Oware运行态已实测**，只记录静态表项与代码路径。Oware原有的拼写不属于本轮修改文本，未改其表值。
- Goofspiel最终繁体共享标题实拍为正确的 **`競價戰爭`**（上述四个正确码点），与内部标题及词典一致；UIA边界仍 `[216,173][409,229]`，无挤压。

### D3｜八语原生插画底部真实裁切（含旧包与首版被拒收包）

旧 RC739 紧凑初态与首版 RC741 attempt1 都沿用 `Column({ space: Space.xs })`（6vp纵向间距）。长说明语言把内容推太高，底部原124vp插画超出滚动视口底部而被硬裁。UIA `origBounds` 始终为完整 **372×372px**，但可见 `bounds` 高度缩短；这种差异只靠普通 `bounds`/目视缩略图极易漏掉，必须具备 `origBounds`对照与实际像素扫描。

| 受影响语言 | 原始/可见高度（px） | 初态被裁行数 | 浅、深两主题 |
|---|---|---|---|
| fr | 372 → 353 | 19px | 均裁切 |
| de | 372 → 327 | 45px | 均裁切 |
| pt | 372 → 327 | 45px | 均裁切 |
| ru | 372 → 327 | 45px | 均裁切 |
| it | 372 → 368 | 4px | 均裁切 |
| ar | 372 → 355 | 17px | 均裁切 |
| id | 372 → 327 | 45px | 均裁切 |
| pl | 372 → 327 | 45px | 均裁切 |

- 像素追踪 `out/rc741_pixeltrace.py`：以 de 为例，浅色底(247,250,252)下最后可见行y=2112仍有181/186个X采样点非背景，深色底(0,0,0)下仍有181点，随后突然截断且没有正常圆角收尾；fr/it/ar同样最后行计数仍高（fr164、it139、ar162）。这排除低对比、抗锯齿或单纯UIA测量误差，是真实底边被裁。
- 同时旧包其它10语 zh/zh-Hant/en/ja/ko/es/tr/vi/hi/nl 插画全372px，说明差异取决于文本高度，不是图像素材缺失。两种主题裁切完全相同的语言集合，因高度由同一布局决定。
- **首版 RC741 attempt1**（仅修标题，未改间距）：HAP 222,374,361 B，SHA-256 `92BD8D5025FD577CCADDF01D949CE37E7FD769449F63C0B1F7880472CA4FD147`，实际构建15:41:38.56→16:16:05.91，约2067.35秒。它正确修复了标题，但逐像素验收仍测得上述8语裁切，**整版拒收**，归档 `out/rc741_attempt1_rejected_art_clipped.hap`、旧浅/深证据 `out/verify/rc741_attempt1_rejected/`、`rc741_attempt1_rejected_dark/`，未提交、未作为最终包发布。
- 最终 attempt2 只改 `GGoofspiel.ets` build 的 `Column({ space: Space.xs })` → **`Column({ space: Space.xxs })`**（6vp→2vp），并加RC741注释。紧凑态在此图像之前的7处纵向间隙各减少4vp，共释放28vp＝84px；超过最差45px并被视口安全容纳。所有字号、行高、文本内容、文本宽度、按钮外框、圆角、间距定义、插画124vp尺寸/圆角/实际像素全部保留。

## 三、实现改动与护栏

仅改以下文件（渲染/取名均为最小范围）：
- `entry/src/main/ets/pages/GameHost.ets`：注释同步RC732~RC741/Goofspiel；带括号全角标题白名单追加 `goofspiel`，不改通用长度阈值、其它语言判据或官方名。
- `entry/src/main/ets/core/I18n.ets`：`GAME_NAME["goofspiel"]` 增补官方zh-Hant；`gameName` zh-Hant显式优先、缺省回退toTrad。仅影响使用共享 `gameName` 的原名标题；内部 `TG` 的显式词典值不变。未改S2T_FROM/TO/WORDS表。
- `entry/src/main/ets/games/GGoofspiel.ets`：只改顶层Column纵向space；出价钮仍 `FontSize.sm`14fp、Bold、height40vp、width31%、左右padding2、marginBottom4vp、原onClick `chooseBid`；底部/“怎么玩”/标题/奖励/规则/原生双猫图所有逻辑与资源未动。
- `tools/selfcheck_ai_guardrails.py`：旧5处全角标题白名单断言同步追加goofspiel；新增RC741护栏核对：GAME_NAME官方繁体值、gameName显式优先且toTrad仍在回退路径、既有显式表项仍在、GameHost全角白名单唯一条件、GGoofspiel原出价模板/按钮尺寸/插画124vp与最终紧凑Column `Space.xxs`源码。总检查 **86项**，此前85项全部保留，横幅更新 `RC741_GUARDRAIL_SELFCHECK`。

## 四、最终包（仅 attempt2）

- 文件：[onemore-2.1.0-rc741-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc741-debug-signed.hap>)，已被最终attempt2产物覆盖；旧attempt1另存out，不混淆。
- 最终大小 **222,374,358 B ≈212.073 MiB**，较 RC739最终包 **−214 B**；较被拒收 attempt1 **−3 B**。
- 最终 SHA-256 **`FAFB61014CB96DA339A3B2366745ED2BFAA9353CDBEB45BDECEB8D66BB141EA6`**。
- attempt2 `HVIGOR_EXIT=0`；16:46:10.28→16:57:11.01，约 **660.73秒（11分0.73秒）**；release与entry产物SHA-256相同。
- onemore7最终安装成功，version 2.1.0 / versionCode 2100001，`updateTime=1798275740801`。首版attempt1的updateTime/哈希/hap仅作为拒收证据，不是交付包。

## 五、最终 attempt2 浅/深全18语结果

最终onemore7浅色18次、深色18次重新冷启动采集，全部 `ready=true`、`seenArt=true`，36/36主题日志 `THEMEDBG game=goofspiel dark=false/true` 匹配，36/36 `RULESINTRO ... introSeen=true showHelp=false` 为已读紧凑态，36张最终PNG SHA-256全局互异（加旧包18张共54张全不同）。每语8个Button全部启用：`怎么玩▾`、`出1..5`五枚出价钮、`提示(3)`、`重开`。

| 语言 | 最终共享页头标题（实际完整） | 备注 |
|---|---|---|
| zh | 竞价战争 | 不变 |
| zh-Hant | **競價戰爭** | 修复混用字形；U+7AF6 U+50F9 U+6230 U+722D |
| en | Goofspiel | 不变 |
| ja | **グーフシュピール**（完整两行） | 修复截断；bounds `[186,149][364,253]` |
| ko | 구프슈필 | 不变 |
| fr | Goofspiel | 不变 |
| es | Goofspiel | 不变 |
| de | Goofspiel | 不变 |
| pt | Goofspiel | 不变 |
| ru | Гуфшпиль | 不变 |
| it | Goofspiel | 不变 |
| ar | غوفشبيل | RTL位置不变 |
| tr | Goofspiel | 不变 |
| vi | Goofspiel | 不变 |
| id | Goofspiel | 不变 |
| hi | गूफ़श्पील | 不变 |
| nl | Goofspiel | 不变 |
| pl | Goofspiel | 不变 |

- 只有 zh-Hant 文本值与 ja 的边界在18语共享标题中变化，其余16语标题文本/边界逐项相同。内部游戏标题、奖赏/回合/分数、规则正文与出价标签内容均未改；最终浅/深整页联系表与原尺寸页头确认无新截断、漏译或挤压。

### 5.1 控件/出价文字

- 旧包原生特写 `bids_before_page1..3.png` 逐语打开：18语×5枚出价钮全部完整，含法语 `Enchérir 1..5`、德语 `1..5 bieten`、俄语 `Ставка 1..5`、印地语 `1..5 लगाएँ`、阿语RTL数字/词序；没有需修复的省略号。最终attempt2在新间距下保持同尺寸并完整，最终整页及原尺寸特写均已生成。
- 最终每语5枚出价钮各 **268×120px**，保留两行31%宽布局与紫色/白字；第一行3枚、第二行两端两枚位置一致，RTL按既有顺序镜像。底部 `提示(3)`/`重开`各 **423×114px**，全18语两主题完整，含俄语 `Подсказка (3)`、意大利语 `Suggerimento (3)`、波兰语 `Podpowiedź (3)`。`怎么玩`按钮自动宽度202–372px、高96px，18语全部完整（如德语 `So spielst du ▾`、印尼语 `Cara bermain ▾`、繁中 `怎麼玩 ▾`）。
- 最终attempt2的整页与原尺寸headlines/bids/bottom/howto图均生成；实际打开检查了最终浅/深共6张整页及旧包全部原尺寸控件特写，最终标题与间距无变化控件宽度/文字与旧包一致，未靠缩字或删译文过关。新间距仅收紧纵向，内容仍清晰分组、不重叠。

### 5.2 原生双猫举牌插画（最终全FULL）

- RC727原生原创水粉《双猫举空白牌争星形奖牌》保持 `width(124).height(124)`、`ObjectFit.Contain`、`borderRadius(24)`，实际原图框 **372×372px**；最终36/36样本 `artBounds === origBounds`，可见宽高与原始框完全一致，无1px裁切。
- 最终顶边分布 **1595–1702px**，底边（不含） **1967–2074px**；浅深每语完全相同，最靠下 de/pt/ru/id/pl 底端2074px，比旧候选裁切线2113px安全内缩39px。修复前这8语底端被截到2113/2124等位置且缺行。
- 两主题逐像素报告 `pixel_visibility_18lang.json`、`pixel_visibility_18lang_dark.json`：均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**；每语连续372个采样行全部命中，且实际截图最后一行恢复圆角收尾，不再有高计数突然截断。浅/深最终整页可见完整双猫、两侧空白牌、顶部星形奖牌及底部圆角。
- 本轮未生成、替换或新增原生素材，累计真正豆包原生入包仍 **24张/24款**。

## 六、门禁、回归与证据

- 永久自检：**`RC741_GUARDRAIL_SELFCHECK PASS 86/86`**。最终文档同步后重跑门禁 **`GATES PASS 51/51`**（含LANLINK、DOCCHECK、OVERVIEWSYNC、AIDISPLAY57、I18NPH keys7180/placeholderKeys2036）；直接 **`AICHECK 57/57`**。输出 `out/rc741_selfcheck.txt`、`rc741_gates.txt`、`rc741_ai_direct.txt`。
- 取证：`out/verify/rc741_lang/`旧包before（整页、headers、bids、bottom、howto原生特写）；`out/verify/rc741_attempt1_rejected/`与`_dark/`首版拒收证据；`out/verify/rc741_final/`、`rc741_final_dark/`最终attempt2逐语JSON/UI/PNG/`bounds_summary.json`/像素报告/整页与特写；`out/verify/rc741_title_regression/title_smoke.json`四条既有繁体旧名实测；`out/verify/rc741_final_evidence.json`、`out/rc741_meta.json`完整构建/拒收/最终提交回执。模拟器最终已停止，`hw.ramSize=3072`已恢复。

## 七、边界

- 全18语浅/深只覆盖 **Goofspiel 第一轮easy、已读紧凑初态、onemore7单设备**。本轮未点任何出价钮，未验证出价后亮牌/等待下一轮/下一局按钮、后期出价牌减少、AI出价、计分/胜平负、提示展开、重开、终局/统计/持久化/AI联机、其他难度或展开规则态；不把初始通过外推到整局。布局间距改变可能影响同Column的其他紧凑态位置，仅本初态实拍。
- `gameName` 显式优先是共享取名修复，理论上影响全部有显式zh-Hant表项的标题（静态比较显示含Goofspiel共6条输出变化：Goofspiel、domineering、video_poker、oware、santorini、backgammon）。其中4条既有名字已真机UIA确认，Oware未进入游戏界面，仅静态核对；其余无显式表项的标题仍走原自动转换，未改表。未对全app所有页面重新逐语截图；本轮Goofspiel全18语浅深、其他17语标题/控件回退已实拍。
- 其他原生插画宿主及未覆盖状态仍可能有同类首屏/长文裁切或错误自动字形，需要继续把 `origBounds`对照与真实像素边界纳入逐页审计；`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`待续，整体大目标仍active。
