> **后续（第 33 轮，补记二）**：其余 26 语已全部补跑通过——见 `docs/RC768-补记二-背景图主题卡片32语种真机核验完成-本轮新增29语种全部6of6.md`；32/32 语言配置已全真机实拍。本篇的 fa/ur 失败尝试已被该轮有效结果取代。

# RC768 补记：背景图主题卡片多语真机核验进度（新增 en / zh-Hant / ru 三语各 6/6；其余 26 语待重拍）

> 2026-12-28（第 32 轮）｜零代码、零构建、HAP 不变（仍 RC768 最终包 899,506,515 B / `ac2e0455…`）。对 RC767/RC768 新增的「背景图主题」卡片 6 条本地化文案（标题、新副标题、四枚胶囊：本地时段 / 四季风物 / 语言文化 / 经典轮换）做逐语真机核验。**本轮新增 en、zh-Hant、ru 三个语种通过（各 6/6，截图在 `out/verify/rc768_locales/`）**；连同 RC767 轮的 zh、de、ar，已真机实拍 **6/32 个语言配置**；其余 26 语因模拟器不稳定未逐语重拍（文本门禁 ×30 语仍通过）。

## 一、本轮新增实拍（RC768 最终包 @ onemore8，1320×2232，浅色，`--ps bgMode season --ps bgDate 2026-02-17` 使首页显示节令春节图）
| 语种 | 检出的 6 条文案 | 首页 | 滚动步数 | 截图字节 | 目视 |
|---|---|---|---|---|---|
| en | `Background theme` / `By time of day / By season / By language / Classic rotation` / Local time / Four seasons / Language & culture / Classic rotation | brand+home ✓（tab=Settings） | 18 | 631,932 | **已目视**：副标题单行完整；Local time（选中）/ Four seasons / Language & culture / Classic rotation（次行）全部完整无截断；背景为春节红灯笼水彩 |
| zh-Hant | 背景圖主題 / 依時段 / 依四季 / 依語言 / 經典輪換 / 本地時段 / 四季風物 / 語言文化 / 經典輪換（tab=設定，繁體正确） | ✓ | 17 | 596,104 | 截图已归档；6/6 由 dump 精确匹配（繁体字符逐字一致） |
| ru | Тема фона / По времени суток / По сезону / По языку / Классическая ротация / Местное время / Четыре сезона / Язык и культура / Классическая ротация | ✓（tab=Настройки） | 18 | 642,262 | **已目视**：副标题完整单行；四胶囊完整（Классическая ротация 20 字符自然折到第二行、未截断）；同页「Форма интерфейса」等 RC766 德语/俄语形状卡区域布局正常 |

- 驱动：`out/rc768_locales.cjs`（启动 → 等待首页 → 由底部页签节点位置自动点设置（LTR 最右 / RTL 最左）→ 15 次逐步滑动 + dump 精确匹配 6 条期望文案 → screenCap）；期望文案由 `entry/src/main/ets/core/I18n.ets` 解析生成 `out/rc768_locales_expected.json`（30 语 + zh/en，0 缺失）。
- 证据：`out/verify/rc768_locales/rc768_locale_{en,zh_Hant,ru}_picker.png`、`results_completed.json`（3 语种 allFound=true、6/6、截图字节、滚动步数）、`progress.log`、`results.json`（含失败尝试记录）。

## 二、未完成尝试与环境事实（如实记录）
- **fa、ur 未能完成**：在 fa 语种启动约 2 分钟后模拟器再次 **FreezeCrash**（`Emulator.log` 06:04:02 `FreezeCrash start WriteMinidump`；`kernel.log` 06:03:27 `sysrq triggered crash`，uptime ≈44 分钟），hdc 掉线、screenCap 返回 0 字节；`results.json` 中 fa/ur 的 allFound=false 记录为**无效尝试**（不计入通过）。重启无窗口模拟器后镜像校验 `system.img` 耗时 400 秒、14 分钟仍未 boot 完成（宿主 8 GB：freeMB ≈ 500–700、CPU 100%、Defender/系统占满），本轮无法在合理时间内继续逐语。
- 期间设备 `/data/log/faultlog/faultlogger/` 出现 `appfreeze-com.andrewoscar.onemore-…`（冷启后负载高时启动慢被判 ANR，开屏约 8 s、首页约 12 s 才出现；正常热机时单语种核验可完成）。均非应用 jscrash。
- 核验成本观察：逐次 `uitest` hdc 调用在慢机上每语种 3–4.5 分钟；串联多次 swipe 会被系统丢弃（zh-Hant 首跑停在「介面模式/顯示大小/螢幕色溫」，改为逐步滑动后 6/6 通过）。驱动已支持断点续跑（`results.json` 中 allFound=true 的语种自动跳过）。

## 三、当前覆盖与待重拍
- **已真机实拍设置卡片：6/32 语言配置** —— zh（RC767 `rc767_final_picker_{time,season}.png`）、de（`rc767_final_de_picker.png`）、ar（`rc767_final_ar_picker.png`，RTL）、en、zh-Hant、ru（本轮）。
- **待重拍 26 语**：ja、ko、fr、es、pt、it、tr、vi、id、hi、nl、pl、uk、sv、da、nb、ms、el、fi、cs、ro、fil、fa、ur、he、mr。
- 风险排序（副标题字符长，建议下次真机优先）：fi 75 / pl 71 / es 70 / fr 70 / sv 68 / da 68 / nb 68 / cs 68 / it 66 / fil 66 / pt 64 / vi 62 / hi 61；RTL：fa / ur / he；最长胶囊标签：ru 20（已验）/ fi 19 / el 19 / fr 18 / cs 18 / it 18 / fil 18 / vi 18。其余（ja/ko/tr/id/nl/uk/ms/ro/mr 等）长度较短、风险低。
- 文本层：30 语 EXTRA 均通过既有 I18N/占位符/缺键/译文卫生门禁；本轮未发现任何翻译缺失或截断缺陷（en/ru 目视完整）。

## 四、边界
- 仅验证「背景图主题」卡片 6 条新文案的渲染与检出；其余 RC766 形状选项（en/de/ru/ar 已有）/ RC765 温度/阅读/背景轮换等文案沿用此前证据；未逐语重拍其余 26 语，不宣称全语种真机已覆盖。
- 无源码/HAP/自检变化；RC768 最终包 `release/onemore-2.1.0-rc768-debug-signed.hap` 899,506,515 B / `ac2e045506a44fa9d568658c609aec7a8eaeb73f7148d7f7e66f87a0f5f8287f` 不变；onemore8 模拟器已停、`config.ini` 仍 2048 / 6144；设备上为 RC768 已装状态。
