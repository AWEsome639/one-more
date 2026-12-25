# RC732 真机验收：Mastermind 全18语浅/深矩阵，修复紧凑按钮与日语页头标题截断

> 2026-12-26｜最终包 RC732｜起点是已验证的 RC731。本轮继续「每个改动覆盖全部随包语言」的长期硬要求，对**珠玑妙算 Mastermind**在旧RC731最终包上逐语实拍，发现真实且范围很广的界面缺陷：底部三个既有本地化按钮在 **15种语言**中出现省略号截断（共 **27处按钮显示**），其中连英语 `Restart` 都被截成 `Res…`；日语页头游戏名也被截。只调整通用按钮尺寸/字号与共享页头中仅限该游戏的标题宽度分支后重建，最终包浅色18语+深色18语全部通过，原生小象圆珠盘插画仍逐像素完整。本轮新增原生图 **0张**，累计真正豆包原生入包仍为 **24张、覆盖24款游戏**。

## 一、审计起点与修复前真机结果

- RC731已提交并推送，HEAD `349909010c5a959ce0b7c6bebd1deabce710787d`，工作树clean；其最终包SHA-256 `9004D6BAC0BD262BE97A46DFA1B4D6E2177BD755F13AC61CAF3E70FFA4DE62C9`。
- 静态筛查近期改过且有新增原生图的页面时，看到 `GMastermind.ets` 底部「清空」「重开」仍是 **固定80vp宽、FontSize.md（16）**，比刚修的MathGuess重开96vp还窄；译文却含 `Очистить`、`Bersihkan`、`Recommencer`、`إعادة اللعب`、`पुनः आरंभ करें` 等长词。Mastermind也是RC729新增小象水粉插画的宿主，因此优先做它的全语种压力审计。
- 修复前证据固定使用旧RC731最终包，在onemore7（1080×2340，3x密度）逐语执行 `aa start ... --ps gameId mastermind --ps lang <lang> --ps theme light --ps diff easy`，等待游戏与小象插画就绪、停止演示、实拍。每语实际点击的是旧UIA中的重开按钮（旧宽度240px），18/18均能重置回欢迎态。原始PNG、UIA、结果JSON和总览在 `out/verify/rc732_lang/`（`before_summary.json`、三张 `audit_before_page1..3.png`、三张原生分辨率页头条 `headers_before_page1..3.png`）。

### 1.1 修复前被截断的既有控件

UIA文本属性保存的是完整译文；以下截断均由实际PNG目视确认，不依赖字符串推断。**修复前18语中只有zh、zh-Hant、ko的底部三按钮全部完整；其余15语至少有一个按钮被截。**

| 控件（既有词条） | 受影响语言数 | 修复前实际可见的截断（按语言） |
|---|---:|---|
| 「提交」 `提交` | 1 | ru：`Подтвердить` → `Подтверд…`（连128vp宽的紫色主按钮也放不下） |
| 「清空」 `清空` | 11 | fr `Effacer`→`Effa…`；de `Leeren`→`Lee…`；pt `Limpar`→`Lim…`；ru `Очистить`→`Очи…`；it `Cancella`→`Can…`；tr `Temizle`→`Tem…`；vi `Xóa hết`→`Xóa…`；id `Bersihkan`→`Ber…`；hi `साफ़ करें`→`साफ़…`；nl `Wissen`→`Wis…`；pl `Wyczyść`→`Wyc…` |
| 「重开」 `重开` | 15 | en `Restart`→`Res…`；ja `リスタート`→`リ…`；fr `Recommencer`→`Rec…`；es `Reiniciar`→`Rei…`；de `Neustart`→`Neu…`；pt `Reiniciar`→`Rei…`；ru `Заново`→`Зан…`；it `Rigioca`→`Rigi…`；ar `إعادة اللعب` 被省略号截断；tr `Yeniden başlat`→`Yeni…`；vi `Khởi động lại`→`Khở…`；id `Mulai ulang`→`Mul…`；hi `पुनः आरंभ करें`→`पुनः …`；nl `Herstarten`→`Her…`；pl `Restart`→`Res…` |
| 页头游戏名 | 1 | ja：`マスターマインド`→`マスターマ…`（单行缩字后仍被截） |

其中英语、西班牙语只有「重开」被截；俄语三个底部按钮全部被截；日语底部重开与页头标题同时被截。它们与欢迎插画无关，是Mastermind既有紧凑控件及页头标题缩字策略在长译文下的真实缺陷，修复前不能宣称全语种适配完成。

## 二、修复：按钮通用样式 + 仅限Mastermind的标题宽度判据

### 2.1 `entry/src/main/ets/games/GMastermind.ets`

仅调整底部按钮行，既有 `TG('提交')`、`TG('清空')`、`TG('重开')` 三个词条全部沿用，无新增、替换或缩写译文：

- `Row` 间距由 `Space.md`（16vp）改为 `Space.xs`（6vp），整行仍在原固定操作区，不新增第二行、不改变纵向高度。
- 「提交」：`FontSize.md`（16）→ `FontSize.xs`（13），加 `.padding({ left: 2, right: 2 })`；仍为 `layoutWeight(1)`、青底、原字色、`height(Cell.tap(38))`、原 `enabled/focusable/onFocus/onBlur/outline/onKeyEvent/onClick`。
- 「清空」「重开」：`FontSize.md`→`FontSize.xs`，加同样的左右2vp内边距；`.width(80)` 改为 `.layoutWeight(1)`。原高度44vp、背景 `this.theme.surfaceAlt`、字色 `this.theme.ink`、圆角、禁用/焦点/键盘处理与 `clearCur()` / `reset()` 均不改。
- 真机UIA尺寸变化：修复前提交384×132px（128×44vp），清空、重开各240×132px（80×44vp），按钮间空隙各48px（16vp）；修复后三按钮均为 **308×132px（约102.67×44vp）**，间距各18px（6vp），整行占宽仍960px（320vp），各语种的纵向位置不变。LTR下三按钮x依次 `[60,368]`、`[386,694]`、`[712,1020]`；阿拉伯语RTL视觉顺序镜像，提交在最右 `[712,1020]`、清空居中 `[386,694]`、重开在最左 `[60,368]`。
- 这不是「只改英文」或「缩短译文」：同一套通用样式让俄语 `Подтвердить`、土耳其语 `Yeniden başlat`、印尼语 `Bersihkan`、印地语 `पुनः आरंभ करें` 等在各自按钮中完整显示；按钮字色/背景/可点区域与玩法保持。

### 2.2 `entry/src/main/ets/pages/GameHost.ets`

共享页头 `narrowLongTitle()` 原本在窄屏（`Bp.width < 420`）且标题码点长度 `> 12` 时走既有紧凑两行小字号分支。日语 `マスターマインド` 只有8个假名，不命中原长度门槛，单行自动缩字后仍出现省略号。RC732在**不改官方译名**的前提下，仅当 `this.gameId === 'mastermind'` 时按全角视觉宽度计算：每个UTF-16码元 `<0x2E80` 计1、其余全角/宽字符计2；累计 `> 12` 才返回原有紧凑分支。日语8个全角字符=16，命中；韩语6字符=12不命中，中文4字=8不命中，其他Mastermind译文也不命中。最终只有日语标题UIA边界由单行 `[216,184][377,219]` 变为两行 `[186,149][367,253]`，其余17语标题边界与修复前逐一相同，也未改变其他游戏标题判据。

### 2.3 永久护栏

`tools/selfcheck_ai_guardrails.py` 新增RC732检查：锁定Mastermind底部三按钮的紧凑行距、`FontSize.xs`、左右2vp内边距、三处 `layoutWeight(1).height(Cell.tap(38))`、不再有旧80vp固定宽度，既有三个 `TG()` 文案/处理器/颜色与RC729小象资源仍在；同时锁定页头仅限Mastermind的视觉宽度分支。RC725至RC731全部旧护栏保留，自检从78项扩到 **79项**。

## 三、最终包

| 项目 | 最终值 |
|---|---|
| 包 | `release/onemore-2.1.0-rc732-debug-signed.hap` |
| 大小 | **222,363,991 B ≈ 212.063 MiB** |
| SHA-256 | `B1E0DCD56AFFA3D40B73DAB9DDD6E167C883985BB9BA1321E52B1B7DE5F303F8` |
| release / entry | 同SHA，`entrySame=true` |
| 构建 | `HVIGOR_EXIT=0`；2026-12-26 04:44:25.74→05:07:34.92（+08:00），**1389.18秒 / 23分09.18秒**；本次改到共享GameHost触发更广的重新编译，构建时间较RC731长 |
| 相对RC731 | 222,364,553→222,363,991，**−562 B**；只改源码样式/标题判断，无新增资源 |
| 真机 | onemore7，versionName 2.1.0 / versionCode 2100001，安装 `updateTime=1798233063678` |

## 四、最终真机矩阵：浅色18语 + 深色18语

最终包安装后，对全部18语分别在浅色、深色强制启动Mastermind并逐语实拍，每语再实际点击重开并取最终UIA。两主题各18份PNG、18份 `<lang>.json` 和完整UI树，各18个最终PNG的SHA-256均互不相同。

- 浅色最终证据：`out/verify/rc732_final/`，联系表 `final_page1.png`、`final_page2.png`、`final_page3.png`；
- 深色最终证据：`out/verify/rc732_final_dark/`，联系表 `dark_final_page1.png`、`dark_final_page2.png`、`dark_final_page3.png`；
- 总证：`out/verify/rc732_final_evidence.json`、`out/rc732_meta.json`；UIA、像素测量与交互佐证见本文章第五节及证据目录。

### 4.1 每语最终标题、三个按钮完整译文与边界

下表为浅色最终实测；深色18语的标题、三个完整按钮文本、UIA边界与浅色完全相同，仅配色与日志主题不同。三按钮宽度均308px、高度132px，`y`列是按钮顶边（底边为y+132）。每语浅、深均 `ready=true`、`seenArt=true`、`resetFound=true`，实际点按重开成功。

| 语言 | 页头标题实际显示 | 提交按钮 | 清空按钮 | 重开按钮 | 底部按钮顶边y(px) | 小象插画UIA `[x1,y1][x2,y2]` |
|---|---|---|---|---:|---|
| zh | 珠玑妙算 | 提交 | 清空 | 重开 | 1294 | `[306,1520][774,1988]` |
| zh-Hant | 珠璣妙算 | 提交 | 清空 | 重開 | 1294 | `[306,1520][774,1988]` |
| en | Mastermind | Submit | Clear | Restart | 1281 | `[306,1489][774,1957]` |
| ja | マスターマインド（两行完整） | 提出 | 消去 | リスタート | 1314 | `[306,1499][774,1967]` |
| ko | 마스터마인드 | 제출 | 비우기 | 재시작 | 1316 | `[306,1530][774,1998]` |
| fr | Mastermind | Envoyer | Effacer | Recommencer | 1275 | `[306,1486][774,1954]` |
| es | Mastermind | Enviar | Borrar | Reiniciar | 1267 | `[306,1482][774,1950]` |
| de | Mastermind | Absenden | Leeren | Neustart | 1277 | `[306,1487][774,1955]` |
| pt | Mastermind | Enviar | Limpar | Reiniciar | 1273 | `[306,1485][774,1953]` |
| ru | Мастермайнд | Подтвердить | Очистить | Заново | 1287 | `[306,1492][774,1960]` |
| it | Mastermind | Invia | Cancella | Rigioca | 1275 | `[306,1486][774,1954]` |
| ar | ماسترمايند | إرسال | مسح | إعادة اللعب | 1312 | `[306,1528][774,1996]` |
| tr | Mastermind | Gönder | Temizle | Yeniden başlat | 1286 | `[306,1492][774,1960]` |
| vi | Mastermind | Gửi | Xóa hết | Khởi động lại | 1268 | `[306,1482][774,1950]` |
| id | Mastermind | Kirim | Bersihkan | Mulai ulang | 1274 | `[306,1485][774,1953]` |
| hi | मास्टरमाइंड | जमा करें | साफ़ करें | पुनः आरंभ करें | 1308 | `[306,1498][774,1966]` |
| nl | Mastermind | Verzenden | Wissen | Herstarten | 1270 | `[306,1484][774,1952]` |
| pl | Mastermind | Wyślij | Wyczyść | Restart | 1263 | `[306,1480][774,1948]` |

- **浅色目视**：三张最终联系表已实际打开逐图检查。修复前的全部27处按钮省略号与日语标题省略号均消失：英语 `Clear`、`Restart` 完整；法语 `Effacer`、`Recommencer` 完整；俄语 `Подтвердить`、`Очистить`、`Заново` 三个完整且仍清楚可读；土耳其语 `Temizle`、`Yeniden başlat`；越南语 `Xóa hết`、`Khởi động lại`；印尼语 `Bersihkan`、`Mulai ulang`；印地语 `साफ़ करें`、`पुनः आरंभ करें`；荷兰语 `Wissen`、`Herstarten`；波兰语 `Wyczyść`、`Restart` 等均完整，无回退。日语页头标题分两行显示全部 `マスターマインド`，与左侧返回键、右侧星标之间无重叠；标题字体虽小但完整。顶部提示/AI按钮、次数/最佳命中、六色盘、说明文字均正常。
- **深色目视**：三张深色最终联系表已逐页打开。18语日志全部 `THEMEDBG game=mastermind dark=true forcedTheme=dark ...`；青底提交按钮、深灰底清空/重开按钮与浅色文字对比清楚，修复后的按钮和日语两行标题完整无省略号；阿拉伯语RTL顺序为提交最右、清空居中、重开最左，三个译文完整；小象暖色水粉图在黑底上仍为完整圆角画面、与下方说明互不遮挡。

### 4.2 插画完整性（避免把正常滚动误判为裁切，也不放过真实遮挡）

RC729把Mastermind的156vp（468×468px）小象圆珠盘插画放在猜测记录 `Scroll` 的末尾，属于会随记录增长的滚动内容。它在欢迎态位于固定按钮行下方，不是新的本轮改动。最终两主题逐语实测：

- 18语浅/深共36个样本的插画UIA均为 **468×468px**、`[306,top][774,top+468]`，每个都完整位于该语 `Scroll` 可视边界内（`artInsideScrollViewport=true`）。最靠下的是韩语 `[306,1530][774,1998]`，底边1998px仍小于逻辑滚动视口底2057px，更在屏幕高2340px与手势条上方。
- 对每语在插画x范围 `[306,774]` 内从UIA顶边前4px到后4px逐行统计与页面背景色差；修复后的测量行都精确覆盖 **top..top+467 共468行**。`out/verify/rc732_final/pixel_visibility_18lang.json` 与 `out/verify/rc732_final_dark/pixel_visibility_18lang_dark.json` 均 **`all18ArtFull=true`、`all18AboveHomeIndicator=true`**。底边范围1948..1998px，无缺行、无底部被Scroll视口切掉。
- 真实交互后的另一状态：在zh浅色实际填色并提交后，`Scroll` 内出现第1条猜测记录，插画随记录排在下方仍完整可见，说明文字仍在屏内；见 `out/verify/rc732_final/interaction_submitted.png`。欢迎态逐语像素完整与交互实测互不替代；未声称填充10条记录或结算浮层时的全语种状态都已核验。

### 4.3 真实交互复核

在最终RC732包的onemore7环境实际点按，未只看源码：

- 全部36次浅/深审计都由审计器在停演示后按本语重开译文定位实际按钮并点击，之后UIA仍含完整三按钮、计数回到 `0/10`、`resetFound=true`，无崩溃或布局回退。
- zh浅色额外核对本轮改到的三个按钮处理器：从欢迎态实际点色盘A并依次放入四个槽，界面出现4个已放颜色（色盘常驻的字母A另计）；点真实「清空」后四个已放颜色全部消失、只剩色盘A、次数保持 `0/10`；重新放入四个A后点真实「提交」，次数由 `0/10` 变 `1/10`，记录区出现第1条猜测与 `● 0   ○ 0` 反馈，待填槽清空、色盘常驻A仍在，按钮仍完整显示。UIA阶段证据 `interaction_filled_ui.json`、`interaction_cleared_ui.json`、`interaction_ready_submit_ui.json`、`interaction_submitted_ui.json` 与实拍 `interaction_submitted.png` 均在 `out/verify/rc732_final/`。只验证样式与既有处理器连通，不为本轮虚构新规则/计分测试。

## 五、门禁、累计与边界

- 最终静态复核（文档同步后同一工作树）：永久自检 **`RC732_GUARDRAIL_SELFCHECK PASS 79/79`**；`tools/check_all.py` **`GATES PASS 51/51`**，含DOCCHECK、OVERVIEWSYNC、AIDISPLAY 57、I18NPH `keys=7180 placeholderKeys=2036 mismatches=0 langs=18 parseErrors=0 thinRows=0`；直接运行 `tools/check_ai_explain.py` **`AICHECK 57/57`**。结果保存到 `out/rc732_selfcheck.txt`、`out/rc732_gates.txt`、`out/rc732_ai_explain_direct.txt`及 `out/rc732_final_evidence.json`；无新增/修改DICT键或语言计数。
- 本轮是**质量修复与Mastermind单游戏全语种矩阵**，不是新增插画批次：新增原生图0张，真正豆包原生入包累计仍 **24张、覆盖24款游戏**；历史备用2张仍标备用。仅改既有按钮样式和标题布局，无新资源、权限、网络、存档或玩法规则改动。
- 证据标准：最终是否完整以**修复后PNG逐语目视**为主，UIA用于定位/边界/真实点击与完整译文核对；每语截图SHA-256独立，浅/深共36张实拍可复算。证据总文件含逐语标题、按钮文本/边界、插画/滚动边界、像素与交互结果。
- 未完成边界：本轮全18语浅/深只覆盖 **Mastermind欢迎空记录、简单难度、onemore7单设备**；提交一条记录只做了zh浅色抽查，其他难度、多条记录滚动、AI代打中/结算浮层、其他游戏尤其固定宽度控件仍需逐页面审计，不把本轮27处修复外推为「全应用全语种已零截断」。未新增随包语言、全局皮肤/风格包、端侧模型或折叠屏第二设备实测。`rc1723-all-languages-matrix`继续active，`rc1731-art-remaining-spaces`等任务继续pending，整体4GB大目标保持active。
- 模拟器已停止，`hw.ramSize=3072`已恢复；构建回执、提交SHA与远端核对见 `out/rc732_meta.json`、`out/verify/rc732_final_evidence.json`。
