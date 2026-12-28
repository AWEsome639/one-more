# RC772：主界面残留图形 emoji 清零 —— 界面形状 / GitHub 星标 / 统计空态 / 联机房间行 / 桌件 全部位图化

> 2026-12-28 第 40 轮｜延续奥森「只要可能放图片的地方，都要放噢~」。RC771 已把设置页 8 处卡片标题行 + 首页/卡片 7 处 emoji 换成位图；本轮用扩展的 Unicode 符号扫描又找出 5 处漏网的 pictograph（含几处不在常见 emoji 区间、上一次扫描没抓到的 ⬜ ⭐），全部替换。
>
> 最终包：`release/onemore-2.1.0-rc772-debug-signed.hap`，**899,994,021 B ≈ 858.30 MiB**（较 RC771 +53,332 B），SHA-256 `1cd78fb7ba3746debbcf77e3c0202e2df01219a5f748a7f187c82d04f82cca6f`。版本仍 2.1.0 / versionCode 2100001；权限未变（3 条）；437 款 / 100 成就 / 51 门禁不变。

## 一、新增原创图标（2 枚，豆包 CLI 2.40.2 生图）
与 RC771 六枚同风格：纯白圆头粗线 + 深蓝灰底 #2E3548；1024×1024 源图 → 384×384 PNG（RGB）；源图归档 `assets/rc772_uiicons/*_1024.png`，SHA-256 见 `assets/rc772_uiicons/PROVENANCE.json`。

| 资源 | 用在 | 画面 | 字节 | SHA-256 |
|---|---|---|---|---|
| `ui_shape.png` | 设置 ·「界面形状」卡片标题行（原 ⬜） | 圆角正方形轮廓 + 右下重叠圆形轮廓 | 15,125 | `2358025d997441b97935a057397e7ae40e6ec3cc81ed7bda97c8bd4d2f9d2d98` |
| `ui_sprout.png` | 统计页空态「这里还空着」（原 🌱） | 一株小嫩芽：两片圆润叶 + 短茎 + 小土丘 | 22,705 | `1197497a7f5919747b5fe187f3d9f1a680e277dd3322b52d116672d3652137a6` |

合计 2 枚 37,830 B。`ui_sprout` 生成图内部有一块略浅的方形底色（58,65,83 vs #2E3548），入库前用 Pillow 将暗色背景像素（max(R,G,B) ≤ 90）统一归一到 (46,53,72)，白线边缘保持不变（共归一 5,792 像素）；`ui_shape` 背景本就平色（归一 10,970 个抗锯齿暗像素）。

## 二、接线（5 处）
- `components/SettingsTab.ets`：`shapePicker()` 标题行 `Text('⬜')` → `Image(this.setArt('⬜')).width(Space.xxl).height(Space.xxl).objectFit(ImageFit.Contain)`，`setArt` 新增 `⬜→ui_shape`；`starCard()` 的 `Text('⭐')` → `Image($r('app.media.ui_star')).width(IconSize.of(FontSize.lg)).height(...)`（复用既有 star 图标）；
- `components/StatsTab.ets`：`emptyState()` 的 `Text('🌱').fontSize(FontSize.hero)` → `Image($r('app.media.ui_sprout')).width(56).height(56).objectFit(ImageFit.Contain)`；
- `pages/LanLobby.ets`：房间行 `Text('📶').fontSize(FontSize.lg)` → `Image($r('app.media.ui_globe')).width(26).height(26).objectFit(ImageFit.Contain)`（与设置页「局域网对战」入口 📶→ui_globe 一致）；
- `formwidget/pages/StatsCard.ets`：桌件连胜 `Text('🔥').fontSize(11)` → `Image($r('app.media.ui_flame')).width(12).height(12).objectFit(ImageFit.Contain)`；
- `components/StatsTab.ets`（动态图标补修）：`hasArt` 增加 ⏱/🕐/🧩/📈/🎲/🎮 分支，`chipArt` 映射 ⏱/🕐→ui_clock、🧩/🎮→ui_gamepad、📈→ui_trophy、🎲→ui_dice；`recentRow` 图标 → `Image(this.chipArt(icon))`；`sectionHeader` 改为 Row 内 20vp `Image(this.chipArt(icon))` + 标题（不再把 emoji 拼进标题字符串）；`recentCard` / `rankRow` / `litBadges` 的 `Text(g.icon)` / `Text(it.meta.icon)` → `Image(iconOf(...))`（gico 原画，保留 fallback）。空态之外，有数据后的「最近玩过 / 玩得最多 / 成就徽章 chip / 今日·通关率·最常玩」图标也为位图；
- 仍保留的字符均为排版符号而非 pictograph：`✓`（选中/已玩）、`⌄/▼/▲`（展开收起箭头）、`✕`（清空）、`↗`（外链箭头）、`✦`（装饰星）、`⚠️`（失败提示）、debug-only `FontSmoke` 的 `‹`。主界面（设置/首页/统计/游戏卡/联机大厅/桌件）已无任何 pictograph emoji 字形。

## 三、门禁与自检
- `tools/check_icon_images.py` 扩 RC772：SettingsTab 必须引用 ui_shape/ui_star 且禁止 `Text('⬜')`/`Text('⭐')`；StatsTab 必须引用 ui_sprout 且禁止 `Text('🌱')`；LanLobby 必须引用 ui_globe 且禁止 `Text('📶')`；StatsCard 必须引用 ui_flame 且禁止 `Text('🔥')` → `ICONIMG PASS`；
- `tools/selfcheck_ai_guardrails.py` 新增 RC772 检查（2 新图精确字节数/SHA-256/384×384 PNG 头/PROVENANCE + 5 处接线与禁令断言）（含 StatsTab 动态图标映射 + `Image(iconOf(...))` + sectionHeader 断言）→ 横幅 **`RC772_GUARDRAIL_SELFCHECK PASS 114/114`**；
- `python -X utf8 tools/check_all.py`：**GATES PASS 51/51**。

## 四、构建与验证
- 构建：`out/run_build772.cmd`（WMI 后台）；`BUILD SUCCESSFUL in 1 min 55 s 85 ms`（17 executed / 16 up-to-date，第二轮含 StatsTab 动态图标补修）；
- 最终包：`release/onemore-2.1.0-rc772-debug-signed.hap`，**899,994,021 B**（858.30 MiB，sha256 `1cd78fb7ba3746debbcf77e3c0202e2df01219a5f748a7f187c82d04f82cca6f`）；
- GATES 51/51、RC772_GUARDRAIL_SELFCHECK 114/114（实测）；
- 真机：**最终重建包真机通过（onemore8，zh 浅色）**：卸载旧版后 `hdc install` 成功（69 s，`install bundle successfully`）；3 张截图 `out/verify/rc772/`：`rc772_stats_empty.png` 970,356 B（统计页空态：`ui_sprout` 小嫩芽已渲染，标题「这里还空着」）、`rc772_settings_shape.png` 544,641 B（「界面形状」卡片行首 = `ui_shape` 圆角方+圆）、`rc772_settings_star.png` 759,133 B（「在 GitHub 上标星」行首 = `ui_star`）；证据元数据 `device_final.json`。注：首轮构建 899,989,164 B 安装后也拍过同三屏；StatsTab 动态图标补修后重建（最终 899,994,021 B / `1cd78fb7…`），重新卸载/安装/重拍全部三张。

## 五、遗留
1. 真机仍为 zh 浅色为主；多语逐语真机未做（13 新键已入字典 30 语）；
2. `LanLobby` 房间行的 `ui_globe`、桌件 `StatsCard` 的 `ui_flame`、以及 StatsTab 有数据后的动态图标区（最近玩过 / 玩得最多 / 成就徽章 chip / 今日·通关率·最常玩）只在代码/构建层验证（分别需要同网段另一台设备开房、把服务卡片添加到桌面、先玩过游戏）；
3. 游戏内部语义符号 emoji（棋子/棋盘标记/指示如 🔴🟡、❤️ 等）与游戏内文案仍保留（属游戏画面语义符号）；
4. 14 节气 48 张素材未接线；RC766 形状卡多语 32/32 已于第 41 轮补齐（见 `docs/RC766-补记二-界面形状卡片32语种真机核验完成-重跑7语全部6of6.md`）；D 盘 18 GB 低于 20 GB 报告线。
