# RC809：旧图标全量豆包水彩替换 —— 437 款 gico 重绘为原创水彩 · 256 RGBA + tint/PROVENANCE（第 97 轮）

> 2027-01-01 第 97 轮｜**最终包 `release/onemore-2.1.0-rc809-debug-signed.hap` 1,103,187,749 B（1052.08 MiB，较 RC808 +52,621,351 B）/ SHA-256 `9a9d29027404c42192e0f2614f2c47f65661baf4104f1f223573c8a8e83889f7`**；**457 款 / 32 语 / 52 道门禁**；`GATES PASS 52/52`（GAMEICONS：457 张 256×256、重复哈希 0）；`RC804_GUARDRAIL_SELFCHECK PASS 146/146`；437 个旧扁平/emoji 风图标全部替换为豆包 CLI 原创水彩（8 并发 437/437 成功、0 失败、0 额度错误）。

## 一、背景（奥森 2027-01-01 指出）

- 奥森：「我发现还有很多图标是 emoji？？不是都说了全换成豆包 CLI 生成的图嘛」
- 审计确认：457 个 `gico_*.png` 仅 20 款新游戏（rc775/776/778/782/784/789–rc806）有豆包水彩 PROVENANCE；437 个旧图标仍为早期扁平/emoji 风程序化图（总 14.7MB；ludo 1.7KB、one_more_run 2.0KB、the_green 3.4KB、356 个 10–30KB）。

## 二、流水线（`D:\work\out\icon_refresh\`）

- 目录：`catalog.json`（457 款 id/中文名/英文名/标语/分类/emoji/是否豆包）；`legacyIds` 437；`batch_1..6.json` 分配；`PROMPT_SPEC.md` 规范。
- **提示词**：6 路只读子代理按批次写每款专属英文水彩提示词（72+73×5=437；169–215 词；统一结构：手绘水彩游戏图标 → 居中主体 1 个清晰意象 → 水彩背景 → 配色/粗圆墨线故事书风 → 48px 可读 → No text/letters/words/numbers/watermark/logo/signature/third-party IP/human faces → 1024×1024 保存到 `jobs/<id>/<id>.png`）；全部校验 JSON/键集合/保存指令 0 问题。
- **并发生成**：`pool.py 8`（Node `run.cjs -C jobs/<id> -p prompt --permission-mode always_allow --output-format json`；8 并发、360s 超时、失败重试 1 次、额度熔断检测、断点续跑）。结果：**437/437 成功**（25 测试/数学批 + 412 全量池；`POOL DONE done=412 failed=0 quotaFail=0`；仅 1 次 `vector_dot_product rc=3` 自动重试成功；单张约 54–140s，8 并发约 96–140s）。原始 1024 PNG 2.6–3.2MB 留在 `jobs/<id>/`。
- **处理**：`process_icons.py`：RGBA→白底合成→圆角 224/1024（4× 超采样遮罩）→ `src/<id>.png` 1024（保留 out/）、`gico/<id>.png` 256 RGBA optimize、环形采样（0.40/0.44/0.47×72 向 alpha>180 均值）得 tint、`meta/<id>.json`。437 张 staged gico：118,600–169,779 B，中位 150,042 B，总计 62.2MB（原 14.7MB），重复哈希 0。
- **目检**：15 张 6×5 联系表（`sheets/sheet_01..15.jpg`）+ 12 个可疑图标高分辨率复核（`sheets/zoom_check.jpg`）；**发现 `shape_shifter` 出现可读字母 L/S/T → 重写提示词（纯几何抽象形状 + Absolutely no letters）重生成 v2**，复检通过；其余疑点（sudoku/battleship/modulo_clock/crossword/word_search/word_ladder_step/spelling_sprint/chalk_and_talk/letter_cancellation/letter_frequency_scan/quick_math）均为点阵/抽象符号/空白格，无文字/水印/人脸/第三方 IP。
- **应用**：`apply_accepted.py --all` → 备份旧 437 图标至 `out/icon_refresh/legacy_backup/` → 复制 `gico/<id>.png` 到 `media/gico_<id>.png` → 更新 `IconTint.ets` 437 个 case（457 cases 保持）→ 写 `assets/rc809_icons/<id>/PROVENANCE.json`（prompt/raw/src/gico/tint/哈希/复核说明）+ `assets/rc809_icons/MANIFEST.json`（437 条）+ README。**仅提交 256 gico + PROVENANCE/MANIFEST；raw/src 1024 保留在 `D:\work\out\icon_refresh\{jobs,src}`（约 1.9GB），避免仓库与推送膨胀。** 原 20 个豆包图标保持不变。

## 三、构建与验证

- 构建 `BUILD SUCCESSFUL`（outputs 18:51:00 签名完成，CompileArkTS 复用缓存 + 资源重打包）；HAP **1,103,187,749 B（1052.08 MiB，+52,621,351 B vs RC808）/ sha256 `9a9d29027404c42192e0f2614f2c47f65661baf4104f1f223573c8a8e83889f7`**；outputs 2,228,935,307 B 已删；迷你验证包 152,863,173 B sha256 `24470215727d40a110199c0f7e1ed4fcf1e4b2a317ca4b9bd3954b087e80b600`（kept 630/dropped 290/droppedMB 905.8）仅模拟器验证后删。
- 门禁/自检：`GATES PASS 52/52`（`check_game_icons.py`：游戏 457 / 图标 457 / GameIcons case 457 / 规格 256x256:457 / 重复哈希 0 → GAMEICONS PASS）；`RC804_GUARDRAIL_SELFCHECK PASS 146/146`；日志 `out/verify/rc809_gates.log`、`out/verify/rc809_selfcheck.log`。
- 真机（onemore_fold，1024MB 临时配置，收尾恢复 3072/4）：首次因 C 盘可用 10.33GB < 模拟器启动要求 12GB 两次失败（ErrorCode 00801002 `No enough space to start Emulator`）；随后把自有测试 AVD `onemore_fold`（2,040.3MB，robocopy 校验 diff=0）搬到 `D:\work\emulator\onemore_fold` 并在原路径建目录联接（junction），C 盘回升到 **12.4GB**；**补拍成功**：迷你验证包 152,863,173 B（sha256 `24470215727d40a110199c0f7e1ed4fcf1e4b2a317ca4b9bd3954b087e80b600`）`hdc install -r` 后冷启 137s；`out/verify/rc809/home_default_01.jpeg`（默认竖列浅色 zh 首页：全部/棋类/经典/逻辑/数学 分类缩略图与宝石迷阵、打砖块、弹珠消、跳棋、复合连线、四子棋卡片均为新水彩图标）、`tilt_jelly_01/02.jpeg`（`layout gravity iconForm jelly tilt 0,1`，`TILT_RENDER n=457 chunks=10`、`TILT_SLEEP n=457 pumps=27 writes=27 steps=367`，457 个新水彩图标堆叠于重力地板）；目检无文字/水印/人脸。迷你包验后删除；已清理自己产出的 C 盘旧日志/崩溃包/hdc.log 共 352 MB（记账 `C:\dsh-work\cleanup-20270101-rc809.json`）。

## 四、遗留与下一步

- 补拍说明：应用内截图（19:10–19:14）为补拍，补记于真机段落；C 盘现 12.4GB（已迁 onemore_fold 至 D 盘 junction），仍 <20GB 需报。
- 437 张均为 AI 原创水彩，仅抽检 12 个高风险图做高分辨率复核；其余 425 张经 160px 联系表目视（无显眼文字/水印，但极小字/细节仍可能有个别瑕疵；后续可再抽查/重生成不满意项）。
- `shape_shifter` v1 已备份 `jobs/shape_shifter/shape_shifter_v1_letters.png`；重生成 v2 已应用。
- raw/src 1024 未入库（out 目录保留）；PROVENANCE 记录 raw/src 哈希；如需重出 256 可用 out/icon_refresh/jobs 重跑 process_icons。
- 新方向待办不变（星球/地图图标模式、周/月/年复盘、厂商 UI 风格皮肤、陀螺仪真实传感器/Pinch/性能优化等）；**2027-01-05 晚饭前**把 v2.1.0 最终正式包放 HP 桌面（不提前、非迷你包）。
