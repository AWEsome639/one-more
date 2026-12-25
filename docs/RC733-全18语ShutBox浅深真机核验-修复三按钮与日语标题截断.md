# RC733 真机验收：ShutBox 全18语浅/深矩阵，修复掷骰/提示/重开按钮与日语页头标题截断

> 2026-12-26｜最终包 RC733｜起点是已验证的 RC732。本轮继续按「每个改动覆盖全部随包语言」的长期硬要求，对 RC729 新添原生小刺猬插画的 **关盒 ShutBox** 做旧包全18语实拍。发现真实且比前两轮更广的既有本地化缺陷：底部三按钮在 **14种语言**共 **22处显示**被省略号截断（投骰11语、提示3语、重开8语），连法语主按钮 `Lancer les dés`、俄语 `Бросить кости` 与 `Подсказка`、意大利语 `Suggerimento` 都放不下；日语页头游戏名也被截。修复仅调整 ShutBox 操作行通用尺寸/字号/权重与页头已存在的全角标题判据，最终包浅色18语+深色18语全部通过，小刺猬插画逐像素完整。本轮新增原生图 **0张**，累计真正豆包原生入包仍 **24张、覆盖24款游戏**。

## 一、审计起点与修复前真机结果

- RC732已提交并推送，HEAD `c595bf7cf32b938edb694b295e1b5ccea215c280`，工作树clean；其最终包SHA-256 `B1E0DCD56AFFA3D40B73DAB9DDD6E167C883985BB9BA1321E52B1B7DE5F303F8`。
- 静态筛查近期新增原生插画的宿主时，看到 `GShutBox.ets` 底部 `Row({ space: Space.xs })` 三个 `Button` 都是 `FontSize.sm`（14）、`layoutWeight(1)`、`.height(38)`，没有缩小水平内边距或加宽；各语「掷骰/提示/重开」译文却较长，因此先做 ShutBox 的全语种压力审计。
- 修复前固定使用旧 RC732 最终包，在 onemore7（1080×2340，3x密度）逐语执行 `aa start ... --ps gameId shutbox --ps lang <lang> --ps theme light --ps diff easy`，等实际游戏页与小刺猬插画就绪、停演示后取UIA并实拍。所有18语旧UIA均可定位到本语「重开」按钮（宽276px），实际点击后正常回欢迎态。旧包实拍、UIA、结果JSON与特写在 `out/verify/rc733_lang/`：`before_summary.json`、`audit_before_page1..3.png`、原生分辨率页头 `headers_before_page1..3.png`、原生分辨率按钮 `buttons_before_page1..3.png`。

### 1.1 修复前被截断的既有控件

以下全部由最终旧包PNG及按钮原尺寸特写目视确认；UIA文本属性是完整译文，不能单凭它判断视觉完整。**修复前只有 zh、zh-Hant、en、de 四语底部三按钮全部完整；其余14语至少有一处被截。**

| 控件（既有词条） | 受影响语言数 | 修复前实际可见的截断（按语言） |
|---|---:|---|
| 「掷骰」 `掷骰` | 11 | ja `サイコロを振る`→`サイコ…`；ko `주사위 굴리기`→`주사위 …`；fr `Lancer les dés`→`Lancer…`；es `Lanzar dados`→`Lanzar…`；pt `Rolar dados`→`Rolar …`；ru `Бросить кости`→`Броси…`；it `Lancia dadi`→`Lancia …`；vi `Ném xúc xắc`→`Ném …`；id `Lempar dadu`→`Lempa…`；nl `Dobbelen`→`Dobbe…`；pl `Rzuć kośćmi`→`Rzuć …` |
| 「提示」 `提示` | 3 | ru `Подсказка`→`Подск…`；it `Suggerimento`→`Sugge…`；pl `Podpowiedź`→`Podpo…` |
| 「重开」 `重开` | 8 | ja `リスタート`→`リスタ…`；fr `Recommencer`→`Recom…`；ar `إعادة اللعب` 被省略号截断；tr `Yeniden başlat`→`Yenide…`；vi `Khởi động lại`→`Khởi …`；id `Mulai ulang`→`Mulai …`；hi `पुनः आरंभ करें`→`पुनः …`；nl `Herstarten`→`Hersta…` |
| 页头游戏名 | 1 | ja：`シャット・ザ・ボックス`→`シャット・…` |

- 合计 **22处按钮显示**，涉及 ja、ko、fr、es、pt、ru、it、ar、tr、vi、id、hi、nl、pl 共14语；zh、zh-Hant、en、de 三按钮均完整。日语同时有底部掷骰、重开与页头标题三处截断；俄语掷骰与提示同时被截；波兰语掷骰与提示同时被截；法语掷骰与重开同时被截。
- 其余屏幕文字（标题、说明、分数、牌面数字、规则脚注）在该欢迎初始态目视完整，未发现其他省略号；旧包最靠下的英文插画底边2202px，仍在2340px屏内、手势条上方。真正必须先修的是上述本地化控件和标题截断。

## 二、修复：更宽的 ShutBox 内容区 + 有区分权重的三按钮 + 仅限全角长标题

### 2.1 `entry/src/main/ets/games/GShutBox.ets`

只改容器留白与按钮样式，保留既有 `TG('掷骰')`、`TG('提示')`、`TG('重开')` 全部词条，无新增、替换或缩写译文：

- **页面自身左右内边距**由 `Space.md`（16vp）收为 `Space.xxs`（2vp），顶部 `Space.sm`（10vp）不变。外层 GameHost 页头已提供20vp侧边距，旧页面左右叠到36vp，使内容/按钮行仅288vp宽；新总侧距22vp，内容宽316vp。更宽的内容同时让部分长说明/规则减少换行，为底部和小刺猬插画腾出空间。
- 底部仍是**同一行三按钮**，行距 `Space.xs`（6vp）→`Space.xxs`（2vp），高度仍 `.height(38)`＝38vp/114px，不把按钮挤成两行、不缩小可点高度。
- 三个按钮统一 `.fontSize(FontSize.xs)`（13）并加 `.padding({ left: 2, right: 2 })`。权重按译文实际需要分配：**掷骰 `layoutWeight(1.15)`、提示 `1`、重开 `1.05`**；三个权重都为通用数值，没有语言特判。保留原紫底/白字（投骰、提示）、次按钮 `surfaceAlt`/主题字色（重开），以及原 `enabled`、`onClick`：
  - 掷骰：`this.phase === 0 && !this.over`，`this.rollPlayer()`；
  - 提示：`this.phase === 1 && !this.over`，`this.hint()`；
  - 重开：始终可点，保持联机 `LanMatch.requestRestart()` 与 `this.reset()`。
- 真机UIA尺寸变化：修复前三个按钮均276×114px（92×38vp），间距18px（6vp），同行x `[108,384]`、`[402,678]`、`[696,972]`；修复后掷骰 **336×114px**、提示 **293×114px**、重开 **307×114px**，间距6px（2vp）。LTR下三按钮x依次 `[66,402]`、`[408,701]`、`[707,1014]`，整行宽948px＝316vp。阿拉伯语RTL镜像顺序为掷骰最右 `[678,1014]`、提示居中 `[379,672]`、重开最左 `[66,373]`，文本与权重对应正确。
- 没有动骰子、1–9牌、电脑牌、计分、AI/电脑回合、提示算法、状态、日志、存档或RC729的168vp小刺猬原生图；没有新权限、网络或资源。

### 2.2 `entry/src/main/ets/pages/GameHost.ets`

- 复用 RC732 已加入的「全角视觉宽度」判据：窄屏下先保留原 `n.length > 12` 长标题两行分支；否则仅对指定游戏把每个UTF-16码元按半角1、全角2累计，超过12走既有 `xxs12` 紧凑两行分支。RC733仅把游戏条件从 `mastermind` 扩展为 `mastermind` 或 `shutbox`，没有改其他游戏或其他标题阈值，也没有缩短官方译名。
- 日语标题含全角片假名、中点与长音符等11个字符，视觉宽度22>12，命中后完整分两行显示「シャット・」／「ザ・ボックス」，UIA边界 `[186,156][372,246]`；旧单行为 `[216,184][377,219]`。其余17语标题UIA边界与修复前逐一相同（原本适合两行的俄/德/意/印尼/荷/波等仍保持原分支）。
- 预构建门禁发现一个值得记下的细节：页头条件最初写成 `this.gameId === 'shutbox') {` 的或分支形式，被 `check_lan_lobby_sync.py` 的 `this.gameId === '<id>') {` 正则误当成真正的组件挂载分支，导致“没找到游戏组件调用”的假失败。后续改为带括号的 `if ((this.gameId === 'mastermind') || (this.gameId === 'shutbox')) {`，正则不再误匹配，真正 `GShutBox` 大厅挂载及 `LANLINK PASS` 保留。

### 2.3 永久护栏

`tools/selfcheck_ai_guardrails.py` 更新RC732护栏以反映全角标题分支现覆盖 Mastermind 与 ShutBox，并新增RC733检查：锁定 ShutBox 三按钮仍为既有三个 `TG()` 文案、38vp高、原背景/字色、原启用条件与 `rollPlayer/hint/reset` 处理器；三者统一 `FontSize.xs` 13＋左右2vp内边距，权重1.15/1/1.05，旧 `FontSize.sm` 按钮样式不再存在；页面左右2vp与RC729的168vp小刺猬资源仍在；页头条件为带括号的 mastermind/shutbox 白名单。RC725至RC732旧护栏全部保留，自检由79项扩到 **80项**。

## 三、最终包

| 项目 | 最终值 |
|---|---|
| 包 | `release/onemore-2.1.0-rc733-debug-signed.hap` |
| 大小 | **222,363,711 B ≈ 212.063 MiB** |
| SHA-256 | `AA3D037AF64CFA1E7053F566150CECD1395677ADA14FE3F0E6DEA1F3A9716624` |
| release / entry | 同SHA，`entrySame=true` |
| 构建 | `HVIGOR_EXIT=0`；2026-12-26 06:10:51.67→06:33:23.78（+08:00），**1352.11秒 / 22分32.11秒**；改到共享GameHost触发更广的重新编译 |
| 相对RC732 | 222,363,991→222,363,711，**−280 B**；只改源码，无新增资源 |
| 真机 | onemore7，versionName 2.1.0 / versionCode 2100001，安装 `updateTime=1798238258146` |

## 四、最终真机矩阵：浅色18语 + 深色18语

最终包安装后，对全部18语分别在浅色、深色强制启动 ShutBox 并逐语实拍，读取真实按钮后实际点击本语「重开」再取最终UIA。两主题各18份PNG、18份 `<lang>.json` 与完整UI树；36张最终PNG的SHA-256逐一不同。证据目录：

- 浅色：`out/verify/rc733_final/`，联系表 `final_page1.png`、`final_page2.png`、`final_page3.png`、`bounds_summary.json`、`pixel_visibility_18lang.json`、`interaction_*`；
- 深色：`out/verify/rc733_final_dark/`，联系表 `dark_final_page1.png`、`dark_final_page2.png`、`dark_final_page3.png`、`bounds_summary.json`、`pixel_visibility_18lang_dark.json`；
- 总证：`out/verify/rc733_final_evidence.json`、`out/rc733_meta.json`、`out/rc733_selfcheck.txt`、`out/rc733_gates.txt`及副本。

### 4.1 每语最终标题、三按钮完整译文与位置

下表为浅色最终实测（深色文本与边界相同，只有英文深色因栅格舍入整体比浅色上移1px，见下）。三按钮高度均114px，宽度依次掷骰336、提示293、重开307px；`y`是按钮顶边，底边为 `y+114`。每语浅/深均 `ready=true`、`seenArt=true`、`resetFound=true`，实际点重开成功。初始阶段按规则只有「提示」为禁用态，所以截图中呈淡化；其译文完整，启用后明亮可读（见4.3真实操作）。

| 语言 | 页头标题实际显示 | 掷骰按钮 | 提示按钮 | 重开按钮 | 按钮顶边y(px) | 小刺猬插画UIA `[x1,y1][x2,y2]` |
|---|---|---|---|---:|---|
| zh | 关盒 | 掷骰 | 提示 | 重开 | 1346 | `[288,1556][792,2060]` |
| zh-Hant | 關盒 | 擲骰 | 提示 | 重開 | 1346 | `[288,1556][792,2060]` |
| en | Shut the Box | Roll dice | Hint | Restart | 1398 | `[288,1650][792,2154]` |
| ja | シャット・ザ・ボックス（两行完整） | サイコロを振る | ヒント | リスタート | 1347 | `[288,1619][792,2123]` |
| ko | 셧 더 박스 | 주사위 굴리기 | 힌트 | 재시작 | 1347 | `[288,1619][792,2123]` |
| fr | Fermez la boîte（两行完整） | Lancer les dés | Indice | Recommencer | 1329 | `[288,1581][792,2085]` |
| es | Cierra la caja | Lanzar dados | Pista | Reiniciar | 1325 | `[288,1577][792,2081]` |
| de | Schließ die Kiste（两行完整） | Würfeln | Hinweis | Neustart | 1391 | `[288,1643][792,2147]` |
| pt | Feche a caixa | Rolar dados | Dica | Reiniciar | 1325 | `[288,1577][792,2081]` |
| ru | Закрой коробку（两行完整） | Бросить кости | Подсказка | Заново | 1350 | `[288,1602][792,2106]` |
| it | Chiudi la scatola（两行完整） | Lancia dadi | Suggerimento | Rigioca | 1325 | `[288,1577][792,2081]` |
| ar | أغلق الصندوق | رمي النرد | تلميح | إعادة اللعب | 1370 | `[288,1646][792,2150]` |
| tr | Kutuyu Kapat | Zar at | İpucu | Yeniden başlat | 1322 | `[288,1581][792,2085]` |
| vi | Đóng hộp | Ném xúc xắc | Gợi ý | Khởi động lại | 1301 | `[288,1553][792,2057]` |
| id | Tutup Kotaknya（两行完整） | Lempar dadu | Petunjuk | Mulai ulang | 1325 | `[288,1577][792,2081]` |
| hi | बॉक्स बंद करो | पासा फेंकें | संकेत | पुनः आरंभ करें | 1323 | `[288,1539][792,2043]` |
| nl | Sluit de doos（两行完整） | Dobbelen | Hint | Herstarten | 1325 | `[288,1577][792,2081]` |
| pl | Zamknij pudełko（两行完整） | Rzuć kośćmi | Podpowiedź | Restart | 1304 | `[288,1598][792,2102]` |

- **浅色目视**：三张最终联系表全部实际打开逐图检查，并对 ja/fr/ko/ru/it/ar 打开原始1080px截图核对。修复前22处省略号全部消失：日语 `サイコロを振る`、`リスタート` 完整且页头两行全部假名；韩语 `주사위 굴리기`；法语 `Lancer les dés`、`Recommencer`；西班牙语 `Lanzar dados`；葡萄牙语 `Rolar dados`；俄语 `Бросить кости`、`Подсказка`；意大利语 `Lancia dadi`、`Suggerimento`；土耳其语 `Yeniden başlat`；越南语 `Ném xúc xắc`、`Khởi động lại`；印尼语 `Lempar dadu`、`Mulai ulang`；印地语 `पुनः आरंभ करें`；荷兰语 `Dobbelen`、`Herstarten`；波兰语 `Rzuć kośćmi`、`Podpowiedź` 等全部完整。按钮文字无溢出省略号，标题/说明/规则/九张玩家牌与九张电脑牌均未重叠或被挤出屏。
- **深色目视**：三张最终深色联系表已逐页打开。18语日志全部 `THEMEDBG game=shutbox dark=true forcedTheme=dark ...`；主按钮亮紫底白字、重开深灰底浅字、禁用的提示按原设计淡化且文字仍完整无省略号；启用状态另由俄语浅色真实操作确认。阿拉伯语RTL牌面与按钮顺序正常，最左 `إعادة اللعب` 完整可读；小刺猬暖色水粉图在黑底上圆角完整，说明文字与插画无重叠。
- 浅/深标题与按钮边界逐项比较：除 en 深色整体比浅色上移1px（例如按钮y1397对1398、插画顶1649对1650）外其余17语两主题UIA一致；两者尺寸与文本完全相同，像素检查均完整。

### 4.2 插画完整性

- 小刺猬原生图保持RC729的 `.width(168).height(168)`＝504×504px、圆角26vp，直接常驻根Column底部，不在Scroll内。最终36个样本UIA均为504×504px，浅色底边 **2043–2154px**，深色底边 **2043–2153px**；最低的是英语，最高底边2154仍小于手势条约2310px与屏幕2340px，远不触底。
- 逐行像素：每语在插画x `[288,792]` 内从UIA顶边前4px测到后4px，与页面背景色差超过阈值的有效行精确为 `top..top+503` 共 **504行**。`out/verify/rc733_final/pixel_visibility_18lang.json` 与 `out/verify/rc733_final_dark/pixel_visibility_18lang_dark.json` 均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**。
- 更宽的页面内容减少了若干语种长说明/规则的换行，插画比旧包更安全：英文底边2202→2154（上移48px），俄语2189→2106（−83px），日语2184→2123（−61px），简繁中文2081→2060（−21px），法/西/越/印尼/印地各上移24–25px；韩/德/葡/意/阿/土/荷/波原本已完整且换行数未变，底边保持。最靠下由旧包2202降到最终2154，留出更多底部呼吸空间。

### 4.3 真实交互：掷骰、提示启用与重开

- 全18语浅/深共 **36次实际重开**由最终UIA定位按钮后点击，均 `resetFound=true`，回到初始、三按钮译文仍完整、无崩溃或回退。
- 在最终包 onemore7 用 ru 浅色额外做真实运行态验证（不只点重开）：初始按钮 `Бросить кости / Подсказка / Заново` enabled依次为 `true / false / true`，长标签完整。实际点击掷骰按钮中心后，骰子显示 **5、6**，目标和显示 **11**，动态消息为「Выпало 11 : нажмите на открытые плитки на своей стороне, чтобы закрыть сумму (можно несколько; их сумма должна совпасть)」；按钮状态变为 `false / true / true`，三按钮文字仍完整。随后实际点击已启用、明亮的「Подсказка」，消息变为 **「Подсказка: закройте 2 + 9」**，玩家牌2和9出现蓝色高亮框；掷骰禁用态淡化、提示启用态亮紫白字，三按钮仍无省略号，插画完整可见。实拍 `out/verify/rc733_final/interaction_after_hint_ru.png` 与阶段UI `interaction_initial_ru_ui.json`、`interaction_after_roll_ru_ui.json`、`interaction_after_hint_ru_ui.json` 已保留；内置日志可见 `SHUTPLAYER close=2 roll=2 left=0`、`SHUTTEST self=PASS t1=true ... t8=true`。这只作通用处理器连通与启用态证据，不宣称其他17语都逐步打了完整一局。

## 五、门禁、累计与边界

- 最终静态复核（文档同步后同一工作树）：永久自检 **`RC733_GUARDRAIL_SELFCHECK PASS 80/80`**；`tools/check_all.py` **`GATES PASS 51/51`**，含DOCCHECK、OVERVIEWSYNC、LANLINK（大厅接线）、AIDISPLAY57、I18NPH `keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`；直接运行 `tools/check_ai_explain.py` **`AICHECK 57/57`**。结果保存到 `out/rc733_selfcheck.txt`、`out/rc733_gates.txt`、`out/rc733_ai_explain_direct.txt`、`out/verify/rc733_final_evidence.json`。
- 本轮是**质量修复与ShutBox单游戏全语种矩阵**，不是新增插画批次：新增原生图0张，真正豆包原生入包累计仍 **24张、覆盖24款游戏**；历史备用2张仍标备用。仅改本页容器留白/按钮样式/共享页头白名单条件，无新词条、权限、网络、存档、AI或玩法规则改动。
- 证据标准：是否真正无省略号以**最终PNG逐语目视及原尺寸特写**为主，UIA用于定位、真实点击、边界与完整译文核对；36张最终PNG哈希逐一不同、两主题像素全FULL、真实交互另存UIA与实拍。欢迎态「提示」禁用是游戏规则，不把其淡化误报为文字缺失；启用后对照为实拍俄语亮紫按钮。
- 未完成边界：本轮全18语浅/深只覆盖 **ShutBox 欢迎/空牌局初始态、简单难度、onemore7单设备**；运行态掷骰与提示只做了ru浅色真实点按，且掷出11时提示给2+9；其他掷骰结果、连续翻牌/爆点交接、电脑自动回合、胜利/平局、困难AI、联机中状态未逐语实测，其他游戏尤其紧凑按钮页仍需继续审计。未新增随包语言、全局皮肤/风格包、端侧模型或折叠屏第二设备实测。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`等待继续，整体大目标保持active。
- 模拟器已停止，`hw.ramSize=3072`已恢复；构建回执、提交SHA与远端核对见 `out/rc733_meta.json`、`out/verify/rc733_final_evidence.json`。
