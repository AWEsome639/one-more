# One More · 一局

<p align="center">
  <img src="https://img.shields.io/badge/Platform-HarmonyOS%20Next-0A59F7?style=for-the-badge&logo=harmonyos&logoColor=white" alt="HarmonyOS">
  <img src="https://img.shields.io/badge/Language-ArkTS-3178C6?style=for-the-badge&logo=typescript&logoColor=white" alt="ArkTS">
  <img src="https://img.shields.io/badge/Games-394-FF6B6B?style=for-the-badge" alt="398 games">
  <img src="https://img.shields.io/badge/Offline-100%25-2EA043?style=for-the-badge" alt="Offline">
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" alt="MIT">
</p>

> **版本状态**：**v2.0.1 已发布**（355 款游戏 / 12 语言 / 420 个 `.ets`） · **v2.1.0 开发中**（435 款游戏 / 18 语言 / 506 个 `.ets`，每日推进）。下文数字描述的是开发中的 v2.1.0。



<p align="center">
  <img src="docs/screenshots/01-首页.png" width="200" alt="首页">
  <img src="docs/screenshots/04-AZ列表.png" width="200" alt="游戏列表">
  <img src="docs/screenshots/05-游戏内页.png" width="200" alt="游戏内页">
  <img src="docs/screenshots/02-统计页.png" width="200" alt="统计">
  <img src="docs/screenshots/06-联机大厅.png" width="200" alt="联机大厅">
</p>

<p align="center">
  <b>435 款小游戏，不用联网也能玩。</b><br>
  点开就玩。
</p>

---

> 局域网联机 **55 款**（`LanLobby.LAN_GAMES` 白名单；2026-12-19 新增 #435 约特棋）；游戏总数 435 款。


> AI 难度三档可量化：困难档两层搜索（亚马逊 762 候选/≈736ms）对简单档抽样（147 候选/≈85ms）。

## 这是什么

**One More** 是一套为 HarmonyOS（鸿蒙）原生开发的**单机小游戏合集** ——
435 款游戏，覆盖数字、逻辑、文字、记忆、反应、棋类、卡牌、街机、节奏、策略、经营、空间、聚会等类型，
全部**离线运行**，**不采集任何个人信息**，**没有广告、没有内购**。

一款用 ArkTS / ArkUI 从零写出的应用。第一次把「想法 → 代码 → 装进自己手机」这条路完整走完
（上架应用市场卡在版号——个人开发者拿不到游戏版号，所以这个项目目前只走邀请测试和指定设备安装）。

## 特性

| | |
|---|---|
| 🎮 **435 款游戏** | 数字 / 逻辑 / 文字 / 记忆 / 反应 / 棋类 / 卡牌 / 街机 / 策略 / 经营 / 空间 / 聚会，一局一个 |
| 📴 **完全离线** | 435 款游戏都不用联网也能玩。网络权限只用于两件事：同一 Wi-Fi 下的局域网对战，与华为游戏服务的账号校验 |
| 🛰️ **局域网对战** | 同一 Wi-Fi 直接建房/加入，无服务器、不上传数据；已接入 **55 款**（棋类/牌类/骰子/竞速；完整名单见 `LanLobby.LAN_GAMES` 白名单；2026-12-19 新增 #435 约特棋，房主执紫先手/加入方执琥珀后手，协议 `m<kind>,<from>,<to>,<bonus>`，含暂停/投票重开/快捷喊话/观战/复盘） |
| 🌍 **18 种语言** | 简繁中文、英、日、韩、法、德、俄、西、葡、意、阿拉伯、土耳其、越南、印尼、印地、荷兰、波兰 |
| 🎨 **皮肤系统** | 经典 / 木质 / 纸张 / 霓虹 / 像素 / 护眼，全局与小游戏棋盘一起换，持久化 |
| 🤖 **AI 与提示** | 棋类分级 AI、提示与「为什么这一步」、找游戏对话（端侧规则优先，云端为可选增强） |
| 🔒 **零采集** | 不收集、不上传任何信息；游戏记录只存在你自己的手机上 |
| 🌗 **深色模式** | 跟随系统 / 手动切换，运行时切换不重启 |
| 🏆 **成长系统** | 经验值、等级、连续天数、**100** 个成就徽章、435 款通关进度 |
| 🧠 **AI 会解释** | 象棋/中象/将棋/军棋每步给出「为什么」（吃子、将军、升变、同归等），可复算 |
| 📊 **统计** | 每款游戏的游玩次数、最佳成绩、完成度 |

## 技术栈

- **HarmonyOS Next**（minAPIVersion `60000020` / API 20，即鸿蒙 6.0 及以上）
- **ArkTS + ArkUI**（Stage 模型，声明式 UI）
- **纯原生**，无第三方 UI 框架
- **Game Service Kit**（华为游戏服务：初始化 + 防沉迷合规）

## 项目结构

```
entry/src/main/ets/
├── entryability/      应用入口（含游戏服务初始化）
├── core/              核心层
│   ├── GameRegistry   435 款游戏的元数据注册表
│   ├── ProgressStore  进度/统计/73 个成就
│   ├── I18n           18 语言字典 + 系统语言检测
│   ├── Skin           皮肤系统
│   ├── LanMatch       局域网对局协议
│   ├── AppClock       全局前台时钟（切后台暂停计时）
│   └── About          版本信息
├── games/             394 个游戏实现，一款一个文件
├── components/        通用 UI 组件（卡片、格子、进度条…）
└── pages/             页面（首页 / 统计 / 设置 / 游戏宿主 / 联机大厅）
```

> 每款游戏独立文件 ⇒ 编译期就能做静态类型检查、单文件定位问题、按需增删。
> 入口统一由 `GameHost.ets` 分发（394 个静态 import，无动态加载）。

## 构建

```bash
# 需要 DevEco Studio + HarmonyOS SDK
cd "One More"
bash build.sh assembleHap     # 快速构建
powershell -ExecutionPolicy Bypass -File build-win.ps1   # Windows 构建（本项目常用）
```

**签名配置**：`build-profile.json5` 里需要指向你自己的 `.p12 / .p7b / .cer`。
本仓库**不包含任何签名证书**（见 `.gitignore`）。

## 验收与证据

- 2.1.0 验收汇总：[docs/2.1.0-最终验收-20261209.md](docs/2.1.0-最终验收-20261209.md)

> **回滚公告（2026-12-17，§1061）**：#425「关盒对决」与既有 #410「关盒」（shutbox）重复，已完整撤销（当时回到 424 款 / RC472）；**RC473–RC475 作废**。其后第 1417 轮新增 **#426 凯尔斯保龄球**、第 1422 轮新增 **#427 手指游戏 Chopsticks**（RC476→…→RC484，现 **435 款**，最新包 **RC486**；#426 已在 RC479 真机复验通过；#427 在 RC481 真机上 `CHOPSTEST t1..t8 PASS`、zh hard + normal 整局通过、en/de 与浅色/深色截图复验（`Computer` 单行、`⇄`/`→` 字形、规则完整；共 11 张截图），详见验收报告 §1066–§1073；easy 档整局（提示 3→2）、再来一局、重开已在 RC481 真机通过（RC481 截图共 16 张），详见 §1074；返回列表/下一款 按钮点击仍未验（§1075 设备启动受阻；新游戏 TG 调用点专项审计 Kayles 19/19、Chopsticks 22/22 干净）；全库多语言盘点（§1076）：HowTo 全部 ≥12（规定 12 语完整 403/426）、GAME_NAME 满 15 语 423/426、GAME_TAGLINE 满 15 语 288/426、全项达标 286/426、enName/enTagline 0 缺；RC482 补齐全部缺口（206 条标语 + 4 名称槽 + 34 HowTo 语言槽，§1077），全库多语言覆盖 434/434 达标；RC482 真机验证通过：10 个补译语种多语言抽检 18/18 PASS + #427「返回列表」「下一款」按钮点击通过（§1078，18 张 RC482 截图））。；第 1431 轮新增 **#428 连三成线 Treblecross**（RC483，数学·组合博弈：12 格轮流落 X，先连成横向 XXX 胜；精确 W/L/D 逆推；RC483 已构建成功，真机验证待补，详见 §1079）；**#428 真机验证（RC483/RC484，§1080）**：`TREBLETEST self=PASS t1..t8`（zh/en/de）、zh hard 6 手 AI 胜（`solved=false score=20`，提示/用尽）、zh easy 5 手玩家胜（`solved=true score=100`）、en 浅色 / de 深色实拍；RC484 修复两处视觉缺陷（en/de 规则页脚被 `maxLines(10)` 截断 → 22 行；空格子不明显 → 44 高紫描边格 + 13fp ink 数字）并真机复验 4/4 PASS；§1081 再补验 zh normal 整局、再来一局/重开/下一款/返回列表、提示「立即胜 / 必胜 / 必败」三类文案全部通过（RC483+RC484 共 24 张 Treblecross 截图）；**第 1436 轮新增 #429 格伦迪分堆 Grundy's Game**（数学·组合博弈；RC485 构建并真机功能通过，但自测 t7 断言与 17 语 HowTo 一处「开局 9 拆都=3」表述有误 → RC486 修正为 8 个=3、20→2+18=4；RC486 真机 `GRUNDYTEST t1..t8 PASS`、zh hard/normal/easy 整局、提示必败/必胜留 0/用尽、en 浅色 + de 深色全部通过，§1084；现 **435 款**，最新包 **RC525**，118,213,540 B / SHA-256 `B2139A424BD5C9C6B393E823436CC82C190A06BB8B174D90A70A9BAEE25CE46F`）；**第 1437 轮新增 #430 猪骰子 Pig**（经典单骰 push-your-luck 竞速 100 分；RC487→RC488→RC489：RC487 真机发现自测 t6 骰序列少写一个 6 与 en/de 分数卡折行、intro 截断、长页脚被裁 → RC488 修 t6、精简并重译 intro/footer、改布局 → 仍余分数卡折行 → RC489 改分数卡字号 sm；RC489 真机 `PIGTEST t1..t8 PASS`、zh hard/normal/easy 整局与两条提示、en 浅色 + de 深色全部通过，`SUMMARY {"zh_hard":true,"zh_normal":true,"zh_easy":true,"en_light":true,"de_dark":true}`，§1085；现 **435 款**，最新包 **RC525**，118,213,540 B / SHA-256 `B2139A424BD5C9C6B393E823436CC82C190A06BB8B174D90A70A9BAEE25CE46F`）；**RC490 文案准确性修订（§1086）**：更正期望值表述——每次掷骰期望点数增益为 (2+3+4+5+6)/6 = 3.33 分（掷出 1 时该次增益 0，未计爆骰回合损失；不爆骰时 2–6 条件均值为 4 分）；en/de 规则叙述与按钮统一（en Roll/Cash out；de Würfeln/Kasse）；其余 14 语重译 hintRoll/footer/H3 纠正期望值表述；RC490 真机 `PIGTEST t1..t8 PASS`、三档整局、新 hintRoll 逐字验证、en 浅色 + de 深色目视通过；现最新包 **RC490**，115,980,313 B / SHA-256 `F2DF28DDCC376A3DAF0B314EB3CDA09C9C81A7F7B664ECDD1C09BDEC86599B41`；**RC490 交互补验（§1087，无源码改动）**：真机验证 easy 提示 3→2→1→0 后第 4 次显示「提示次数用完了，靠你自己啦！」且不再扣次数；掷骰后「重开」重置（新 `PIG_START diff=0 hints=3 p=0 a=0`）；normal 整局后「再来一局」重置（新 `PIG_START diff=1 hints=2 p=0 a=0`）；第 2 局后「下一款」→ 排序可视化；第 3 局后「返回列表」→ 首页（LV 9）；NAV 4/4 PASS；新增 rc490 截图 8 张（RC490 共 16 张，Pig 累计 40 张）；**折叠屏展开内屏验证（RC490，§1088，无源码改动）**：在 `onemore_fold`（PHEMU-FD01，展开内屏 2224×2496）实拍 #430 猪骰子、#429 格伦迪分堆、#428 连三成线 zh 浅色初始界面，布局完整无截断（`PIGTEST/GRUNDYTEST/TREBLETEST PASS t1..t8`），3 张 fold 截图入 verify 目录；折叠单屏外屏态（1080×2504）、fold 上游戏中/浮层/en-de 深色、其余历史游戏未全量复测；**第 1442 轮新增 #431 五子夹吃 Pente**（BOARD 41、435 款、`.ets` 501、256 图标 65）：9×9 快棋，玩家黑先手 vs 电脑白；横/竖/斜 ≥5 连或夹吃满 5 对（10 颗）即胜，满盘无人达成就和棋；恰好两子夹吃、可多方向/同线双对；三档 AI 简单 1 层自利（提示 3）、普通 2 层 α-β（提示 2）、困难 4 层 α-β+棋型/夹吃评估（提示 1），只读公开棋盘；提示按 必胜→双杀→挡威胁/无解→夹吃→进攻 给建议。四轮构建：RC491 `BUILD SUCCESSFUL in 23 min 14 s 485 ms`（115…→116,248,960 B）真机发现自测 t4 夹具错（满盘夹具落子夹吃后不再满盘）；RC492 修夹具后 `t1..t8 PASS`，但首场景 hard 暴露自测 THREAD_BLOCK_6S（~6s UI 阻塞，多次 4 层搜索）；RC493 加立即取胜快速返回/跳过无效双杀扫描/t8 改正常档 + `ms=` 埋点 → 自测 ~0.9–1.5s、全项 PASS，但目视发现 en 标题折行/de 标题被挤消失/深色棋子黑白语义颠倒；RC494 标题行重排 + 棋子改主题无关 Circle（黑=深圆浅描边、白=近白圆灰描边）+ en/de 缩短文案 → `BUILD SUCCESSFUL in 24 min 8 s 614 ms`，真机 `PENTETEST PASS t1..t8`、`SUMMARY {"hard":true,"normal":true,"easy":true,"en_light":true,"de_dark":true}`、en 288,212 B / de 333,087 B，目视标题/统计/黑白棋子/浮层全部正常；§1090；**RC495→RC499 多语言质量修复（§1092）**：清零第 48 道门禁遗留 53 行（ko 11：2 漏译补全 + 9 人名韩语化；ru 14/ar 12/hi 3/ko 1/ja 12 全部人工本地化，其中 ja Pig 引导原为印地语、ja「收手」=Cash out），另修 zh-Hant「收手」+ 8 处 GAME_NAME 顶栏英文（n_queens ar、curb_kiss/tidal_four ru·hi、nine_morris/face_name/stop_signal hi）+ 日语视觉：Pig 按钮截断（掷骰子→振る）与页脚裁切（ja footer 301→207 字）、黑杰克 ja Hit/Stand→ヒット/スタンド、5 条提示理由缩短并纠「もう21歳」→「21点」；RC499 真机抽查全过并目视（pig_ja、blackjack_ja；`langfix_*_rc499` 截图）；第 48 道门禁 `I18NLANG … hanLegacy=0 scriptLegacy=0`；最新包 **RC499**，116,252,193 B / SHA-256 `EC2BDF61181EE9944676190796D803E06BC2E604F458FC6E8A8955AE140EAEB7`；**其后（§1093–§1096）**：RC500 + 门禁 48 v2 堵短词英文回显并修 12 处短词/误译（`I18NLANG … latinLegacy=12 latinAllow=12`）；折叠内屏验证 RC500（Pente zh 初局/提示/落子+AI、en 深色、Pig ja、黑杰克 ja）并揪出 Pig ja 分数卡中文 `你 0 分`/`電腦 0 分`/`本回合得分 0` 等 10 处漏译/不一致，RC501 修复后复测 `あなた 0 分 / CPU 0 分 / ラウンド得点 0` PASS（§1094）；**新游戏 #432 吸格棋 Ataxx（RC502→RC506，§1095）**：7×7 克隆/跳跃+落点八邻翻转、三档 α-β AI（1/2/3 层）、五类提示讲解、20 键×16 语 + 17 语 HowTo、`ATAXXTEST t1..t8`；**图标用豆包 CLI 生图**（1536×1536 2,599,911 B→256×256 RGBA 93,631 B，源图 `C:\biliup\onemore\assets\icons_src\gico_ataxx_doubao_1536.png`）；RC502 首编因 t4 布尔与 t6 Hint 变量重名 14 错失败（旧拷贝已删），RC503/RC505 过程包，修 t8 夹具与英文 intro 截断（maxLines 6→9、16 语 intro/6 语页脚精简），RC506 换豆包图标后 `BUILD SUCCESSFUL in 3 min 47 s 16 ms`，真机五场景全 PASS（zh 自测 PASS ms=816/820，55 手终局 24:25；en 深色；de 浅色；easy AI 24ms；hard 首手 276ms）；**折叠内屏验证（§1096）**：onemore_fold 2224×2496 上 zh 初局/提示/落子+AI、en 深色、de 浅色三语 `ATAXXTEST self=PASS t1..t8`（ms 781/583/615）布局完整（棋盘手机尺寸居中，宽屏放大记后续打磨）；435 款、`.ets` 502、图标 431；最新包 **RC506**，116,621,638 B / SHA-256 `C506C0A20BD7B80262923A866D434ED5B4E9D04E545A817555BD1C4384B656E7`

## 一些数字（2.1.0 / RC525）

| | |
|---|---|
| 游戏款数 | **435** |
| 成就 | **100** |
| 支持语言 | **18** |
| 界面文案语种 | **5324 条全 ≥16 语** |
| 规则页语种 | **每款 ≥12 语**（435/435） |
| 局域网棋类 | **55** 款 |
| 文本门禁 | **49/49**（`tools/check_all.py`；含第 44 道「游戏查重」`check_game_dupes.py`、第 45 道「占位符一致」`check_i18n_placeholders.py`（占位符集 + 每键 ≥17 语）、第 46 道「多语言覆盖」`check_i18n_coverage.py`（HowTo 规定 12 语每语 ≥3 段非空 + GAME_NAME/GAME_TAGLINE extra15 全齐非空 + enName/enTagline 非空；`--selftest` 13 例）、第 47 道「多语言表归属」`check_i18n_orphans.py`（GAME_NAME/GAME_TAGLINE 反向检查：不得有未豁免孤立行、每款须有行；历史豁免 life/sieve；`--selftest` 8 例）、第 48 道「译文语种卫生」`check_i18n_language_hygiene.py`（非 ja/zh 列禁汉字/假名；ru/ar/hi/ko/ja 值中凡含拉丁字母须有本土文字（v2 任意长度，短词也查；12 项合理缩写入 `LATIN_ALLOW`）；历史豁免已于 RC495–RC499 清零；过期豁免检测保留；`--selftest` 22 例）、第 49 道「名称标语语种」`check_i18n_titles_hygiene.py`（GAME_NAME/GAME_TAGLINE 逐行 JSON：非 ja/zh 禁汉字/假名；ru/ar/hi/ko/ja 禁纯拉丁（任意长度）；9 个专名白名单（Y / Go-No-Go / N-back）；过期豁免与空行检测；`--selftest` 20 例）；§1062/§1068/§1069/§1082/§1083/§1089/§1091/§1097） |
| ArkTS 源码 | **506 个 `.ets` 文件** |
| 源码体积 | ≈ 16.7 MB |
| 调试安装包 | ≈ 112.7 MiB（RC525：118,213,540 B）|
| 第三方运行时依赖 | 1（Game Service Kit，仅用于账号校验/防沉迷合规） |
| 广告 / 内购 / 用户追踪 | 0 |

## 邀请测试

- 测试期至 **2027-03-03**
- 邀请码：**AXPTF9ogTrD**（AppGallery 邀请测试页自助加入）
- 反馈邮箱：`shihai0912@qq.com`

## 关于数量

不是凑数 —— 每一款都是真的能玩、有明确规则、有胜负判定的游戏。
从经典的数独、扫雷、五子棋，到自制的路径合并、特征矩阵记忆、齿轮传动方向、
九宫嵌套的终极井字棋、放墙绕路的步步设墙、选子给对手的四性棋……

**每款游戏都写了独立的规则、生成器、校验逻辑和本地化。**

## 许可

代码以 **MIT License** 开源（见 [LICENSE](LICENSE)）。
游戏名称与图标版权归作者所有。

## 作者

**Andrew Oscar（王子乐）** — 南方科技大学 2026 级

- 这个项目：从 0 到一个能装进手机的正式签名包，一个人 + 一个 AI 搭档（拾海）
- 其他：Kaggle / 数据竞赛 / 鸿蒙应用开发

---

<p align="center">
  <i>「点开就玩。」</i>
</p>


> **RC513 折叠内屏实测（§1100）**：onemore_fold 内屏 2224×2496 上三语通过——zh（`GOBBLETTEST self=PASS t1..t8 ms=547`；首次引导条下布局完整；提示 `提示：手牌→B2——从手牌落子，占据要点。` 2→1；放大子 B2→移子 C3+AI 应手，统计变 `你 红 · 场上 1`/`电脑 蓝 · 场上 2`，截图 `fold_gobblet_zh_light_rc513.png` 517,772 B / `_hint` 453,769 / `_mid` 462,744 / `_move` 459,385）、en 深色（435ms；`fold_gobblet_en_dark_rc513.png` 436,734 B，已目视两胶囊单行、页脚完整；hint 406,610）、de 浅色（459ms；469,500 B；hint 443,778）；折叠驱动 `fold_gobblet.py` 用实测令牌间距推 scale=3.1389；边界：折叠宽屏下内容为居中窄列、空格棋盘浅色对比偏淡、仅测内屏展开态；测后 emu=0、onemore_fold/onemore7 配置 3072/2048、C 19.33GB / D 49.54GB 空闲；最终包仍 RC513；门禁 49/49 PASS。


> **RC515 局域网对战（§1101，LAN 53→54）**：#433 吞噬井字棋接入 `LanMatch`——房主执红先手 / 加入方执蓝后手，协议 `m<from>,<size>,<to>`；单机仍人机 AI+提示，LAN 下按本地颜色交互（`canAct` = myTurn+paused 守卫）、重开走投票、快捷喊话/暂停/观战/复盘复用通用层；新增 9 个 LAN 文案键（keys 5892 / placeholderKeys 1638），`LanLobby.LAN_GAMES` 加入 `gobblet`。**RC514（过程包，32m45s，117,102,831 B / SHA FC74DB69…0F11）** 单机五场景 PASS + 真实 LAN 端到端 PASS，但 LAN 截图抓出底部喊话条压住规则页脚；**RC515 修复**：LAN 隐藏长页脚（规则看顶栏 `?`）+ LAN 跳过本地自测。**RC515 最终**：`BUILD SUCCESSFUL in 10 min 21 s 746 ms`（0 错误）→ **117,102,056 B（≈111.7 MiB）/ SHA-256 `3809B17BD763FB69CC4B7B8DF1C8CF8CF87B31F387827C7548ECB93A7229F19B` / mtime 20:54:58**。真机 onemore7：单机五场景全 PASS（zh ms=490/403、en 390、de 287、easy 382、hard 335；`GOBBLETLANTEST self=PASS placed=true rejected=true guestPlaced=true guestTurn=true`）；**真实 LAN**：设置→局域网对战→选吞噬井字棋→开房（`LANMATCH begin host=true game=gobblet`）→`hdc fport tcp:41235`→PC peer hello→ack+diff→快捷喊话「好棋」→局内重开投票 restartReq/restart→七手双向对局（红小 B2、蓝中盖 B2、红大盖 B2、蓝小 A1、红大 B2→C3 翻开红小、蓝中 B2→A2、红中盖 A1 斜线三连胜）→`GOBBLET_END solved=true score=100 diff=1 moves=7 p=3 a=1 winner=player hintsUsed=0 reason=line lan=1`；4 张 LAN 截图 `gobblet_lan_*_rc515*.png`（初始 232,647 / cover 243,726 / mid 258,990 / win 260,834），初始与中局已目视无遮挡；单机 9 张 rc515 截图。测后删除旧 RC513/RC514，只留 RC515 + 2 md；emu=0、onemore7/fold 配置 3072/2048、C 19.30GB / D 49.54GB；门禁 49/49 PASS；提交并推私密备份分支。边界：guest 为 PC 协议端（非第二台真机）、guest 真机界面未实拍；观战/暂停/道具/让先未逐项在 Gobblet 实测；LAN 仅 zh normal 房主视角；旧 HAP 无远端二进制备份；长期目标其余项继续。


> **RC517 新游戏 #434 吹牛骰 Liar's Dice（§1102，435 款，CLASSIC 59）**：经典骰子诈唬叫牌，两人你 vs 电脑各 5 颗骰子；每轮各自掷骰藏起（只看得到自己的点数；1 不万能）；轮到你叫「至少 q 个 f 点」或「开牌」质疑上一口；新叫须严格更大（数量更多，或同数量点数更大）；开牌亮出全部骰子：全场该点数 ≥ q 则叫牌成立、挑战者输 1 颗，否则叫牌者输 1 颗；首轮你先叫，之后每轮由上一轮输家先叫（本作规则）；输光骰子者败，无和棋。三档 AI（简单/普通/困难）只读自己骰子、双方颗数与公开叫牌（绝不偷看玩家骰子）：质疑阈值约 25%/38%/50%，加叫按概率（困难优先≥55% 中数量最大施压）；提示用二项尾概率（`P(Binom(对手颗数,1/6) ≥ q-自己该点数颗数)`）建议开牌/加叫并同步步进器，次数 3/2/1。新增 `GLiarsDice.ets`（732 行）+ DICT 26 键×16 语+zh-Hant（keys 5918 / placeholderKeys 1647 / mismatches 0）+ HowTo 17 语×3 段 + GAME_NAME 16/GAME_TAGLINE 17；豆包 CLI 图标 1536×1536 3,329,981 B（皮革骰盅倾出象牙骰子/紫绒桌/金光）→ 256×256 RGBA 122,971 B `gico_liars_dice.png`（源图存 `C:\biliup\onemore\assets\icons_src\gico_liars_dice_doubao_1536.png`）；计数 432→**435 款**、CLASSIC 58→**59**、`.ets` 503→**504**、图标 432→**435**（256×256 67→**68**）、LAN 54 不变。**构建**：RC516 首编 21:43:53→22:17:47 `BUILD FAILED in 33 min 48 s 756 ms`（5 错：ArkTS 控制流收窄误报 `this.revealed === true`/`this.over === true` 4 处+汇总；wrapper exit1 复制旧 RC515 成假 rc516 已立即删除）；加 `overNow()/revealedNow()` 后重编 **RC516 过程包** 22:18:12→22:45:24 `BUILD SUCCESSFUL in 27 min 8 s 231 ms`（117,477,842 B / SHA `E2148C91…1A28`），真机抓出 LIARTEST t1/t3/t5 夹具错（引擎正确）、testing 日志污染、de「开牌」`Anzweifeln` 截断为 `Anzweif…`、de 页脚被 maxLines(6) 裁尾、目标行 maxLines(2) 风险 → 不作最终。**RC517 修复**：夹具改正（t1 `ldHigher(2,5,1,6)=true`、canStep/canChallenge 去 testing 限制、t5e 叫 5 个 1 才测输光）、testing 时静默 LIAR_CHALLENGE/END/HINT、页脚 maxLines8、目标 maxLines3、DICT de 开牌→`Zweifeln`、揭示后主按钮「下一轮」→既有短键「继续」。**RC517 最终**：`run_build517.cmd` 22:57:34→23:21:39 **`BUILD SUCCESSFUL in 23 min 56 s 860 ms`**（CompileArkTS 23m16s556、PackageHap 4s577、PackingCheck 76ms、SignHap 8s998；0 错误；wrapper exit0 复制 1 文件；emulator 运行中编译成功）→ **`release/onemore-2.1.0-rc517-debug-signed.hap` 117,477,670 B（≈112.0 MiB）/ SHA-256 `B20B61647C3E5F8324839A6050345038305C6AE9D0D8673F41EFF894670B4B20` / mtime 23:21:39**。**真机 RC517（onemore7，安装一次成功）5/5 PASS**：每场景 `LIARTEST PASS t1..t8`（ms=57/41/30/40/34；sim `A|9|0|1`/`P|7|3|0`/`P|5|5|0`）。zh normal 完整 8 轮对局：提示 2→1→0→用尽（`提示：先叫 3 个 ⚂——你手里有 3 颗…`/`提示次数用完了，靠你自己啦！`）；8 次开牌，含 AI 加叫/玩家开牌、AI 质疑玩家/玩家叫牌成立 AI 输、第 8 轮输家先行；终局 `LIAR_END solved=false score=20 diff=1 rounds=8 p=0 a=2 winner=ai hintsUsed=2 reason=liar`；截图 `liars_zh_light_normal_init_rc517.png` 294,699 / `_hint` 309,628 / `_reveal` 296,825（已目视：开牌揭晓、双方骰面全亮、`3 个 ⚂`、全场 3 个 ⚂ 叫 3 个→叫牌成立电脑输 1 颗、`继续` 可用/开牌·提示置灰/重开可用、页脚全）/ `_end` 282,227（已目视：浮层 20 本局/20 最佳/下一款/再来一局/返回列表 + 你 0 颗/电脑 2 颗/本局结束）。en 深色：init 289,200 / hint 308,263 / after 272,544（已目视：Your turn/Hint 1-2/当前叫牌 `2 × ⚄`/`Computer bid 2 ⚄s.`/Bid·Call·Hint·Restart 全/页脚全/暗色对比好）；提示 `Tip: start by bidding 2 ⚂s — you have 2 in hand…`；叫牌 q=2 f=3 → AI q=2 f=5。de 浅色：init 346,273（**已目视**：目标 3 行完整、`Bieten/Zweifeln/Hinweis/Neustart` 全完整、页脚到 `verliert.` 完整）；提示 `Tipp: Biete zuerst 2 ⚄er — du hast 2 auf der Hand…`；叫牌 q=2 f=5 → AI 加叫 3 个 ⚀ → `Computer hat 3 ⚀ genannt.`（hint 361,152 / after 323,282）。easy：提示 3/3→2/3、叫 2 个 ⚀ → AI 质疑 → actual=2 叫牌成立 AI 输 1 颗（init 283,974 / hint 296,532 / after 283,737）。hard：提示 1/1→0/1、叫 2 个 ⚄ → AI diff=2 加叫 3 个 ⚃（init 282,439 / hint 297,275 / after 269,118）。共 16 张 rc517 截图。**清理/环境**：删除旧 RC515 与 RC516 过程包；`release` 仅 RC517 + 2 md；emu=0；onemore7/fold 配置 3072/2048；**C 19.09GB / D 49.53GB** 空闲、内存 ~2.5GB；门禁 **49/49 PASS**；提交并 fast-forward 推私密备份分支。边界：#434 未接 LAN（仍 54 款）、未做折叠实测；真机 zh 整局为 AI 胜（玩家胜浮层未实拍，由 t5/t8 模拟覆盖），en/de/easy/hard 仅首局+提示+一次叫牌+AI 应手；de 未在真机走到开牌揭晓（`继续` 各语未逐语截图）；AI 为概率启发式非已解博弈；en 提示文案 `Tip:`/`Hint:` 混用（非功能）；其余 13 语仅静态门禁未逐语真机；旧 HAP 无远端二进制备份；长期目标其余项继续。


> **RC519 新游戏 #435 约特棋 Yoté（§1103，435 款，BOARD 44）**：西非传统 5×6 跳吃策略棋（Wikipedia「Yoté」核对）。双方各 12 颗棋子全在手中、开局空盘；你执紫先手，电脑执琥珀后手；每回合三选一：从手牌落一颗到任意空格 / 己子走到上下左右相邻空格 / 跳过上下左右相邻的一颗敌子到正后方空格，吃掉它，并**必须**再从对手盘面（不含刚吃掉的）移除一颗自选棋子（若还有）。吃子非强制、单跳、无额外回合（本作口径；可选多跳/额外回合不采用）；吃光对手全部 12 颗（手牌+盘面）者胜；双方存活总数都 ≤3 或同一局面（棋盘+手牌+行棋方）第三次出现 → 和棋；轮到无合法行动者负。计分胜 100 / 和 40 / 负 20。三档 AI `ytChooseMove(board,hands,side,diff,seed,info)` 纯函数、只读公开棋盘与手牌、确定：简单（提示 3）1 层贪心+30% 种子随机；普通（提示 2）2 层 α-β；困难（提示 1）3 层 α-β+吃子优先排序；评估=总数差×120+盘面差×30+跳吃威胁差×60+中心分差×2；开局自测节点 nrm=255 / hard=4137；真机首应 normal 402 节点 33ms、hard 5980 节点 393ms、easy 29 节点 5ms。提示用 2 层 α-β 高亮起点(sky)/落点(emerald)/奖励目标(rose) 与三态文案，次数 3/2/1。新增 `GYote.ets`（830 行）+ DICT 实增 23 行（`三次重复局面，和棋。` 复用既有；keys 5941 / placeholderKeys 1649 / mismatches 0）+ HowTo 17 语×3 段 + GAME_NAME 16（与 DICT 名称行统一：名 Yoté / ja ヨテ / ko 요테 / ru Йоте / ar يوتيه / hi योते / zh 约特棋）+ GAME_TAGLINE 17 + 豆包 CLI 图标（1536×1536 3,563,024 B 靛蓝织纹底赤陶 5×6 棋盘+紫/琥珀圆棋+金色跳弧 → 256×256 RGBA 147,306 B `gico_yote.png`；源图存 `C:\biliup\onemore\assets\icons_src\gico_yote_doubao_1536.png`）；计数 433→**435 款**、BOARD 43→**44**、`.ets` 504→**505**、图标 433→**435**（192×192 365 + 256×256 **69**）、LAN 54 不变、成就 100。**构建**：RC518 `run_build518.cmd` 23:36:54→00:09:20 `BUILD SUCCESSFUL in 32 min 22 s 215 ms`（0 错误；117,896,888 B / SHA `18B90AA8…0958`），真机 `YOTETEST FAIL t1/t4/t5` 均为自测夹具/期望笔误（t1 跳格坐标与中心分 11；t4a 把奖励候选当被跳过格排除；t5d h=[2,1] 使双方≤3 本就该和）——引擎/UI 正确，RC518 过程包不作最终（已删）；同包上跑通 zh normal 完整 48 步和棋（AI 4 次跳吃全部带奖励移除）、easy 玩家跳吃+奖励移除实测与截图、de 排版目视。**RC519 修复仅自测**：t1 改 `ytJumpOver(12,14)===13`、中心分 14/15=11；t4a 改同参同果+独立两敌子夹具 b4[20]/b4[21] 互斥选择；t5d h=[3,1]；00:26:29→00:53:37 **`BUILD SUCCESSFUL in 26 min 58 s 677 ms`**（CompileArkTS 26m6s088、PackageHap 4s467、PackingCheck 117ms、SignHap 8s638；0 错误；wrapper exit0 复制 1 文件；emulator 在线编译成功）→ **`release/onemore-2.1.0-rc519-debug-signed.hap` 117,896,708 B（≈112.4 MiB）/ SHA-256 `DE7FCBC80C3102398A1E0ED4DA9954146B0D6D51B7190B8C5BE5BAC89BC42330` / mtime 00:53:37**。**真机 RC519（onemore7，安装一次成功）`yote_play.py rc519 all` 6/6 PASS**：每场景 `YOTETEST PASS t1..t8`（ms=289/372/1237/432/667/427；nrm=255 hard=4137 score=90200）。zh 浅色 normal 完整 48 步：提示 `提示：把一枚棋子落在高亮格，占据要点。` 2/2→1/2；玩家 12 落子+12 走步；AI 4 次跳吃全部 `removed=2`（bonus 14/14/5/12，nodes 88/84/44/27，ms 6/13/9/2）；终局 `YOTE_END solved=false score=40 outcome=0 diff=1 moves=48 pTotal=4 aTotal=12 reason=repetition`；截图 init 289,663 / hint 293,852 / end 303,479（已目视：浮层 `约特棋 / 40 本局 / 40 最佳 / 下一款 / 再来一局 / 返回列表`，背后 `你：手 0 · 盘 4` / `电脑：手 0 · 盘 12`、盘面 4 紫 12 琥珀、消息「电脑移动了一枚棋子。 三次重复局面，和棋。」、页脚完整）。en 深色：init 311,651（**已目视**：目标 3 行完整、`You: hand 12 · board 0`/`AI: hand 12 · board 0` 单行、页脚 5 行完整、无截断）/ hint 310,811 / after 300,238；提示 `Tip: Place a piece on a highlighted cell to take a key spot.`；点 14 落子 → AI `diff=1 kind=place to=2 ms=33 nodes=402 score=-60`。de 浅色：init 373,595 / hint 367,746 / after 354,168；目标 3 行完整；`Du: Hand 12 · Brett 0` / `Computer: Hand 12 · Brett 0` 单行；提示 `Tipp: Setze einen Stein auf ein markiertes Feld, um einen wichtigen Punkt zu besetzen.`；点 14 落子 → AI `diff=1 kind=place to=2 ms=23 nodes=402 score=-60`；页脚 6 行到 `Zusatzzug.` 完整（已目视同译文 de hint 图）。easy：init 290,397 / hint 295,092 / after 287,443；提示 3/3→2/3；AI `diff=0 kind=place to=15 ms=5 nodes=29 score=0`。hard：init 288,509 / hint 294,243 / after 286,484；提示 1/1→0/1；AI `diff=2 kind=place to=2 ms=393 nodes=5980 score=-4`。easy bonus：`yote_zh_light_easy_bonus_rc519.png` 325,588（状态「选择移除的目标」、消息「跳吃成功！点选对手盘面上一颗棋子作为额外移除目标。」、可选敌子 rose 红框、提示置灰；已目视同代码截图）；点选奖励目标后 `YOTE_MOVE who=player kind=jump from=2 to=14 over=8 bonus=7 removed=2 pHand=8 aHand=6 pBoard=4 aBoard=2`（after 294,745）。共 17 张 rc519 截图。**清理/环境**：删旧 RC517（117,477,670 B）与 RC518（117,896,888 B）；`release` 仅 RC519 + 2 md；emu=0；onemore7/fold 配置 3072/2048；**C 19.18GB / D 49.53GB** 空闲、内存 ~2.1GB；门禁 **49/49 PASS**；提交并 fast-forward 推私密备份分支。边界：#435 未接 LAN（仍 54 款）、未做折叠实测；zh normal 整局为三次重复和棋（40 分；玩家胜/负浮层未在最终包真机拍到，由 t8 与 RC518 调试跑覆盖）；en/de/easy/hard 仅初局+提示+一次落子+一次 AI 应手；AI 为深度有限 α-β 启发式非已解博弈；初局消息与目标同句（未裁切，可后续精简）；顶栏难度字样仍显示「普通」但 `GameDiff.of('yote')` 与提示/AI 难度实测正确；其余 12 语仅静态门禁；旧 HAP 无远端二进制备份；长期目标其余项继续。


> **RC521 联机切片：#435 约特棋 Yoté 接入局域网（LAN 54→55，§1104，435 款）**：`LanLobby.LAN_GAMES` 追加 `yote`（并修正 gobblet 末项逗号）；房主执紫先手、加入方执琥珀后手；协议 **`m<kind>,<from>,<to>,<bonus>`**（kind 0 落子 from=-1 / kind 1 走步 / kind 2 跳吃 over=(from+to)/2；bonus=额外移除敌子或 -1）；**奖励移除在本地 bonus 阶段点选完成后才发完整动作**，对端用同一 `ytApply` 确定性演化；`applyRemote` 实时校验行动方颜色与 `ytFullMoves` 完整合法性（拒绝记 `YOTE_LAN_REJECT`）；观战 `applySync` 只校验合法性顺序回放；暂停/投票重开/表情快捷喊话/观战/复盘由 `LanMatch+GameHost` 复用；`hint` 按本地执色 2 层搜索；胶囊/状态/结果/文案按本地视角（新键 `对手：手 {0} · 盘 {1}`、对手落子/移动/跳吃并额外移除/跳吃移除一颗/对手赢了…；`对手回合` 复用；6 键×16 语+zh-Hant；HowTo `'yote'` 4 段×17 语）；`YOTELANTEST` 双角色+拒绝己色/非法占位/非法奖励目标（bonus=被跳过格）+跳吃奖励协议自测。**构建**：RC520 首编 01:10:25→01:39:59 `BUILD FAILED in 29 min 21 s 410 ms`（`ERROR:9`：GYote 误写 7 处不存在的 `this.over` 应只用 `phase==='over'`；`LanLobby` gobblet 行逗号误加到注释末尾→`',' expected`；wrapper exit1 复制旧 RC519 为假 rc520=117,896,708 B@00:53:37 → **立即删除假包**）；修复后重编 01:40:18→01:50:55 `BUILD SUCCESSFUL in 10 min 33 s 328 ms`（CompileArkTS 10m10s575、PackageHap 2s476、PackingCheck 20ms、SignHap 5s584；0 错误；wrapper exit0 复制 1 文件）→ RC520 过程包 117,944,922 B / SHA `F20D659F…4C72`；真机 LAN 驱动第二轮 15/15（离线 t8 ms=286），但修正截图时机后从 `remote_jump_bonus` 截图发现**对端回包后状态行仍「对手回合」、提示按钮灰（慢到下次点击）**：`LanMatch.receive` 在 `onRemote()` 返回后才翻 `LanMatch.turn`，`applyRemote` 的首次 @State 渲染早于翻 turn。**RC521 修复**：GYote 加 `@State lanUiTick`（`statusText()` 读取），`applyRemote` 结束 `setTimeout(0)` 自增触发第二帧。RC521 02:05:19→03:06:16 **`BUILD SUCCESSFUL in 1 h 0 min 50 s 561 ms`**（CompileArkTS 1h0m16s597、PackageHap 2s776、PackingCheck 66ms、SignHap 5s817；0 错误；wrapper exit0 复制 1 文件；emulator 在线导致空闲内存 940MB/编译 1h，停 emulator 后秒出）→ **`release/onemore-2.1.0-rc521-debug-signed.hap` 117,943,749 B（≈112.5 MiB；较 RC520 −1,173 B；较 RC519 +47,041 B）/ SHA-256 `E9DE78760DDAF04E7F46591FF90D97D2D3109B08A7B03EDCB9E781F82C57B984` / mtime 03:06:16**。**真机 RC521（onemore7 重新 trim+boot，安装一次成功）`yote_lan_driver.py rc521` 单次 15/15 checks 全 true**：设置→局域网对战→约特棋→开房→fport+PC 协议客方 hello；LAN 页面 `暂停`、胶囊 `●你：手12·盘0`/`●对手：手12·盘0`、你的回合、提示2/2、提示/重开、页脚、好棋/承让/快点，无离线自测污染；点好棋→客方 `EMOTE received: 好棋`；H1 主 place14 → 客 place8：你11/1 对手11/1 你的回合；H2 主 jump 14 over8→2 bonus=-1（无第二目标直接完成）→ 客 place15：你11/1 对手10/1；H3 主 place14 → 客 place20：你10/2 对手9/2；H4 主 jump 14 over15→16 进入 bonus：状态 `选择移除的目标`、消息「跳吃成功！点选对手盘面上一颗棋子作为额外移除目标。」、你10/2 对手9/1、琥珀20 rose 红框、提示禁用、重开可用（bonus 截图 330,325）；点20 → `YOTE_LAN_LOCAL kind=2 from=14 to=16 bonus=20 moves=7`，客 SEQ4 收完整 `m2,14,16,20` 回 place27 → 你10/2 对手8/1 **你的回合**；H5 主 place28 → 客 place10：你9/3 对手7/2 你的回合；H6 主 place26 → 客 SEQ6 回 `m2,10,22,2`（跳10过16→22 + 奖励移除紫2）：房主 `YOTE_LAN_REMOTE kind=jump from=10 to=22 bonus=2 mover=guest moves=12`、`YOTE_MOVE who=remote kind=jump over=16 bonus=2 removed=2 pHand=8 aHand=7 pBoard=2 aBoard=2`、你8/2 对手7/2 **你的回合**、消息「对手跳吃，并额外移除你的一颗棋子。」（`yote_lan_remote_jump_bonus_rc521.png` 315,742 **已目视**：状态/胶囊/盘面/消息/页脚/快捷喊话全正确）；点重开→客 `RESTART_REQ received; agreeing`+`SENT restart`→房主重置你12/0 对手12/0、`YOTE_START lan=1` 计数 1→2（after_restart 305,668）；重开后 H7 主 place14→客 place8→你11/1 对手11/1（post_restart_sync 301,010）；收尾离线：`YOTELANTEST self=PASS hostPlaced=true rejectColor=true rejectIllegal=true jumpBonus=true rejectBonus=true guestPlaced=true guestRole=true guestTurn=true`、`YOTETEST PASS t1..t8 ms=250 nrm=255 hard=4137 score=90200`。另离线 `yote_play.py rc521 hard` 回归：selftest PASS ms=307；提示1/1→0/1；落14→AI `diff=2 kind=place to=2 ms=225 nodes=5980 score=-4`；你11/1（init 288,761 / hint 294,502 / after 286,734）。共 10 张 rc521 截图。**清理/环境**：删旧 RC519（117,896,708 B）与 RC520（117,944,922 B）；release 仅 RC521 + 2 md；emu=0；onemore7/fold 3072/2048；**C 19.14GB / D 49.52GB** 空闲、内存 ~2.5GB；门禁 **49/49 PASS**（LANWIRE PASS 55 款；LANLINK/LANSELFTEST 30/LANGUARD/LANCHECK PASS；HOWTOSTR games=434 arrays_over5=0；I18NPH keys=5947 placeholderKeys=1650 mismatches=0）；提交并推私密备份分支。边界：LAN 真机为手机房主+PC 协议客方（非双机 App 内加入方 UI 全流程；客方角色/胶囊由 YOTELANTEST guestRole/guestTurn/pillLocalHand 与协议覆盖）；未把联机局打到终局（LAN 终局本地视角计分/`YOTE_END lan=1` 仅代码审查+离线 t8 覆盖，未真机日志实证）；观战/复盘、暂停/继续、悔棋/道具未在 Yoté 逐一真机实测（全局复用；表情/投票重开已实测；replayText 原始协议串）；联机提示未在真机 LAN 点击（按本地执色逻辑经代码/离线覆盖）；RC521 离线只回归 hard+selftest（三语/深色/整局沿用 RC519 未变）；旧 HAP 无远端二进制备份；长期目标其余项继续。


> **RC522 折叠适配切片：#434 吹牛骰 / #435 约特棋（§1105，435 款，仅 UI 根容器）**：RC521 在 `onemore_fold` 展开内屏（2224×2496）实拍暴露两款根 Column `.width('100%')` 被拉满——游戏区文字宽 2000px≈667vp，而棋盘格仍固定 144px、骰子固定小尺寸，左右松散失衡。修复：两文件 `build()` 外包 Outer `Column().width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)`；原内容 Column 加 `.constraintSize({ maxWidth: 420 })`（沿用 GFlappy 宽屏限宽经验）。手机/外屏 360vp 横向不变，折叠内屏 741vp 内容限 420vp 居中+纵向平衡。`run_build522.cmd` 03:34:59→03:45:59 **`BUILD SUCCESSFUL in 10 min 53 s 601 ms`**（CompileArkTS 10m24s987、PackageHap 3s302、PackingCheck 29ms、SignHap 6s473；0 错误；wrapper exit0 复制 1 文件；构建前停 emulator，内存一度 ~274MB 仍 10m53 出包）→ **`release/onemore-2.1.0-rc522-debug-signed.hap` 117,950,809 B（≈112.5 MiB；较 RC521 +7,060 B；较 RC519 +54,101 B）/ SHA-256 `BE4D1BC875DF9AD13D5CE279359CEC75FA726BBA77FC12DDBD3BEA7B20440441` / mtime 03:45:59**；435 款/BOARD 44/CLASSIC 59/LAN 55/成就100/`.ets`505/图标434 不变。**onemore_fold（RC522，trim+boot boot=true，install -r 一次成功）实拍 18 张**：内屏 2224×2496——#434 zh 浅 init 386,386 / hint 398,571 / after 369,565（提示 2/2→1/2「先叫 2 个 ⚀——你手里有 2 颗…」`LIAR_HINT kind=open q=2 f=1 own=2 hintsLeft=1`；叫牌 `LIAR_BID who=player q=2 f=1 p=5 a=5`→`LIAR_AI diff=1 action=bid q=2 f=2 ms=1`；画面 2个⚀→2个⚁、居中协调无裁切），en 深 init 383,346、de 浅 init 452,895（目视完整）；#435 zh 浅 init 387,433 / hint 390,000 / after 382,444（提示 2/2→1/2「把一枚棋子落在高亮格，占据要点。」；落子→AI `YOTE_AI diff=1 kind=place from=-1 to=14 ms=17 nodes=328 score=-48 pHand=11 aHand=11 pBoard=1 aBoard=1`；你：手11·盘1 / 电脑：手11·盘1、你的回合、紫+琥珀各一子、消息与页脚完整），en 深 init 409,093、de 浅 init 477,036（目视完整）；**量化**：内屏游戏区文本宽 **2000→1213px（≈404.3vp，−39.4%），居中偏差 0.5px**，y 范围 548..2253 全在 2496 内。外屏（`emulator fold close`，1080×2504=360vp，手机式回归）——#434 zh init 322,078 / hint 336,735 / after 323,545（提示后叫牌 3 个→电脑挑战 `LIAR_AI action=challenge ms=0 bidQ=3 bidF=5`→`LIAR_CHALLENGE … actual=3 bidTrue=true loser=ai p=5 a=4 round=1`；开牌揭晓画面目视无裁切）、en 深 init 318,774；#435 zh init 321,540 / hint 324,911 / after 316,719（落子→AI `ms=12 nodes=328 score=-48`、你11/1 电脑11/1、你的回合、页脚完整）、de 浅 init 409,577（目视完整）；测试结尾 `open` 恢复。**清理/环境**：删旧 RC521；release 仅 RC522+2md；emu=0；onemore7/fold 配置未改；C 19.11GB / D 49.52GB 空闲、内存 ~3.0GB；门禁 **49/49 PASS**；提交并推私密备份分支。边界：折叠为 onemore_fold 模拟器（非实体折叠机）；验默认内屏 + close 外屏，未测半折叠/横屏；外屏 360vp 兼作手机回归（本轮未另启 onemore7）；en/de 只验初局、交互在 zh 浅；只适配 #434/#435，未逐款审计旧游戏；内屏顶栏/引导条仍为全局全宽 chrome；纵向居中使窄屏内容略向中部移动，外屏实拍无遮挡/裁切；规则/AI/i18n/LAN 未改、未重跑整局；旧 HAP 无远端二进制备份；长期目标其余项继续。


> **RC524 新游戏 #436 三合牌 Triad（§1106，435 款，LOGIC 55→56）**：原创单人属性卡牌解谜（经典 set-matching 思路的独立原创实现）。81 张互不相同的牌，四项属性各三选一——颜色（紫/橙/青）、形状（圆/三角/方）、数量（1/2/3）、大小（小/中/大）；任选三张，四项分别「全同或全异」即三合。12 张盘面：三合 +3 分并补牌；错选 −1 分（最低 0）并记录失误；盘面无三合而剩余牌仍有解时自动重排补牌；剩余全部牌再无任何三合即结束；全清 +10、全程零失误 +5。三档（`GameDiff.of('triad')`）：简单 36 张/提示 3 次、普通 54 张/2 次、困难 81 张/1 次；提示由精确枚举求解器高亮一组三合（只读公开盘面、确定性、不代选不扣分）；Park–Miller 确定性洗牌。`GTriad.ets` 600 行；`TRIADTEST t1..t8`：判定夹具/全牌堆 **1080** 组三合穷举/求解器/同种子确定/三档配置与初始 54 张/错选扣分下限/提示次数与用尽文案/自动求解整局守恒与计分全部 PASS（真机日志）。接线：`GameRegistry` 新条目（id triad、LOGIC、icon 🔺、Palette.violet、baseXp 10、enName Triad）、`I18n.ets` GAME_NAME 16 语 + GAME_TAGLINE 17 语手写、`GameHowTo` `'triad'` **4 段×17 语**、`GameI18n` DICT **+16 新行**（另 5 键复用：得分 {0}/本局结束/提示次数用完了…/提示/重开）→ gates **keys 5963 / placeholderKeys 1655 / mismatches 0**；AMD DeepSeek-V4-Flash 翻译可续跑 `triad_gen.py`（footer 6 语截断重翻、ru/tr 初次误英文被语种校验拦下重翻、ko 由英文源+纯韩文约束重试；最终 21 键+HowTo 17 语全齐）；新图标 `gico_triad.png` 256×256 43,455 B（渐变底+橙2圆/紫2三角/青3方扇形三牌，PIL 原创）；`GameHost` 增分支、`GameIcons` 重生 **435 个**（missing=[]）；计数 435 款 / CLASSIC 59 / BOARD 44 / **LOGIC 56** / SPATIAL 81 / MATH 67 / MEMORY 75 / WORD 53 / `.ets` 506 / 图标 435（192×365 + 256×70）/ LAN 55 不变 / 成就 100；零新权限/SDK/网络/数据上传。
> **构建与实机（RC523 首验→RC524 最终）**：RC523 04:19:06→04:46:59 `BUILD SUCCESSFUL in 27 min 50 s 143 ms`（CompileArkTS 27m27s517、PackageHap 2s786、PackingCheck 19ms、SignHap 5s505；0 错误；wrapper exit0 复制 1）→ 118,198,969 B / SHA `0CD17093…C778`；onemore7 三档流程/自测通过，但裁剪截图发现 **`牌堆` 胶囊始终 42**（after1/after2 应为 39/36）——`this.deck.length` 非 @State 致 ArkUI 局部更新不刷新该文本；日志与 t8 守恒均正确，属真实 UI 显示 bug。**RC524 修复**：加 `@State deckLeft` 在 `settleBoard` 补牌后/`redealPool` 后/`reset` 发牌后同步，UI 读 `deckLeft`；t5/t8 加 `deckLeft===deck.length` 断言。05:13:49→05:37:37 **`BUILD SUCCESSFUL in 23 min 43 s 55 ms`**（CompileArkTS 23m19s423、PackageHap 2s773、PackingCheck 29ms、SignHap 5s686；0 错误；wrapper exit0 复制 1）→ **`release/onemore-2.1.0-rc524-debug-signed.hap` 118,197,618 B（≈112.7 MiB；较 RC523 −1,351 B；较 RC522 +246,809 B）/ SHA-256 `09C15E142529B47C7BB68A918A08E412BFAA52A26E65213924A8B4338B4790F5` / mtime 05:37:37**；旧 RC522/RC523 已删，只留 RC524。**onemore7 rc524 实拍 11 张 + `TRIADTEST PASS t1..t8`**：zh 浅普通——`TRIAD_START diff=1 hints=2 total=54 seed=186562275`，init `得分0/三合0/牌堆42/提示2/2`（320,988 B）；点提示 → `TRIAD_HINT a=0 b=3 c=5 cards=14,31,75 hintsLeft=1`、`提示1/2`（331,117 B）；点三张 → `TRIAD_FOUND a=0 b=3 c=5 cards=14,31,75 found=1 score=3 remaining=51 deck=39`、UI **3/1/39/提示1/2**（318,506 B）；求解第二组 `a=2 b=10 c=11 cards=23,42,55` → **6/2/36**（after2 318,992 B）；错选 `a=0 b=1 c=2 cards=69,52,51` → `TRIAD_WRONG penalty=1 mistakes=1 score=5`、UI **5/2/36** +「不是三合！四项属性都要全同或全异。」（wrong 324,320 B）；重开 → 新 `TRIAD_START seed=186596964`、UI **0/0/42/提示2/2**（restart 324,423 B）；计数区裁剪放大与全图拼版均已目视（金框/得分/牌堆 42→39→36→36→42/页脚全）。en 深简单——`diff=0 hints=3 total=36 seed=186609578`，`Score0/Triad0/Deck24/Hint3/3`（init 333,018 B）→ 提示 `cards=48,39,30 hintsLeft=2`、`Hint2/3`（hint 340,732 B）→ `TRIAD_FOUND found=1 score=3 remaining=33 deck=21`、UI **Score3/Triad1/Deck21/Hint2/3**（after1 332,814 B）。de 浅困难——`diff=2 hints=1 total=81 seed=186635746`，`Punkte0/Triade0/Stapel69/Hinweis1/1`（init 364,595 B）→ 提示 `cards=10,2,18 hintsLeft=0`、`Keine Hinweise mehr`、按钮灰（hint 362,008 B）。**onemore_fold RC524 内屏 2224×2496 实拍 5 张**（该镜像无 JSAPP hilog，用纯 UI dump+截图像素取色解码驱动）：zh 浅普通 init 410,474 B（0/0/42/提示2/2）→ hint 417,619 B（提示1/2、三张金框）→ 解码三合 `[0,1,2]`（橙方3中/青方2中/紫方1中）→ after1 409,319 B，UI **得分3/三合1/牌堆39/提示1/2**、消息「三合！+3 分并补牌。」；主体宽 1213px（x506..1719，≈404.3vp，居中偏差 0.5px）与 §1105 折叠约束一致；en 深简单 init 412,163 B（`Score0/Triad0/Deck24/Hint3/3`）→ hint 424,769 B（`Hint2/3`、金框、深色对比正常）；折叠拼版已目视。**环境/门禁/边界**：门禁 **49/49 PASS**（LANWIRE PASS 55；I18NPH keys 5963 placeholderKeys 1655 mismatches 0；HOWTOSTR games=435 arrays_over5=0；I18NCOV 435/435；GAMEICONS PASS；GAMEICONS 435）；删旧包后 release 仅 RC524 + 2 md；emu=0；配置 3072/2048 未改；C 19.04GB / D 49.51GB 空闲、内存 ~3.0GB；提交并推私密备份分支。边界：单人解谜无对手 AI（AI=精确求解器提示）；结束按「剩余全部牌无任何三合」（可能余残牌；全清才 +10、零失误恒 +5）；终局 GameHost 结算浮层未真机走到（t8 自动整局覆盖通关/守恒/奖励/消息）；en/de 仅到一组三合/提示用尽，未逐语到终局；其余 13 语与 HowTo 仅静态门禁+生成校验（抽查 en/ko/de/ru/tr/hi/ar/ja footer）；en/ko 等 footer 为精炼版要点齐全；折叠仅内屏 zh 交互+en init/hint，未测外屏/半折叠/横屏且无 hilog；RC523 牌堆显示 42 的旧截图留作修复前对照；图标为程序化绘制；玩法机制为公有领域 set-matching 思路、名称/属性/美术/代码/译文原创；LAN 未接 Triad（55 不变）；旧 HAP 无远端二进制备份；公开 `one-more` 未合并、gh token 仍失效（SSH 可用）；长期目标其余项继续。


> **RC525 AI 讲解 + 终局闭环切片：#436 三合牌 Triad（§1107，435 款，最新包 RC525，仅 GTriad.ets + GameI18n.ets +2 DICT 行）**：① **提示「为什么」讲解**：新增纯函数 `triadRelation(a,b,c)` 按固定顺序 颜色/形状/数量/大小 给出四项关系（合法三合时三张全同→`=`、全异→`≠`；夹具 `(0,1,2)= =,=,=,≠`、`(0,13,26)= =,≠,≠,≠`、`(0,40,80)= ≠,≠,≠,≠`）；`explainTriad` 用四项本地化标签拼 `标签 + '='/ '≠'` 以 `·` 连接；`hint()` 消息= `提示: 颜色 ≠ · 形状 ≠ · 数量 = · 大小 =`（en `Hint: Colours ≠ · Shape ≠ · Count = · Size ≠`；de `Hinweis: Farben ≠ · Form = · Anzahl ≠ · Größe ≠`），金框仍高亮对应三张，不代选/不扣分；`TRIAD_HINT` 日志追加 `rel=`；消息 maxLines 3→4；`GTriad.ets` 634 行；t1 加关系夹具、t7 校验提示文案逐字等于 `TG('提示') + ': ' + explainTriad(...)` 与 rel 四项并可复算；`TRIADTEST PASS t1..t8` 四次启动均 PASS（zh 317ms / en 240ms / de 286ms / 整局 283ms）。属性标签复用既有 DICT `颜色`/`数量`，新增 `形状`/`大小` 两行（16 语+zh-Hant，AMD 生成，Hindi 手动区分 आकृति/आकार；DICT **keys 5963→5965**，placeholderKeys 1655 不变，mismatches 0）。旧通用提示句保留 DICT 但不再显示。② **终局真机闭环**：`triad_why.py rc525` 真机新开普通 54 张，每步读最新 `TRIAD_FOUND` 盘面、Python 独立枚举三张、映射字形聚类中心点击，**16 步全部命中**（1→found=1 score=3 deck=39 … 14→found=14 score=42 deck=0 … 15 缩为 9 张 … 16→`TRIAD_FOUND a=3 b=4 c=9 cards=4,45,71 found=16 score=53 remaining=6 deck=0 board=-1,59,-1,-1,-1,67,61,-1,13,-1,19,5`）→ **`TRIAD_END solved=true cleared=false score=53 found=16 mistakes=0 remaining=6 hintsUsed=0 diff=1 bonus=5 reason=stuck`**；独立验算 `conservation 6=54−16×3 / score 53=16×3+5 / bonus 5 / solved=true` 全 True；终局界面目视：背景「得分 53 / 三合 16 / 牌堆 0 / 本局结束 / 牌局结束：剩余的 6 张牌里已无三合，得分 53。」+ **GameHost 结算浮层「三合牌 / 本局 53 / 最佳 53 / 新纪录！/ 下一款 / 再来一局 / 返回列表」**无裁切（`triad_rc525_zh_full_end.png` 344,577 B）。**构建**：`run_build525.cmd` 06:01:58→06:25:49 **`BUILD SUCCESSFUL in 23 min 46 s 737 ms`**（CompileArkTS 23m22s374、PackageHap 2s774、PackingCheck 31ms、SignHap 6s290；0 错误；wrapper exit0 复制 1 文件）→ **`release/onemore-2.1.0-rc525-debug-signed.hap` 118,213,540 B（≈112.7 MiB；较 RC524 +15,922 B）/ SHA-256 `B2139A424BD5C9C6B393E823436CC82C190A06BB8B174D90A70A9BAEE25CE46F` / mtime 06:25:49**；旧 RC524 已删，只留 RC525；435 款/LOGIC 56/LAN 55/成就100/`.ets`506/图标435 均不变。**真机 onemore7 RC525（trim+boot 06:26:09 boot=true；install 一次成功）9 张实拍**：zh 浅普通 init 323,012 B / hint 337,146 B / after（点金框三张 found=1 score=3 deck=39）319,487 B；en 深简单 init 334,486 B / hint 337,475 B（`cards=68,30,22 rel=≠,≠,=,≠`）；de 浅困难 init 362,462 B / hint 358,976 B（`cards=46,26,75 rel=≠,=,≠,≠`、hintsLeft=0、按钮灰）；整局 init 320,664 B / end 344,577 B；讲解与终局拼版均已目视（长文案两行完整、金框准确、页脚/按钮无截断）。**门禁/环境**：`check_all.py` **49/49 PASS**（LANWIRE PASS 55；HOWTOSTR games=435 arrays_over5=0；I18NPH **keys=5965 placeholderKeys=1655 mismatches=0 langs=18 parseErrors=0 thinRows=0**；I18NCOV 435/435；GAMEICONS PASS）；README（一些数字 2.1.0/RC525、≈112.7 MiB（RC525：118,213,540 B）、最新包 RC525/SHA B213…、RC525 段）；总览/发布清单/报告 §1107/交接更新；提审口径仍 435；release 仅 RC525+2 md；emu=0；配置 3072/2048 未改；C 19.03GB / D 49.51GB 空闲、内存 ~2.9GB；提交并推私密备份分支。边界：`=`/`≠` 通用符号 + 四标签；标签沿用既有 颜色(复数)/数量(单数)+新增 形状/大小，个别语言单复数不完全统一但清晰；仅 zh/en/de 讲解真机目视，其余 13 语静态门禁+生成校验；旧提示句留 DICT 已不显示；整局到自然结束 reason=stuck（剩 6 张无三合，零失误+5 已实证；**全清 +10 仍未真机实际走到**，仅 t8 条件公式覆盖，不宣称实证）；整局只 zh 浅普通、无错选/无提示（hintsUsed=0）；RC525 未重拍折叠（仅文案+maxLines 4，根布局/420vp 未动；折叠可用宽 388vp > 手机 328vp，实际折叠实拍以 RC524 §1106 为准）；旧 HAP 无远端二进制备份；公开 `one-more` 未合并、gh token 仍失效（SSH 可用）；长期目标其余项继续。
