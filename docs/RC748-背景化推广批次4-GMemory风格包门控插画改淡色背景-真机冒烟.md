# RC748：背景化推广批次 4（收尾）—— GMemory「风格包门控小插画 → 淡色背景层」真机冒烟

> 2026-12-27 凌晨｜起点为已验证的 RC747（`299b8d16`）。回应奥森「小游戏底部小插画构图太丑，把它们作为游戏背景图并调淡」：处理清查清单里最后一个、也是最特殊的宿主 **GMemory（记忆翻牌）**。它的 `memory_buddy_art` 不在 standard 分支，只在 `@Builder styView()` 里且限定 19 种风格中的 3 种柔和粉彩（brat / chibi / fairytale）。本轮按清查的「替代 B」只改 `styView()`：在 Stack 首部加淡色背景层，保留原风格门控与 `!showHelp` 紧凑态条件，并追加 `demoId < 0 && autoId < 0` 演示/自动代打隐藏；旧底部 180×169 小图整块删除。**standard 分支与其余 16 种风格完全未动。累计背景化 26/26 款（全部带插画宿主完成），豆包原生插画仍 24 张/24 款。**

## 一、最终包与构建

- 起点 HEAD `299b8d16a4ea0ffba4a8928837826cb7ec110334`（RC747，clean）。旧包 RC747：219,555,144 B，SHA `82d7b699…2472cb698`。
- 最终 [onemore-2.1.0-rc748-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc748-debug-signed.hap>)：**219,554,977 B ≈ 209.38 MiB**，SHA-256 **`1928c7286f864464f07e6103da24c1eb5bf3b8a36a19605d1933cf8a0ef5b8c7`**，release 与 entry 同 SHA，较 RC747 **−167 B**。
- 构建：`HVIGOR_EXIT=0`，`BUILD SUCCESSFUL in 10 min 44 s 616 ms`（02:38:38.15→02:49:27.46，10 分 49.3 秒）。onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798311115234`。

## 二、改动（2 个文件）

- **`entry/src/main/ets/games/GMemory.ets`**（仅 `@Builder styView()`，逐项脚本校验通过：全文件括号 551/551→550/550 平衡（−1 对来自被删的 `.margin({ top: Space.xs })` 内联对象字面量）、`memory_buddy_art` 全文件仅 1 处、新背景样式唯一、`RC748：`/`// RC717：` 各 1 处、旧样式 `Contain`/`width(180)` 无残留、`standard` 分支无图）：
  - `styView()` 的 `Stack()` 首子（`Scroll()` 之前）新增：
    - `// RC748：` 说明 + 原两行 `// RC717：` 注释随插画上移保留；
    - `if (!this.showHelp && (this.pack() === 'brat' || this.pack() === 'chibi' || this.pack() === 'fairytale') && this.demoId < 0 && this.autoId < 0) { Image($r('app.media.memory_buddy_art')).width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.10 : 0.14).hitTestBehavior(HitTestMode.None).accessibilityLevel('no') }`。
  - 内容 Column 末尾（`BaghStyle.pickerTitle()` 那段之后）原 `if (!this.showHelp && (this.pack() === 'brat' || this.pack() === 'chibi' || this.pack() === 'fairytale')) { Image(...).width(180).height(169).objectFit(ImageFit.Contain).borderRadius(22).margin({ top: Space.xs }).accessibilityLevel('no') }` 整块删除。
  - 未动：`build()` 的 `isStd()` 标准分支、`pickerLayer()` 风格选择器（仍绘于背景之上）、`onTouch`（仍在 `styView` Stack 上，演示中一碰即停）、卡片/按钮/文案/DICT/AI/计分/逻辑。
- **`tools/selfcheck_ai_guardrails.py`**：
  - RC717 断言更新：插画渲染样式改为背景样式（`100%×100%` Cover、`opacity(this.theme.isDark ? 0.10 : 0.14)`、`HitTestMode.None`、`accessibilityLevel('no')`）；条件串改为合并后的 `if (!this.showHelp && (this.pack() === 'brat' || this.pack() === 'chibi' || this.pack() === 'fairytale') && this.demoId < 0 && this.autoId < 0) {`；位置由「在风格选择器标题之后」改为「在 `Scroll() {` 之前且在风格选择器标题之前」；旧 `.width(180).height(169)` 不得存在。
  - 新增 **RC748 护栏**：核对 `styView` 内 `RC748：`/`// RC717：` 各 1、`memory_buddy_art` 与 0.14 背景样式各 1、合并条件齐全、图在 `Scroll()` 之前、`@Builder styView() {\n    Stack() {\n` 形、图后 400 字符内无 `Contain`、无 `.width(180).height(169)`、`if (this.isStd()) {` 与 `this.styView()` 仍在、`styView` 之前的源码（standard 分支）不含 `memory_buddy_art`、`this.demoStop();` 仍在 `styView` 内。总检查 **91→92**，横幅 `RC748_GUARDRAIL_SELFCHECK`。

## 三、真机冒烟（onemore7，zh，GMemory 风格包切换矩阵）

驱动 `out/rc748_smoke.cjs`：冷启动 `--ps gameId memory --ps lang zh --ps theme light|dark --ps diff easy`，等「记忆翻牌」标题就绪；通过游戏内「风格包 · … ▾」入口打开选择器（`pickerLayer`）点选目标风格（列表需滚动时在行区域内上滑），每次等待标题文本切换为 `风格包 · <目标名> ▾` 后再 dumpLayout + screenCap。

> 驱动排障记录：首版驱动假定初始为 standard，但模拟器上残留了此前测试保存的风格偏好（首启即 brat），且「刚冷启动后第一次点风格入口」在 1s 内抓到的仍是旧树，导致两次 `picked=false`（统计里 standard_light 实际是 brat）。重写驱动：选择器打开后轮询至列表可见（最多重试 4 次）、选中后轮询风格名切换、并在流程开头先显式切回「标准」再按序切换。以下为修复后重跑的最终结果（`out/verify/rc748_smoke/summary.json`）。

- **standard（浅色）**：`风格包 · 标准 ▾`，无大图背景（`big=null`，Image 数 3、按钮 2）✓ —— standard 分支保持原样、无背景污染。
- **brat（雌小鬼·杂鱼挑逗，浅色）**：背景层 **`[60,285][1020,1995]`（960×1710px）且 `bounds===origBounds`**，Image 数 4、按钮 4 ✓。
- **nonsense（废话文学，浅色，非粉彩风格）**：`big=null`（Image 数 3）✓ —— 其余风格不被背景污染。
- **chibi（Q版软萌治愈，浅色）**：背景层 `[60,285][1020,1995]` eq=true ✓。
- **fairytale（星月手账·童话翻牌，浅色，由滚动选择器选中）**：背景层 `[60,285][1020,1995]` eq=true ✓。
- **展开「怎么玩」（fairytale）**：`showHelp=true` 时 `helpBig=null`（背景隐藏）✓；再点收起后背景恢复 `[60,285][1020,1995]` eq=true ✓。
- **深色重启（fairytale 持久化）**：`--ps theme dark` 冷启动后风格仍为 `星月手账·童话翻牌`，背景层 `[60,285][1020,1995]` eq=true ✓（背景 `0.10` 深色下隐约可见、卡牌/按钮/文字清晰）。
- **切回标准（深色）**：`风格包 · 标准 ▾`，`big=null` ✓（把模拟器偏好重置回标准）。
- 8 张截图（`light_standard / light_brat / light_nonsense / light_chibi / light_fairytale / light_fairytale_help / dark_fairytale / dark_standard`）SHA 全部互异（编码字节数 591271 / 591675 两组属编码现象）；游戏区内 6 点采样亮度（含卡片/控件，仅供参照）：浅色 199.6–249.7、深色 18.8–35.6（`lumina.json`）。
- 目视 6 张：`light_fairytale.png`（星月手账主题：淡彩双伙伴水彩在卡牌下方铺满游戏区，紫色卡牌/胶囊/按钮清晰）、`light_brat.png`（粉色卡牌 + 同款淡彩背景）、`dark_fairytale.png`（深色下背景 0.10 隐约可见、文字清晰）、`light_standard.png`（标准风格纯浅色背景、无任何插画）、`light_nonsense.png`（废话文学：无背景）、`light_fairytale_help.png`（展开规则态：无背景，标题/标语/讲述/规则全文可读）。`light_chibi.png` 与 `dark_standard.png` 仅程序冒烟，未逐张目视。
- 自检 **92/92 PASS**、门禁 **51/51 PASS**、AICHECK **57/57**（ADVISORY_INLINE 3/3），I18N keys 7180/placeholderKeys 2036 不变。

## 四、边界与后续

- 本轮只覆盖 **zh**：未验证其它 17 语长文案布局（含展开规则态）、其余 16 种风格逐一真机、演示/自动代打进行中背景隐藏实拍（仅静态断言）、横屏/折叠屏/矮屏、各皮肤叠加；`light_chibi`、`dark_standard` 未目视。
- **背景化推广全部完成：26/26 个带插画宿主均已改为淡色背景层**（RC744 猜球 1 + RC745 11 + RC746 7 + RC747 6 + RC748 GMemory 1）。
- 后续：对已改 26 款做全 18 语浅/深 + 6 套皮肤叠加审计；i18n 扩容 A 批（uk+sv 竖切片）；豆包 CLI 放量生图（74 条风格包提示词矩阵、18 语文化背景就绪）；GMemory 其余 16 种风格若未来要配插画需另行设计。
