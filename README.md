# One More · 一局

<p align="center">
  <img src="https://aka.doubaocdn.com/s/wTuX2XeD63" width="340" alt="悬浮的网格棋盘，一枚棋子泛薄荷绿光">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Platform-HarmonyOS%20Next-0A59F7?style=for-the-badge&logo=harmonyos&logoColor=white" alt="HarmonyOS">
  <img src="https://img.shields.io/badge/Language-ArkTS-3178C6?style=for-the-badge&logo=typescript&logoColor=white" alt="ArkTS">
  <img src="https://img.shields.io/badge/Games-394-FF6B6B?style=for-the-badge" alt="394 games">
  <img src="https://img.shields.io/badge/Offline-100%25-2EA043?style=for-the-badge" alt="Offline">
  <img src="https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge" alt="MIT">
</p>

> **版本状态**：**v2.0.1 已发布**（355 款游戏 / 12 语言 / 420 个 `.ets`） · **v2.1.0 开发中**（394 款游戏 / 18 语言 / 448 个 `.ets`，每日推进）。下文数字描述的是开发中的 v2.1.0。

<p align="center">
  <a href="https://awesome639.github.io/repos.html"><img src="https://img.shields.io/badge/Repo%20map-13%20public-3D6BFF?style=flat-square" alt="Repo map"></a>
  <a href="https://awesome639.github.io/"><img src="https://img.shields.io/badge/Site-awesome639.github.io-12D6C4?style=flat-square" alt="Site"></a>
  <a href="https://github.com/AWEsome639"><img src="https://img.shields.io/badge/Profile-AWEsome639-2C5BFF?style=flat-square" alt="Profile"></a>
</p>



<p align="center">
  <img src="docs/screenshots/01-首页.png" width="200" alt="首页">
  <img src="docs/screenshots/04-AZ列表.png" width="200" alt="游戏列表">
  <img src="docs/screenshots/05-游戏内页.png" width="200" alt="游戏内页">
  <img src="docs/screenshots/02-统计页.png" width="200" alt="统计">
  <img src="docs/screenshots/06-联机大厅.png" width="200" alt="联机大厅">
</p>

<p align="center">
  <b>394 款小游戏，不用联网也能玩。</b><br>
  点开就玩。
</p>

<p align="center">
  <img src="https://aka.doubaocdn.com/s/MavLqkuol7" width="100%" alt="两块相对的玻璃面板，中间连着弧形光波">
</p>

---

## 这是什么

**One More** 是一套为 HarmonyOS（鸿蒙）原生开发的**单机小游戏合集** ——
394 款游戏，覆盖数字、逻辑、文字、记忆、反应、棋类、卡牌、街机、节奏、策略、经营、空间、聚会等类型，
全部**离线运行**，**不采集任何个人信息**，**没有广告、没有内购**。

一款用 ArkTS / ArkUI 从零写出的应用。第一次把「想法 → 代码 → 装进自己手机」这条路完整走完
（上架应用市场卡在版号——个人开发者拿不到游戏版号，所以这个项目目前只走邀请测试和指定设备安装）。

## 特性

| | |
|---|---|
| 🎮 **394 款游戏** | 数字 / 逻辑 / 文字 / 记忆 / 反应 / 棋类 / 卡牌 / 街机 / 策略 / 经营 / 空间 / 聚会，一局一个 |
| 📴 **完全离线** | 394 款游戏都不用联网也能玩。网络权限只用于两件事：同一 Wi-Fi 下的局域网对战，与华为游戏服务的账号校验 |
| 🛰️ **局域网对战** | 同一 Wi-Fi 直接建房/加入，无服务器、不上传数据；已接入 22 款（井字棋、四子棋、黑白棋、Nim、播棋、五子棋、跳棋、9 路围棋、潮汐四连、点格棋、步步设墙、四性棋、终极井字棋、涂边、秩序与混沌、九孔棋、六角连、雅瓦拉特、圣托里尼、奥瓦雷、阿尔克克、Y 棋） |
| 🌍 **18 种语言** | 简繁中文、英、日、韩、法、德、俄、西、葡、意、阿拉伯、土耳其、越南、印尼、印地、荷兰、波兰 |
| 🎨 **皮肤系统** | 经典 / 木质 / 纸张 / 霓虹 / 像素 / 护眼，全局与小游戏棋盘一起换，持久化 |
| 🤖 **AI 与提示** | 棋类分级 AI、提示与「为什么这一步」、找游戏对话（端侧规则优先，云端为可选增强） |
| 🔒 **零采集** | 不收集、不上传任何信息；游戏记录只存在你自己的手机上 |
| 🌗 **深色模式** | 跟随系统 / 手动切换，运行时切换不重启 |
| 🏆 **成长系统** | 经验值、等级、连续天数、**143** 个成就徽章、394 款通关进度 |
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
│   ├── GameRegistry   394 款游戏的元数据注册表
│   ├── ProgressStore  进度/统计/143 个成就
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
- 全部文档索引：[docs/INDEX.md](docs/INDEX.md)（2.0.1 历史发布记录 + 2.1.0 文档清单）

## 一些数字（2.1.0 / RC300）

| | |
|---|---|
| 游戏款数 | **394** |
| 成就 | **143** |
| 支持语言 | **18** |
| 界面文案语种 | **5100 条中 5092 条 ≥16 语** |
| 规则页语种 | **每款 ≥12 语**（392/392） |
| 局域网棋类 | **37** 款 |
| 文本门禁 | **10/10**（`tools/check_all.py`） |
| ArkTS 源码 | **448 个 `.ets` 文件** |
| 源码体积 | ≈ 15.5 MB |
| 调试安装包 | ≈ 101.1 MB（RC300：105,961,471 B）|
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

<p align="center">
  <img src="https://aka.doubaocdn.com/s/hNBIqyv242" width="100%" alt="一面玻璃方片排成的网格墙，右下一格被抽出斜搁在墙前，那一格内壁透薄荷绿光">
</p>

<p align="center">
  <i>一局一格。抽出来的那一格，就是你现在点开的这一款。外链为 30 天签票，到期需替换。</i>
</p>

## 这一页之外

| 去哪 | 看什么 |
|---|---|
| [onemore.html](https://awesome639.github.io/onemore.html) | 数字怎么算的（355 款 / 420 个 `.ets` / 12 语言 / v2.0.1），又为什么开到了 394 款、18 语言、143 成就 |
| [Gallery](https://awesome639.github.io/gallery.html) | 一屏一屏的配图墙，一百多张 |
| [Repos](https://awesome639.github.io/repos.html) | 十三个公开仓的索引与分类，以及与它们相邻的 `onemore-privacy` |
| [issues](https://github.com/AWEsome639/one-more/issues) | #3 写结构， #4 写隐私 |

想先看一屏图，去 Gallery；想核数字口径，去专页；想找别的仓，去 Repos。

## 许可

代码以 **MIT License** 开源（见 [LICENSE](LICENSE)）。
游戏名称与图标版权归作者所有。

## 作者

**Andrew Oscar（王子乐）** — 南方科技大学 2026 级

- 这个项目：从 0 到一个能装进手机正式签名包，一个人 + 一个 AI 搭档（拾海）
- 其他：Kaggle / 数据竞赛 / 鸿蒙应用开发

---

<p align="center">
  <i>「点开就玩。」</i>
</p>
