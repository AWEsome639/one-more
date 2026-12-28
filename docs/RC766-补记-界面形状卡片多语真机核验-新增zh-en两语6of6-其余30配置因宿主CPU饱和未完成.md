# RC766 补记：界面形状卡片多语真机核验（新增 zh / en 两语各 6/6；其余 30 个语言配置因宿主 CPU 饱和未完成）

> **后续（第 41 轮，补记二）**：nb / sv / es / fr / ja / ko / de 7 语已在 RC772 最终包 + onemore8 guest RAM 3072 下重跑全部 6/6；`results.json` 32/32 通过。见 [RC766-补记二](RC766-补记二-界面形状卡片32语种真机核验完成-重跑7语全部6of6.md)。本篇的 25/32 阶段记录保留为历史。
>

> 2026-12-28（第 35 轮）｜零代码、零构建、HAP 不变（仍 RC769 最终包 899,515,226 B / `bd7146f3…`，设备 onemore8 已装 RC769 并通过首启同意）。承接第 32–33 轮「背景图主题」卡片 32/32 全语种真机核验，本轮用同一方法对 **RC766 新增/改动的「界面形状」卡片 6 条本地化文案**（标题、副标题、四枚胶囊）做逐语真机核验。**本轮仅 zh、en 两个配置通过（各 6/6 并各存截图）；zh-Hant 尝试因宿主 CPU 被 MsMpEng 占满导致慢机未到卡片，判为无效不计入；其余 30 个配置待宿主空闲时重跑。**

## 一、核验对象与方法
- 对象：`release/onemore-2.1.0-rc769-debug-signed.hap` @ onemore8（1320×2232，浅色）。
- 文案（从 `entry/src/main/ets/core/I18n.ets` 解析生成 `out/rc766_shape_locales_expected.json`，30 个 EXTRA 语种 + zh/en 内联，0 缺失）：
  - zh：界面形状 / 换个方圆气质，整套界面一起变 / 经典圆角 / 硬朗直角 / 胶囊圆润 / 方印雅致
  - en：Interface shape / Change the corner style — the whole interface follows / Classic rounded / Sharp square / Pill & round / Seal square
  - zh-Hant 样例：介面形狀 / 換個方圓氣質 整套介面一起變 / 經典圓角 / 硬朗直角 / 膠囊圓潤 / 方印雅緻；ar 样例：شكل الواجهة / غيّر نمط الزوايا، فتتغير الواجهة بأكملها / استدارة كلاسيكية / زوايا حادة / كبسولة دائرية / ختم مربع
- 驱动 `out/rc766_shapes_locales.cjs`（支持 `results.json` 断点续跑）：`aa start … --ps lang <code> --ps theme light` → 约 11 s 后 dump 首页确认（含 One More 且 ≥15 条文本）→ 自动按底部页签位置点设置页签（LTR 最右 / RTL 最左）→ **5 次大步滑动**（`uitest uiInput swipe 540 1800 540 650 450`，逐条独立 hdc 调用）→ dumpLayout 精确匹配 6 条期望文案 → screenCap `rc766_shape_<code>.png` 存证。
- 期望文案的精确匹配为逐字（含繁体、阿拉伯字母、变音符号），任何一条缺失即 `allFound=false`。

## 二、本轮通过（2 个配置）
| 语种 | 检出 | 首页 | 页签 | 滑动 | 用时 | 截图 | 字节 | 目视 |
|---|---|---|---|---|---|---|---|---|
| zh | 6/6 | ✓ | 设置 | 5 | 79 s | `rc766_shape_zh.png` | 639,981 | 以 dump 逐字 6/6 + 截图字节存证（未逐张目视） |
| en | 6/6 | ✓（homeOk） | Settings | 5 | 76 s | `rc766_shape_en.png` | 624,878 | **已目视**：设置页「Interface shape / Change the corner style — the whole interface follows」+ 四枚带预览方块的胶囊 Classic rounded（选中）/ Sharp square / Pill & round / Seal square 全部完整清晰；同页背景/温度/阅读卡正常 |

期望文案示例（en）：`Interface shape` / `Change the corner style — the whole interface follows` / `Classic rounded` / `Sharp square` / `Pill & round` / `Seal square`。

## 三、无效尝试（不计入）
- **zh-Hant**：用时 369 s，0/6，`homeOk=false`，swipes=11，截图 `rc766_shape_zh_Hant.png`（1,107,509 B）—— 宿主此时被 MsMpEng 占满单核（CPU 100%、freeMB≈350–500），启动与 dump 极慢，未滚动到形状卡片；非应用缺陷。按纪律作废该尝试，不计入覆盖；`results_completed.json` 仅含 zh、en。

## 四、覆盖对账（形状卡片 6 条文案）
- **历史证据（RC766 轮，部分）**：zh（多张，已目视四档 + 深色）、en（`rc766_audit_en_picker.png` 已目视 5 条文案完整）、de（dump 5/5 全 true）、ru（4/5 可见 + 第 4 枚折行在折叠线下，目视 23 字符标签不截断）、ar（RTL 设置页截图，形状胶囊在折叠线下未补拍）。
- **本轮新增 dump 精确 6/6**：zh、en。
- **未完成待重跑（30 个配置）**：zh-Hant、ru、ar、fa、ur、he、fi、pl、es、fr、sv、da、nb、cs、it、fil、pt、vi、hi、el、uk、nl、ro、ms、tr、id、ja、ko、mr、de。
- **风险优先表（副标题 + 最长胶囊字符长）**：it 60+20 / ro 62+17 / fil 60+18 / ru 54+23 / uk 56+21 / nl 57+17 / fi 54+19 / vi 51+19 / tr 53+16 / fa 57+12 / mr 53+15 / pl 45+22 / ms 50+17 / id 48+18；低风险：fr 23+17 / de 25+14 / ko 26+9 / ja 18+9 / zh-Hant 14+4。
- 文本门禁 ×32 语此前已通过（I18n 占位符/译文卫生等），但**未逐语真机覆盖，不宣称形状卡片全语种已验**。

## 五、环境事实
- 无窗口模拟器启动（`out\start_emu8_nowin.cmd` 经 WMI）：boot 121 s；但随后宿主 CPU 100% 被 Windows Defender（MsMpEng，累计 CPU 持续增长）占满，freeMB 约 350–500，单语种耗时从正常 ~76 s 恶化到 369 s 仍未到卡片，遂停止本轮批处理（驱动 pid 7972 已结束、模拟器已 taskkill）。
- `onemore8` config 仍 `hw.ramSize=2048 / hw.dataPartitionSize=6144`；设备为 RC769 已装且首启同意已过；本轮未重装、未改 HAP、未改代码。
- 磁盘：**C ≈ 13.98 GB、D ≈ 18.62 GB**（D 低于 20 GB 报告线）。

## 六、边界
- 本轮只核验「界面形状」卡片 6 条文案（浅色主题、`--ps lang` 上下文），未做逐语深色/折叠屏/大字号；其余设置卡片沿用各自证据。
- 30 个配置未完成；驱动支持断点续跑（`results.json` 中 `allFound=true` 的语种自动跳过），待宿主 CPU 空闲时重跑（预计每语种 70–110 s，30 个约 40 分钟，建议分批）。
