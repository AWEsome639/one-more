# RC706 真机验收：周期奖励永久收藏柜与RTL进度修复

> 2026-12-25｜最终包 **RC706**｜版本 2.1.0 / versionCode 2100001
> 内容：把周期任务获得的徽章、装饰、称号从“只出现在任务行”升级为周期任务卡内的**永久收藏柜**。只读已有永久回执，只陈列真实已领取的收藏；不改奖励发放、领取幂等、Equip、XP、周期计算或账本。真机阿拉伯语发现并拦截RC705计数倒序，RC706修复后交付。

## 一、最终包与候选隔离

| 项 | 值 |
|---|---|
| 最终包 | [onemore-2.1.0-rc706-debug-signed.hap](<../release/onemore-2.1.0-rc706-debug-signed.hap>)（本地 release，不随 git 提交） |
| 大小 | **208,138,672 B**（≈**198.497 MiB**） |
| SHA-256 | **`3327765C3CC28BB07DEF1501ED8CCD66028620BA93665526281C661800954A31`** |
| mtime | 2026-12-24T19:18:29.754Z（本地 2026-12-25 03:18:29） |
| 构建 | 03:17:23.61 → 03:18:30.51，约 **66.9秒**；`HVIGOR_EXIT=0`；release/entry成品同SHA |
| 相对RC704 | +**16,133 B**：一条全18语“收藏柜”标题、只读回执投影/UI、RTL方向隔离与自检；**无新位图/媒体/权限/依赖** |
| RC705候选 | 已实测但**不交付**：阿语截图进度视觉为`7 / 1`，已移出release并改名到 `D:/work/out/obsolete/onemore-2.1.0-rc705-superseded-rtl-count-7-1-DO-NOT-SHIP.hap`；其证据归档 `out/obsolete/rc705_candidate_evidence/`。最终只认RC706 |
| 安装 | onemore7 `hdc -t 127.0.0.1:5555 install -r` 成功；`bm dump` updateTime **1798140224958**、versionName `2.1.0`、versionCode `2100001` |
| 自动检查 | 真机 `PERIODICTEST PASS 8/8`；永久自检 **RC706 57/57**；最终 GATES **51/51** |

## 二、实现：只读收藏投影 + 小型横向陈列架

### 1. 数据层 `PeriodicTasks.ownedCollectibles()`

- 固定按 `PERIODIC_COLLECTIBLES` 目录顺序扫描 `state.claims` 的永久回执，仅当 `receipt.reward === reward` 时收入；同一奖励跨多个周期有重复回执也只列一次。
- XP回执、未知奖励、未领取奖励都不会进入列表；没有回执时返回空数组。
- **纯读取**：不调用`claim / persist / equipTitle / ProgressStore`，不创建或消费回执，不发XP。由既有的唯一写入路径继续管理领取/Equip/账本。
- `PeriodicTasks.selfTest()` 从7项扩到8项：沿用全部原周期/幂等/Equip检查后，验证日任务XP回执不被当收藏，真实领取一个`title:curious`后 `ownedCollectibles() === ['title:curious']`。最终设备启动日志实抓 **`PERIODICTEST PASS 8/8`**（多次启动重复PASS）。

### 2. 展示层 `SettingsTab.periodicCollection()`

- 位于设置→周期任务卡内部、全部任务行之后；新增`@StorageProp('periodicCollectiblesRev')`与既有`weekRev`作重绘源。只有 `periodicOwnedList().length > 0` 才渲染，无拥有收藏时完全不增加高度，不显示空占位/未解锁轮廓。
- Divider下为 `✦ 收藏柜` 标题与右侧 `n / 7` 进度。只为真实拥有的回执项生成卡片：**64vp（设备192×192px）已审核`PeriodicRewardArt`原画**、既有18语奖励名称（最多两行居中）、状态副标。
- 称号若正佩戴显示既有`佩戴中`（EN Equipped / DE Ausgewählt / AR مرتدٍ）并用强调色描边；其它已领取收藏与未佩戴称号显示既有`已领取`。没有新增奖励名或任务文案。
- `Scroll()`横向陈列，宽104vp卡片，不占额外整页纵向高度；为每张卡及标题合并读屏并给本地化无障碍文本。**Builder没有`onClick`、没有领取/佩戴/持久化调用**——收藏柜不是第二套钱包，领取仍在原任务行。
- 仅新增一条全18语标题`收藏柜`到`GameI18n.ets`；字典 keys **7178→7179**，placeholderKeys **2036不变**，mismatches0/langs18。无新图片、无规则/AI/计分/日志/权限/存储键改动。

### 3. 阿语真机抓到的RTL进度缺陷与RC706修复

- RC705在阿语浅色真机里，UIA逻辑字符是`1 / 7`，但截图RTL双向算法把它视觉排成 **`7 / 1`**——会让玩家误读为“7件中拥有1件”？恰好相反，显示成了已得7/总1，是实质错误；该候选立即隔离、不写最终交付。
- RC706新增`periodicOwnedCountText()`：用Unicode **LRI U+2066** 与 **PDI U+2069** 包住纯ASCII `已拥有 / 总数`，固定该小段按LTR显示；标题/奖励名/副标仍按阿语RTL正常镜像。最终阿语截图左侧清楚显示 **`1 / 7`**，UIA为含隔离符的`⁦1 / 7⁩`；读屏标题仍用普通语言语义。
- 同一最终RC706包的中/英/德截图也重新拍摄，进度仍为`1 / 7`视觉，无隔离符可见痕迹。

## 三、最终包真机验收（onemore7 1080×2340）

使用真实自然存档，不注入夹具：此前RC704真实完成数独后XP23/连续1天，已拥有的收藏是自然领取并佩戴中的 `title:curious`。本轮只导航/滚动查看设置，**没有点击领取/Equip，没有改进度**。

| 组合 | 实拍可见内容 | 观测/截图 |
|---|---|---|
| 中文·浅色 | 分隔线；`✦ 收藏柜` / `1 / 7`；**唯一**卡片为原创星盘纹章、`好奇探索者`、`佩戴中` | 图像bounds `[444,822][636,1014]`＝192×192px；名与副标在卡内；下方“难度自证/游戏偏好”正常。`rc706_settings_collection_zh.png`、`rc706_settings_collection_zh_ui.json` |
| 英文·深色 | `Collection` / `1 / 7`；`Curious Explorer` / `Equipped` | 深色surface下原画/紫强调描边/文字清楚；长英文名自动换成两行完整无省略号；图像`[444,710][636,902]`。`rc706_settings_collection_en_dark.png` |
| 德文·浅色 | `Sammlung` / `1 / 7`；`Neugieriger Entdecker` / `Ausgewählt` | 长德文名两行居中完整，副标完整；图像`[444,1021][636,1213]`；周围德文周期行不重叠。`rc706_settings_collection_de_light.png` |
| 阿拉伯语·浅色·RTL | 右起`✦ خزانة المقتنيات`，左侧**视觉`1 / 7`**；`المستكشف الفضولي`两行 / `مرتدٍ` | RC705倒序`7 / 1`已修复；图像`[444,1230][636,1422]`；RTL标题、卡、周围内容不重叠。`rc706_settings_collection_ar_light.png` |

- 四语截图都只显示**一张**卡且计数1/7；未拥有的六件（坚持/专注/年度星徽章、嫩芽盆栽、岁末灯笼、持之以恒称号）未作为已拥有卡片渲染。图像确认为七件奖励中`title:curious`的已审核192派生纹章，与卡名/佩戴状态相符。
- 正常重启回中文浅色经典首页：`LV1 / 再攒77点经验 / 23% / 1天`，与RC704真实通关后的基线一致；本轮未发新奖、未改XP/成就/周期账本。首页证据`rc706_restored_home.png`、`rc706_home_after_upgrade.png`。
- 说明：真实自然存档当前只自然拥有1件永久收藏，所以真机验证的是“1/7且只列拥有一件”的真实状态。空拥有隐藏与多件同时横向滚动未用真实账本逐状态截图；纯投影按目录去重/只取回执已由自检/源码契约锁定，不冒称已实拍七件满柜。

## 四、自动门禁、运行与边界

- `selfcheck_ai_guardrails.py` 新增RC706契约：标题18语非空；`ownedCollectibles`只读目录顺序/去重/不含XP或未知；自测8项；Settings观察`periodicCollectiblesRev`；有拥有才显示收藏柜、`Text(this.periodicOwnedCountText())`与`\u2066`/`\u2069`隔离；真实奖励原画64vp、既有名/状态、无障碍、横向Scroll；无点击/领取/Equip/ProgressStore/persist调用。旧RC686/687/701只更新了新增`PERIODIC_COLLECTIBLES`导入形状，未放宽其账本/幂等约束。实跑 **RC706_GUARDRAIL_SELFCHECK PASS 57/57**。
- 最终 `GATES PASS 51/51`：AICHECK55/55、AIDISPLAY56、SKINCHECK、I18NPH **keys7179 / placeholderKeys2036 / mismatches0 / langs18 / parseErrors0 / thinRows0**、总览同步、文档一致与最终包SHA校验全过。
- 运行：清日志后多语启动、7次滚动定位收藏柜，`hilog -x` **6630行、THREAD_BLOCK_3S=0**；正常重启首页保留XP23。最终德语进程单次驻留PSS **272,831KiB≈266.4MiB**，不是峰值/时延基准。emu已停、`onemore7/config.ini`恢复`hw.ramSize=3072`。
- 证据：`D:/work/out/verify/rc706_final_evidence.json`（最终包/候选隔离、回执投影、四语UIA bounds、6张截图SHA、运行观测、恢复状态）；原始UIA/hilog同目录`rc706_*`。构建元数据`out/rc706_meta.json`。**`out/verify`不含RC705图**，已整体移至`out/obsolete/rc705_candidate_evidence`供追溯，不交付。
- **边界**：这是只读收藏展示，不给徽章/装饰新增实际佩带位、游戏内权益、摆放、分享卡或详情页；收藏柜只在设置周期任务卡内，未接首页/统计；重复/多件UI滚动未自然存档实拍；新标题全18语入字典/门禁，真机逐语图为中/英/德/阿四种，其余14语未逐语截图。大目标仍active。
