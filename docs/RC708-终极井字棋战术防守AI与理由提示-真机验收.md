# RC708 真机验收：终极井字棋战术防守AI与真实理由提示

> 2026-12-25｜最终包 **RC708**｜版本 2.1.0 / versionCode 2100001
> 把「终极井字棋」AI与提示改为共用纯一步半战术评估：会避免把整盘胜利直接送给对手、区分赢小盘与防小盘、计真实双威胁，提示理由由候选分类产生。只改`GUltimateTTT.ets`与AI门禁；无新词条/图片/权限/联网。

## 一、最终包与候选隔离

| 项 | 值 |
|---|---|
| 最终包 | [onemore-2.1.0-rc708-debug-signed.hap](<../release/onemore-2.1.0-rc708-debug-signed.hap>)（本地release，不随git） |
| 大小 / SHA-256 | **208,154,514 B（≈198.512 MiB）** / **`56848B420DBB206E9E6F088A8D9765C053089EF2EF312C5D09A02EF5419EB1F0`** |
| 构建 | 04:11:41.37→04:23:00.30，约 **11分18.9秒**，`HVIGOR_EXIT=0`，release/entry同SHA；较RC706 +**15,842B**，无新词条/媒体 |
| 安装 | onemore7 install成功；`bm dump` version2.1.0/2100001、updateTime **1798144023299** |
| RC707候选 | 真机日志`t6=false`：我写的“和局”夹具实际形成O斜线三连，评估器正确返回胜者。产品逻辑未坏，属夹具错误；RC707移出release到`out/obsolete/…rc707…DO-NOT-SHIP.hap`，证据移`out/obsolete/rc707_candidate_evidence`，不交付。RC708只把和局阵列改为真正无三连图案后重编复验 |
| 最终检查 | 真机`UTTTTEST PASS`、`UTTTLANTEST PASS`、**`UTTTWHYTEST self=PASS t1..t6=true`**；永久自检 **58/58**；GATES **51/51**；AICHECK **56/56**、AIDISPLAY **57款** |

## 二、算法改动（`entry/src/main/ets/games/GUltimateTTT.ets`）

- **纯函数层**：`utttAfterMove`复制盘面/落子/更新小盘结果并给出强制下一盘`target`；`utttReplyThreat`只枚举对手遵从该target的真正合法空位，返回`2`=对手可立即赢整盘、`1`=可立即赢小盘、`0`=无；`utttThreatCount`数我方在当前开放小盘制造多少条“两子+一空”的威胁；`utttScoreMove`给确定性分值；`utttReasonKey`只按真实候选分类返回既有TG键。不读组件、不调用随机/时间。
- **排序与分差**：自己赢整盘 **+1,000,000**；走后对手立即赢整盘 **−900,000**、仅可赢小盘 **−3,000**；自己赢小盘 **+5,000**；每条双威胁 **+160**；送对手自由选盘略−25；占中盘+30、小盘中格+12、角+6。若自己赢小盘同时送整盘仍被巨大负分压过；只防小盘但自己可赢小盘则净正，合理取舍。
- **难度不变**：困难仍完全确定；普通/简单保留既有正向小噪声，但分差保证不会盖过立即获胜或避免立即失盘。`aiMove()`只改评分，合法走法枚举、落子/强制盘/胜负/LAN规则未改。AI只在真实公开盘面搜索一步对手回应，无私下看牌或作弊。
- **和局闭合**：旧`aiMove`模拟只把`lr===2`写进`mac`，满盘和局3被漏写；新`utttAfterMove`对任何非0 `localResult`（1/2/3）都写入`mac`，与`play()`既有落库口径一致，搜索不再把已和的小盘当开放盘。
- **提示**：`hint()`改用同一`utttScoreMove`，`whyUltimate()`返回`TG(理由键)`。实际理由：自己可“赢下整盘/赢下小盘”；若所选安全而其它合法选择会让对手立即赢盘，标“防守”；制造≥2威胁或一般位置收益仍用既有“限制对手”；中盘用既有“占住中盘”。不新增18语词条、不改原棋盘绘制/落子交互/按钮；措辞全部来自既有已译键。

## 三、真机固定盘面自测与实拍

最终RC708在onemore7三次启动（中/英/德）都抓到同一确定性证据：
`UTTTWHYTEST self=PASS t1=true t2=true t3=true t4=true t5=true t6=true riskyMacro=-900019 safeCenter=42 blockLocal=6 feedLocal=-2994 ms=35/33/26`。

- t1：自己完成第三小盘→整盘胜，分1,000,000，理由“赢下整盘”。
- t2：自己只赢一个小盘，分≥5000<10000且大盘未成线，理由“赢下小盘”。
- t3：对手已占两小盘并在第三盘两连；送自由选盘的候选 **−900,019**，安全占中候选 **+42**，理由“防守”。它既可直接堵对手成线格，也可在规则允许时把对手送去别的开放盘，两者都如实属避免立即失盘。
- t4：对手威胁立即赢一小盘；直接占成线空位 **+6**，把对手送去该盘让其成线 **−2994**，理由“防守”。
- t5：两子+一空威胁数≥2；空盘首手中心格分值高于相邻格，理由“占住中盘”。
- t6：修正后的满盘和局图案`[2,1,2,2,1,1,1,2,0]`由O填最后格，localResult=3并写入mac[0]=3关闭，不再误判为胜或开放。
- 旧 `UTTTTEST self=PASS`（大盘三连/强制目标/小盘三连）与 `UTTTLANTEST self=PASS`（LAN落子协议）保持。

真机真实点“提示”（只读，不落子）：空盘困难/普通下三语UIA与截图：

| 组合 | 可见消息 | 盘面 |
|---|---|---|
| 中文浅色 | `建议：5,5（占住中盘）` | 新评估选中央小盘中央格；原有绿色提示圆环准确画在棋盘中心，未落子 |
| 英文深色 | `Suggestion: 5,5（takes the centre board）` | 同一中心建议，深色画布网格/绿色环清楚 |
| 德文浅色 | `Vorschlag: 5,5（nimmt das mittlere Brett）` | 同一中心建议，状态文字完整可读 |

截图：`rc708_uttt_zh_light_hint.png`、`rc708_uttt_en_dark_hint.png`、`rc708_uttt_de_light_hint.png`；原始UIA在`out/verify/rc708_uttt_*`。本切片对新防守/理由的直接可复算证据是设备`UTTTWHYTEST`固定盘面分值；真机截图验证的是新评估接入后提示实际可点/可见/三语显示，不是声称已在真机手走到互有双威胁的终局。

## 四、回归、只读与边界

- `tools/check_ai_explain.py`纳入`('GUltimateTTT.ets','whyUltimate','UTTTWHYTEST')`，`check_ai_display.py`纳入msg并保持建议前缀；永久自检升级**58/58**锁纯函数只读、评分/理由键、AI/提示共用、难度噪声、和局3写入与门禁。最终GATES**51/51**；I18NPH keys7179/placeholderKeys2036/mismatches0/langs18不变（本轮不改字典）。AICHECK56/56、AIDISPLAY57款。
- 本轮只按提示，不下棋、不结算、不发奖；正常重启回中文浅色经典首页仍是RC704真实通关留下的**XP23/23%/连续1天**。清日志后多语启动/提示共6526行hilog **THREAD_BLOCK_3S=0**；德语运行态单次PSS **255,898KiB≈249.9MiB**，不是峰值或时延基准。emu停cfg恢复3072。
- 证据`out/verify/rc708_final_evidence.json`、`out/rc708_meta.json`；`verify`不含RC707图（已归档`out/obsolete/rc707_candidate_evidence`）。RC707/RC705候选均隔离不交付。
- **边界**：这是确定性一步半战术评估，不是完整博弈求解器/端侧神经模型，不保证终极井字棋全局最优；但它能真实防一手立即丢整盘/丢小盘、优先自己赢盘并解释依据。只改了此游戏的AI评分与提示分类；真机提示截图三语，其余15语沿用既有词条与同一理由键未逐语截图。既有英文/德文理由外层全角括号来自原消息格式，纯外观小瑕疵未在本轮改文案；LAN对局禁AI/提示规则未动。大目标active。
