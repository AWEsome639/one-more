# RC771：只要可能放图片的地方都放图 —— 设置页卡片标题行全位图化 + 首页/卡片图标去 emoji

> 2026-12-28 第 38–39 轮｜奥森：「只要可能放图片的地方，都要放噢~」。上一轮 RC770 新增的「首页布局」「图标形态」两张设置卡片行首还是 🧩 / 🍮 emoji，本轮连同设置页其余仍在用 emoji 的卡片标题行一起换成豆包原创位图，并把首页/游戏卡片里残留的 🔥🎲🎛️🔍🏆 换成既有 `ui_*` 位图。
>
> 最终包：`release/onemore-2.1.0-rc771-debug-signed.hap`，**899,940,689 B ≈ 858.25 MiB**（较 RC770 +89,657 B），SHA-256 `99dc31021665452ffccb9c57d874e20ffdcdf844f3f0bcc533f464970c1e41e4`。版本仍 2.1.0 / versionCode 2100001；权限未变（3 条）；437 款 / 100 成就 / 51 门禁不变。

## 一、新增原创图标（6 枚，豆包 CLI 2.40.2 生图）
风格与既有 `ui_*` 一致：纯白圆头粗线 + 深蓝灰纯色底 #2E3548；1024×1024 源图 → Lanczos 缩至 **384×384 PNG（RGB）**；源图归档 `assets/rc771_uiicons/*_1024.png`，SHA-256 与逐张目视记录见 `assets/rc771_uiicons/PROVENANCE.json`。

| 资源 | 用在 | 画面 | 字节 | SHA-256 |
|---|---|---|---|---|
| `ui_display.png` | 设置 · 显示大小 🔠 | 大小两个字母 A + 滑杆 | 14,778 | `4eaeb516…b1943` |
| `ui_thermo.png` | 设置 · 屏幕色温 🌡 | 温度计 + 小太阳 | 12,409 | `43dbf549…83652` |
| `ui_book.png` | 设置 · 阅读模式 📖 | 摊开的书 | 21,495 | `c79f651c…17372` |
| `ui_picture.png` | 设置 · 背景图主题 🖼️ | 圆角相框 + 双峰 + 圆日 | 15,679 | `368fe3aa…41262` |
| `ui_layout.png` | 设置 · 首页布局 🧩 | 2×2 圆角方块，右上旋 45° 成菱形 | 7,238 | `f19ec734…3bc0a2` |
| `ui_jelly.png` | 设置 · 图标形态 🍮 | Q 弹果冻：圆角软垫形 + 弧形高光 + 两侧晃动弧线 + 底部阴影短线 | 18,966 | `9a17fbd1…11f780` |

合计 6 枚 90,565 B。`ui_jelly` 生成了 3 个候选，逐张目视后选 B 版（圆润对称、线条光滑；A 版两侧有排线状瑕疵）。另复用既有 `ui_palette.png`（主题色 🎨）与 `ui_robot.png`（AI 诊断 🤖）。

## 二、接线
### 1. `components/SettingsTab.ets`
- `setArt(icon)` 映射新增 6 条：🔠→ui_display、🌡→ui_thermo、📖→ui_book、🖼→ui_picture、🧩→ui_layout、🍮→ui_jelly；
- 7 处卡片标题行 `Text('emoji')` → `Image(this.setArt('…')).width(Space.xxl).height(Space.xxl).objectFit(ImageFit.Contain)`：`accentPicker` 🎨（→ui_palette）、`displaySizePicker` 🔠、`colorTempPicker` 🌡、`paperPicker` 📖、`bgModePicker` 🖼️、`homeLayoutPicker` 🧩、`iconFormPicker` 🍮；
- 同文件 `AiDiagCard.build()` 标题行 🤖 → `Image($r('app.media.ui_robot'))`；
- 仍保留的排版符号（非 pictograph）：✦ 装饰星、✓ 选中勾、⚠️ 失败提示（都是文字语义符号，不是可替换的图标）。
### 2. `components/GamesTab.ets`
- 连胜胶囊 🔥 → `ui_flame` 19vp（`Row space 3` 内）；
- 「随机来一局」 🎲 → `ui_dice` 22vp；
- 「按喜好挑游戏」 🎛️ → `ui_gamepad` 22vp；
- 游戏卡片连胜角标 🔥 → `ui_flame` 14vp；
- 搜索框 🔍 → `ui_search` 19vp、opacity 0.75、accessibilityLevel no；
- 清空按钮 ✕ 与 ✓ 等排版符号保留。
### 3. `components/Common.ets`
- 卡片徽章 🏆（极小屏）→ `ui_trophy` 14vp；
- 卡片连胜角标 🔥 → `ui_flame` 14vp；
- 今日已玩 ✓ 保留。

## 三、门禁与自检
- `tools/check_icon_images.py` 扩展：SettingsTab 必须引用 8 个位图（ui_palette/ui_robot/ui_display/ui_thermo/ui_book/ui_picture/ui_layout/ui_jelly）且资源存在；SettingsTab 禁止 `Text('🎨'/'🤖'/'🔠'/'🌡'/'📖'/'🖼️'/'🧩'/'🍮')`；GamesTab 必须引用 ui_flame/ui_dice（ui_gamepad/ui_search 原有）并禁止 `Text('🔥'/'🎲'/'🎛️'/'🔍')`；Common 必须引用 ui_trophy/ui_flame 并禁止 `Text('🔥'/'🏆')`；
- `tools/selfcheck_ai_guardrails.py` 新增 RC771 检查：6 枚新图标精确字节数 + SHA-256 + 384×384 PNG 头 + PROVENANCE 条目一致；SettingsTab 7 处 `Image(this.setArt('…'))` + AiDiagCard ui_robot + setArt 6 条新映射 + 无 emoji 字形；GamesTab / Common 引用与禁令；横幅更名 **`RC771_GUARDRAIL_SELFCHECK PASS 113/113`**；
- `python -X utf8 tools/check_all.py`：**GATES PASS 51/51**。

## 四、构建与验证
- 构建：`out/run_build771.cmd`（WMI 后台，避免 cua 超时杀进程树）；hvigor `assembleHap --no-daemon --max-workers=1`；结果 `BUILD SUCCESSFUL in 2 min 23 s 405 ms`（CompileArkTS 1 min 21 s 235 ms，CompileResource 8 s 604 ms，19 executed / 14 up-to-date）；
- 最终包：`release/onemore-2.1.0-rc771-debug-signed.hap`，899,940,689 B（sha256 `99dc31021665452ffccb9c57d874e20ffdcdf844f3f0bcc533f464970c1e41e4`）；
- GATES 51/51、RC771_GUARDRAIL_SELFCHECK 113/113（实测）。
- 真机：**真机通过（onemore8，guest RAM 3072，zh 浅色 + 3 张深色）**：最终包 `hdc install` 成功（`install bundle successfully`，30 秒内）；`out/verify/rc771_layouts/` 17 张首页场景全部 brand=true / 提示命中：

  v_classic 1,522,736 · v_jelly 1,485,421 · v_sharp 1,556,768 · v_seal 1,452,282 · v_pill 1,540,132 · lanes_classic 1,487,685 · lanes_jelly 1,604,835 · honey_classic 1,766,472 · honey_jelly 1,904,314 · grav_classic 1,903,151 · grav_jelly 1,857,908 · grav_right 1,850,919 · grav_leftup 1,986,538 · dark_gravity_jelly 2,147,818 · dark_honeycomb 2,263,978 · dark_lanes_jelly 1,763,553 · settings_cards 479,825

  - 设置页：`rc771_settings_cards.png`（479,825 B）实拍「首页布局」= `ui_layout`（2×2 + 菱形）、「图标形态」= `ui_jelly`（果冻轮廓），命中 8 个文案（首页布局/图标形态/竖列/横列/蜂窝/陀螺仪/果冻 Q 弹/跟随界面形状）；
  - 设置页滚动实拍 `rc771_set_0..13.png`：`rc771_set_1.png` 见主题色 `ui_palette` + 局域网 `ui_globe`；`rc771_set_4.png` 见显示大小 `ui_display`（AA + 滑杆）、屏幕色温 `ui_thermo`、阅读模式 `ui_book`；`rc771_set_5.png` 见背景图主题 `ui_picture`、首页布局 `ui_layout`、图标形态 `ui_jelly`；`rc771_set_12/13.png` 见 AI 诊断 `ui_robot`；
  - 首页实拍（`rc771_grav_classic.png` 等）：连击 chip 火焰 `ui_flame`、随机来一局 `ui_dice`、按喜好挑游戏 `ui_gamepad` 全部为位图；
  - `grav_jelly`：驱动第二遍 screenCap 回传 0 字节，按相同 `--ps layout gravity --ps iconForm jelly --ps tilt 0,1` 手动重拍成功（1,857,908 B，SHA-256 `86b326ed686ff18c…`），见 `manual_grav_jelly.json`；`summary_shots.json` 17/17 全部 ok。

## 五、遗留
1. 真机仅 zh 浅色 + 3 张深色；13 新键 × 30 语已入字典未逐语实拍；深色/大字/RTL 未逐语核验；`--ps tilt` 注入验证了重力方向，真实 GRAVITY 传感器方向仍需实机确认；
2. 游戏内部仍有语义符号 emoji（棋子/图标指示如 🔴🟡、棋盘标记等）与游戏内文案图标，它们属于游戏画面符号而非设置/入口图标，暂不替换；
3. StatsTab 空态 🌱、桌件 `StatsCard` 小火焰 🔥、LanLobby 房间行 📶 等少量残留可下一批生图/复用位图；
4. 2×2 网格 `ui_layout`、果冻 `ui_jelly` 等仅以 384px 缩到 26vp 显示；深色主题下的观感未真机实拍（深蓝灰底 #2E3548 与既有 ui_* 相同）。
