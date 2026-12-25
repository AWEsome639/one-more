# RC731 真机验收：MathGuess 全18语浅/深矩阵，修复本地化按钮省略号截断

> 2026-12-26｜最终包 RC731｜起点是已验证的 RC730。本轮不是新增插画，而是按「新口径全语种」对**猜数字 MathGuess**做全部随包18语的真机浅/深核验。查清两件事：① 先前怀疑的「插画被裁切」不成立，18语插画实际全部完整渲染在屏内；② 联系表目视发现真正的缺陷是**既有本地化按钮被省略号截断**，共影响10种语言。仅调整既有按钮字号、内边距和重开按钮宽度后重建，最终包36个浅/深样本全部通过。累计真正豆包原生入包仍为 **24张、覆盖24款游戏**，本轮新增原生图0张。

## 一、审计起点：为什么先看 MathGuess

- RC730已提交并推送，HEAD `ae808a16f600a5ab04b45a16cfd3dbb252fbb12f`，备份分支 `backup/hp-main-20261218` 同SHA，工作树clean。RC730最终签名包 SHA-256 `AD3A9C14D60312093C55CFF26F8F787C149208D1D4CA794A38CA5EF111D2403A`。
- MathGuess欢迎态已有真实原生豆包插画「两只毛茸茸小乌龟/小鸟与木算盘」；中文布局的插画UI底边在2102px，距旧脚本的2113门槛最近，且标题、欢迎提示、进度、提示卡、中位与重开按钮都有各语种译文。因此先把它作为「新插画+长文案」的全语种压力样本。
- 修复前审计固定使用**旧RC730最终包**，在onemore7（1080×2340，3x密度）以 `aa start ... --ps gameId math_guess --ps lang <lang> --ps theme light --ps diff easy` 逐语冷启动、停演示、实拍并取UIA。原始证据在 `out/verify/rc731_lang/`，含18语 `<lang>.png`、`<lang>.json`、UI树、`bounds_summary.json`、`pixel_visibility_18lang.json`及联系表 `audit_before_page1.png`、`audit_before_page2.png`、`audit_before_page3.png`。修复前数据只作为缺陷before证据，不是最终交付证据。

### 1.1 撤回「插画被裁切」警报：18语实际全部完整

初始脚本按先前 `Scroll` 型页面的经验，把超过固定y2113当成裁切；UIA显示部分长译文语种把插画推得更靠下，于是出现了「CLIP」警报。回到最终截图做逐行像素测量后结论相反：

- 每语插画都是 **288×288px（96vp）**。对每个语种在插画实际x范围 `[396,684]` 内，从UIA顶边前3px到顶边+288+6px逐行检查与页面底色的差异；18语实测有效行都**精确等于UIA顶边..顶边+287**，即顶部、底部圆角与全部像素均在屏内，像素结果 `all18ArtFull=true`。
- MathGuess根布局是 `height('100%')` 的普通 `Column`，溢出可见，不是固定高度裁剪的 `Scroll`。较长的本地化说明换行后会把装饰自然向后推，但这是正常纵向流式布局，不是裁切。插画底边最高为**2200px**（俄语），小于屏高2340px，也高于约自2310px开始的系统底部手势条区域；没有贴底、出屏或盖住手势条。
- 修复前联系表上沿用的「CLIP」及按y2113算的“溢出”只是初始自动化误判的暂定标注，**不应当作真实裁切证据引用**。真实证据是 `out/verify/rc731_lang/pixel_visibility_18lang.json` 的逐语FULL结果与原始PNG；最终RC731也复核为全18语FULL。对先前给用户的错误警报在此明确更正。

### 1.2 真正的缺陷：本地化按钮显示省略号

UIA文本节点保存的是完整译文，仅靠抓字符串看不出视觉截断；把修复前截图的标题、提示、中位、主按钮、重开按钮逐图目视后，发现**重开按钮9语、中位按钮1语**的文字被控件内省略号截短。其余语种在该欢迎样本中未见同类截断。

| 受影响语言 | 控件（既有词条） | 修复前实际可见 | 完整译文 |
|---|---|---|---|
| ja | `重开` | `リス…` | リスタート |
| fr | `重开` | `Reco…` | Recommencer |
| de | `重开` | `Neust…` | Neustart |
| ar | `重开` | 被截为省略号（RTL） | إعادة اللعب |
| tr | `重开` | `Yenid…` | Yeniden başlat |
| vi | `重开` | `Khởi …` | Khởi động lại |
| id | `重开` | `Mulai …` | Mulai ulang |
| hi | `重开` | `पुनः …` | पुनः आरंभ करें |
| nl | `重开` | `Herst…` | Herstarten |
| ru | `中位` | `Медиа…` | Медиана |

韩语 `재시작`、`중앙값` 以及简中、繁中、英、西、葡、意、波兰语等重开在该样本原本完整；它们仍全部纳入最终回归。这个缺陷不是本轮新引入的插画造成，而是MathGuess既有固定按钮宽96vp、字号 `FontSize.md` 与长译文不匹配；属于必须修完才能交付全语种矩阵的真实界面问题。

## 二、修复：只调既有按钮样式，不换译文、不改逻辑

修改文件 `entry/src/main/ets/games/GMathGuess.ets`（RC730基础上只有这一个游戏源文件改动）：

1. **中位按钮**：`Button(TG('中位'))` 的样式由 `.fontSize(FontSize.md)` 改为 `.fontSize(FontSize.sm).padding({ left: 2, right: 2 })`。仍保留 `layoutWeight(1)` 三等分、`height(Cell.tap(44))`、既有紫底/文字色、聚焦/外框、`nudge(0)` 处理器。
2. **重开按钮**：`Button(TG('重开'))` 的样式由 `.fontSize(FontSize.md)` 改为 `.fontSize(FontSize.sm).padding({ left: 2, right: 2 })`，`.width(96)` 改为 `.width(128)`；仍为 `.height(Cell.tap(44))`，其余颜色、圆角、焦点与 `reset()` 处理器不动。真机UIA中按钮宽由288px变384px：LTR如日语x `[732,1020]` 变为 `[636,1020]`；阿拉伯语镜像布局的按钮仍在其逻辑位置，x `[60,348]` 变为 `[60,444]`。纵向位置与高度未变。

两处都是**全语种共用的通用样式**，没有语言特判。提示/AI、−1/+1、主猜测、进度、提示卡、历史、输入区、插画等均未改，没有新增或替换任何 `TG()` 词条、DICT键、权限、网络、存档或玩法。`tools/selfcheck_ai_guardrails.py` 增加永久护栏检查上述精确样式、既有按钮与既有插画仍在，并把自检从RC730的77项扩到 **78项**；RC725至RC730全部旧护栏保留。

## 三、最终包

| 项目 | 最终值 |
|---|---|
| 包 | `release/onemore-2.1.0-rc731-debug-signed.hap` |
| 大小 | **222,364,553 B ≈ 212.063 MiB** |
| SHA-256 | `9004D6BAC0BD262BE97A46DFA1B4D6E2177BD755F13AC61CAF3E70FFA4DE62C9` |
| release / entry | 同SHA，`entrySame=true` |
| 构建 | `HVIGOR_EXIT=0`；2026-12-26 03:42:52.15→03:53:19.91（+08:00），**627.76秒 / 10分27.76秒** |
| 相对RC730 | 222,364,699→222,364,553，**−146 B**；只改样式没有新增资源，签名包压缩差属正常 |
| 真机 | onemore7，versionName 2.1.0 / versionCode 2100001，安装 `updateTime=1798228641073` |

## 四、最终真机矩阵：浅色18语 + 深色18语

最终包安装后，对18语先浅色后深色逐语强制切换、重启MathGuess并实拍。每语至少验证标题/难度、提示/AI、中位与重开等本地化按钮可读，随后实际点按重开并取最终UIA与截图；浅/深各有18份独立实拍、18份结果JSON。证据目录：

- 浅色：`out/verify/rc731_final/`，最终联系表 `final_page1.png`、`final_page2.png`、`final_page3.png`；
- 深色：`out/verify/rc731_final_dark/`，最终联系表 `dark_final_page1.png`、`dark_final_page2.png`、`dark_final_page3.png`；全18语日志 `THEMEDBG game=math_guess dark=true forcedTheme=dark ...`。
- 总证：`out/verify/rc731_final_evidence.json`；各语原图、`<lang>.json`、`bounds_summary.json`均在上述目录。

### 4.1 每语实测标签、插画边界与重开动作

下表为浅/深两套实测共同结果；插画UIA在浅/深完全相同。每语浅色与深色均 `ready=true`、`resetFound=true`，实际点击UIA识别到的384px宽重开按钮后正常回到欢迎初态，插画仍完整。最终截图已逐页打开目视：**修复前被截的10个控件全部完整显示**，其余语种无回退；标题、难度、提示/AI、主猜测与状态行等仍完整，密集长文本正常换行；深色下紫/青色按钮文字对比清楚，阿拉伯语RTL控件顺序与译文显示正常。

| 语言 | 标题 / 难度（实际译文） | `中位`实际显示 | `重开`实际显示 | 插画UIA `[x1,y1][x2,y2]` | 底边px | 浅色重开 / 深色重开 |
|---|---|---|---|---|---:|---|
| zh | 猜数字 / 简单 | 中位 | 重开 | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| zh-Hant | 猜數字 / 簡單 | 中位 | 重開 | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| en | Math Guess / Easy | Median | Restart | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| ja | 数字当て / やさしい | 中央値 | リスタート | `[396,1858][684,2146]` | 2146 | ✓ / ✓ |
| ko | 숫자 맞추기 / 쉬움 | 중앙값 | 재시작 | `[396,1858][684,2146]` | 2146 | ✓ / ✓ |
| fr | Devine le nombre / Facile | Médiane | Recommencer | `[396,1863][684,2151]` | 2151 | ✓ / ✓ |
| es | Adivina el número / Fácil | Mediana | Reiniciar | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| de | Zahl erraten / Leicht | Median | Neustart | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| pt | Adivinhe o número / Fácil | Mediana | Reiniciar | `[396,1863][684,2151]` | 2151 | ✓ / ✓ |
| ru | Угадай число / Легко | Медиана | Заново | `[396,1912][684,2200]` | 2200 | ✓ / ✓ |
| it | Indovina il numero / Facile | Mediana | Rigioca | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| ar | خمّن الرقم / سهل | الوسيط | إعادة اللعب | `[396,1868][684,2156]` | 2156 | ✓ / ✓ |
| tr | Math Guess / Kolay | Medyan | Yeniden başlat | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| vi | Math Guess / Đơn giản | Trung vị | Khởi động lại | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| id | Math Guess / Mudah | Median | Mulai ulang | `[396,1863][684,2151]` | 2151 | ✓ / ✓ |
| hi | संख्या अनुमान / आसान | माध्यिका | पुनः आरंभ करें | `[396,1839][684,2127]` | 2127 | ✓ / ✓ |
| nl | Math Guess / Makkelijk | Mediaan | Herstarten | `[396,1814][684,2102]` | 2102 | ✓ / ✓ |
| pl | Math Guess / Łatwy | Mediana | Restart | `[396,1863][684,2151]` | 2151 | ✓ / ✓ |

- 插画18语浅、深均为 **288×288px**，底边最小2102、最大2200；位置随本地化文案长度正常流动，浅/深同语位置一致。深色并未改变布局。
- 像素复核文件：浅色 `pixel_visibility_18lang.json` 与深色 `pixel_visibility_18lang_dark.json` 均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**；各语实测行区间均为 `[top, top+287]`，无顶部/底部丢行、未触及手势条、不出屏。
- 证据严谨性说明：最终浅色首轮前6语曾出现 `resetFound=false`，原因是审计脚本仍按旧按钮288px宽寻找可点目标；改成实际384px后仅重跑了前6语，最终18/18浅色与18/18深色 `resetFound=true`，最终截图哈希也逐语独立不同。检验按钮是否完整以**修复后实际PNG目视**为准，UIA文本只作标签、边界与点击定位辅证，不单凭UIA字符串宣称无省略号。

## 五、门禁、边界与如实声明

- 静态最终复核（提交前同一工作树）：永久自检 **`RC731_GUARDRAIL_SELFCHECK PASS 78/78`**；`tools/check_all.py` **`GATES PASS 51/51`**，含DOCCHECK、OVERVIEWSYNC、AIDISPLAY 57、I18NPH `keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`；直接运行 `tools/check_ai_explain.py` **`AICHECK 57/57`**。证据保存到 `out/rc731_selfcheck.txt`、`out/rc731_gates.txt`、`out/rc731_ai_explain_direct.txt`及 `out/rc731_final_evidence.json`；未新增词条或语言，计数与RC730一致。
- 本轮是**质量修复与单游戏全语种真机矩阵**，不是新增插画批次：原生豆包入包累计仍 **24张、覆盖24款游戏**；历史备用2张仍标备用。RC731仅改样式，没有引入新图、换图或改其他游戏。
- 本轮完整18语浅/深只覆盖 **MathGuess**，不代表其余数百款已做完18语矩阵，也没有新增随包语言、全局皮肤/风格包或端侧模型。其他游戏/控件的类似长译文省略号风险仍需逐页面检；不把本轮的10处修复外推成「全应用全语种已零截断」。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`等后续任务继续pending，整体大目标保持active。
- 设备证据来自onemore7这一台1080×2340模拟器，已停止模拟器并将 `hw.ramSize`恢复为3072；未声称折叠屏、平板或第二台实体设备实测。构建回执、提交SHA与远端核对见 `out/rc731_meta.json`、`out/verify/rc731_final_evidence.json`。
