# RC772 补记：真机实拍「有数据后的统计页」动态图标区 —— ui_clock / ui_gamepad / ui_trophy 位图与 gico 原画全部生效

> 2026-12-28 第 47 轮｜零代码、零构建，HAP 不变（onemore_fold 上为 RC774 验证瘦身副本，StatsTab 代码与 RC772 最终包一致）。RC772 把 StatsTab 的动态图标参数与 `g.icon` 游戏图标改为位图/gico 原画，但当轮设备 0 局、只拍到空态（ui_sprout）；本轮真实玩一局游戏产生数据后实拍验证有数据后的动态区。

## 一、操作过程（onemore_fold，zh 浅色，折叠屏 2224×2496）
1. 启动 App：`aa start … --ps lang zh --ps theme light --ps gameId rps` → 「石头剪刀布」（普通档，先赢 3 盘者胜）；
2. 连续点按「石头」按钮走完整局：最终 **你 1 : 3 电脑**，结算浮层解锁成就「🌱 初次开局」「🐦 早起鸟」；点「返回列表」→ 点底部「统计」→ 向上滚动到近 7 天 / 最近玩过的 / 玩得最多的区；
3. 实拍两张（`out/verify/rc772_stats/`，已目视）：`rc772_stats_recent.png` **2,254,659 B**、`rc772_stats_top.png` **3,163,671 B**。

## 二、目视结果（逐项核对 RC772 改动）
- 统计页**四宫格**：`玩了多久` 图标 = **`ui_clock`**（深蓝灰底白色时钟位图，不再是 ⏱️ emoji 闹钟）；`玩过几款` 图标 = **`ui_gamepad`**（不再是 🧩 emoji 拼图）；`通关了` ui_trophy、`一共玩了` ui_target 保持位图；顶部 chips（连胜/最长/今天玩了 1 局/收藏）全部位图；
- **近 7 天**三行：`今日` = ui_clock、`通关率` = ui_target、`最常玩` = ui_gamepad（`recentRow` 的 `Image(this.chipArt(icon))` 生效；值为「石头剪刀布 · 1 局」）；
- **分区标题**：`近 7 天` 前的 📊 保持彩色小图标（原本即图片/装饰）；`最近玩过的` 左侧 = **`ui_clock`** 位图、`玩得最多的` 左侧 = **`ui_trophy`** 位图（`sectionHeader` 不再把 🕐/📈 emoji 拼进标题）；
- **游戏图标**：`recentCard`（最近玩过的横滑卡）与 `rankRow`（玩得最多的榜）都显示 `gico_rps` 原画（紫色圆角底 + 拳头插画，与首页游戏卡一致；不再用 `Text(g.icon)` emoji）；
- 数据核对：一共玩了 **1 局**、今天玩了 **1 局**、玩过几款 **1/437**、近 7 天 1 局 / 今日 54 秒 / 通关率 0% (0/1) / 最常玩 石头剪刀布 · 1 局；成就 2/143（初次开局、早起鸟）。

## 三、尚未真机展示的 RC772 小项（如实）
- `litBadges` 成就徽章 chip 行（`Image(iconOf(g.id))` 16vp）：本轮滚动止于「玩得最多的」榜，未把徽章行滑入视口截图；仍为代码+构建+自检级验证；
- `LanLobby` 房间行 `ui_globe`（需同网段另一设备开房）、桌件 `StatsCard` 的 `ui_flame`（需把服务卡片加到桌面）仍为代码+构建级验证；
- 这三项与本节外其余 RC772 改动（设置页 8 图标、星标 ⭐→ui_star、首页卡片徽章 🏆/🔥 等）不冲突，用户可见主路径已全部有真机证据。

## 四、收尾
- 模拟器 onemore_fold 已停（freeMB 3753）；证据 `out/verify/rc772_stats/`（2 张 PNG + `rc772_stats_dynamic_meta.json`）；
- 磁盘 C 16.30 GB / D 13.56 GB 可用，均低于 20 GB 报告线。
