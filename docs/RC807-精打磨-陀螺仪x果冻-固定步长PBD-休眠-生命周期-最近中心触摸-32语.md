# RC807：精打磨 · 陀螺仪主界面 × 果冻图标 —— 固定步长 PBD 物理 · 休眠 · 生命周期暂停 · 最近中心触摸 · 果冻规格统一 · 32 语（第 95 轮）

> 2027-01-01 第 95 轮｜**最终包 `release/onemore-2.1.0-rc807-debug-signed.hap` 1,050,519,573 B（1001.86 MiB，较 RC806 +57,739 B）/ SHA-256 `7a36f3684085429bbb9c3a5f4ab04e9b82177af014a4bde979c4a8b449dc5c60`**；构建 `BUILD SUCCESSFUL in 1 min 54 s 160 ms`（增量：CompileArkTS 50 s 840 ms / PackageHap 16 s 192 ms / SignHap 31 s 282 ms）；**457 款 / 32 语 / 52 道门禁**；`RC804_GUARDRAIL_SELFCHECK PASS 145/145`；新增 TiltPhysics Node 自测 12/12（门禁 52）；真机 onemore_fold 验证：zh 浅色完整链路（休眠零写入 / 最近中心命中开局 / 切页暂停 / 筛选复用）+ en 浅 / zh 深 / ar 深 RTL / 左倾 −1,0 / 非果冻 classic 全 PASS；32 语浅色矩阵 **浅色 32/32 + 深色 32/32 全过**（`gyro_matrix.py light/dark`，每语 quick 探针：本地化 hint 命中 + `TILT_SETUP n=457 token=16 tray=… jelly=true reused=0 created=457` + `TILT_SLEEP` + `TILT_STAT … sleeping=true` + 截图 ≥472KB；浅 32/32、深 32/32 共 64 语次 0 失败；托盘高度随提示行高：712×215 ×24、712×206 ×2、712×204 ×3（ar/fa/ur）、712×209 ×2（hi/mr）、712×208 ×1（he）；浅色截图合计 15,745,270 B、深色 16,079,272 B；全部探针+矩阵共 79 张 jpeg / 36,589,296 B；矩阵 json `out/verify/rc807/matrix_light.json`、`matrix_dark.json`）。

## 一、背景与目标（奥森 2027-01-01 指示）

- 奥森 2027-01-01：**进入精打磨阶段**，优先打磨首页「陀螺仪（重力堆叠）」主界面，尤其选了「果冻形态」时；新游戏可先放一放；**2027-01-05 晚饭前**把 v2.1.0 最终正式包放到 HP 桌面（不提前；最终包与模拟器迷你验证包严格分开）。
- 只读审计报告 `D:\work\out\polish_plan\gyro_jelly_audit.md`（395 行）列出 15 条分级缺陷与 3 个切片；本轮落地切片 1（物理内核 + 生命周期）与切片 2 的核心（陀螺仪×果冻视觉/交互统一）：
  - P0-1 物理不收敛、重合、沸腾 → 固定 1/120s 子步 PBD + 12 次迭代 + 贴墙/重力休眠；
  - P0-2 `setup()` 重建 TiltBody 但 ForEach 同 key 不重建 → 冻结 → 按 id 复用 TiltBody；
  - P0-3 切 Tab/进游戏/退后台后 33ms 定时器与传感器不停 → curTab/homeVisible/appForeground 观察源启停；
  - P0-4 触摸热区 24vp、重叠、无名称、读屏不可达 → 根层最近中心命中（≥30vp）+ 按住 0.15× 慢速 + 名称胶囊 + 按下置顶 + accessibilityText；
  - P0-5 陀螺仪×果冻是缩水版（3 层无点/边/影/不对称、面积不守恒、帧率相关、无按压回弹）→ 统一 `IconForm.jellyRadii`、半透明厚边、稀疏反光点与投影、PBD 冲击驱动的面积保持弹簧（含欠阻尼过冲）、按下 1.12/0.893 平压；
  - P1-2 帧率依赖/低帧率时间膨胀 → 固定子步累加器（30/60/120/10fps RMSD 0）；
  - P1-1 物理半径 vs 视觉尺寸 & 边界裁切 → 碰撞直径 0.94×token、墙体余量 1.34r、`tokenFor()` 12–46 且网格拟合；初始铺排间距 1.07×token + 确定性微抖动（首帧零重叠/零裁切，破对称）。

## 二、物理内核 `core/TiltPhysics.ets`（542 行 / 20,564 B / sha256 `ce7a171ad0d3356c1ca4bae1cc2ac20b3c69bd73f0c99be98fe269822ce81a04`）

- **常量**：`TP_H=1/120`、`TP_ITER=12`、`TP_MAX_SUB=14`、`TP_WALL_PAD=1.34`、`TP_SCATTER_PAD=1.07`、`TP_AMP_JELLY=0.24`、`TP_AMP_SOLID=0.10`、`TP_QMAX=0.85`、`TP_QMIN=-0.22`、`TP_SLEEP_SPEED=11.5`、`TP_SLEEP_Q=0.012`、`TP_SLEEP_TIME=0.45`、弹簧 `K=320/C=19`（欠阻尼过冲约 13%）。
- **积分与求解**：每子步保存预测前位置 → 外力（重力 g=2600 + 指数阻尼）预测 → 空间哈希（格边长 2r）→ 12 次 Gauss-Seidel 位置投影（PBD）→ 墙体位置约束（用含最大挤压拉伸的余量 m=r×1.34，绝不裁切）→ 速度由位移反推 `v=(x-prevX)/h`（接触粒乘接触阻尼 keepV：果冻 0.72 / 非果冻 0.86）→ 果冻弹簧与形变 → 休眠判定。
- **圆心重合**：`d²≤1e-8` 用索引哈希确定性方向（cos/sin）分开，绝不跳过。
- **贴墙对称破缺**：同侧墙内近水平/垂直重叠时向内抬升一粒（ov×0.35），避免 20 粒挤 18 位的一维死挤；叠加铺排抖动从源头破对称。
- **休眠/唤醒**：速度 <11.5 vp/s 且 |sq|<0.012、|sqv|<0.35 持续 0.45s → `sleeping=true`，速度/形变清零；重力方向变化（点积差²>0.0016）、`kick()`、`wake()`、`setMode()`、`setup()` 唤醒；休眠时 `step()` 直接返回 `moved=false`（UI 零写入）。
- **面积保持形变**：`sq` 二阶弹簧（冲击注入 `min(0.85, av/1100)`）；`f=1−amp·sq`，主冲击轴压缩、垂直轴拉伸 `1/f` → `sx·sy≡1`；滚转角由 vx 与果冻 wobble 组成。
- **密度与尺寸**：`TiltPhysics.tokenFor(count,w,h)`：`floor(sqrt(w*h*0.70/(count*0.866)))` 夹取 10..46 并循环校验六方网格是否装下（实测 360×520×457 → 18vp；712×215×457 → 16vp；筛选后 56 款 → 41vp）。碰撞半径 `r=0.47×token`（果冻贴合约 6% 的可视重叠，外观更「贴在一起」）。
- **接口**：`setup/setMode/scatter/wake/kick/step` 保留原名；新增公开 `sleeping/quiet/acc/moved/stepsTotal/jellyMode/amp/mu/bounce/soft/sqx/sqy/sqAxis/imp` 等。

### TiltPhysics Node 自测 `tools/tilt_selftest.cjs`（248 行 / 10,328 B / sha256 `b765645f886f55e8c1e3c78f3bce67ea3a78b165fe3c9bdc7d9c7da1caa79eba`）

- 直接读取 `.ets` 去类型后在 Node 执行；**TILT_SELFTEST PASS 12/12**；已接入第 52 道门禁 `tools/check_tilt_selftest.py`（`TILTPHYS PASS TILT_SELFTEST PASS 12/12`）。
- 关键实测（本机 i7-5600U / Node 26）：
  - T1 20 组（4 托盘 × 5 数量 × 果冻/非果冻）：初始零重叠、零裁切、零初速；
  - T2 457 粒 360×520 30fps 10s：果冻 token=18 / rr=16.92 / 199 步休眠 / maxPen 3.48% / peakSq 0.35 / areaErr 0.00000 / KE 0 / 计算 451ms；非果冻 230 步休眠 / maxPen 4.03% / peakSq 0.38 / areaErr 0.00000 / 351ms；
  - T3 其它托盘 457 果冻均休眠：360×380 maxPen 1.93% / 320×260 1.94% / 800×600 1.71%；
  - T4 30/60/120/10fps 斜重力 4s：位置 RMSD 0.0000，步数 469/469/469/469；
  - T5 面积保持 + 回弹过冲（负 sq）+ 再次休眠（kick 后 22 帧）；T6 休眠后重力转左唤醒并滚向新底（meanX 183.3→137.0）；T7 确定性 RMSD 0；T8 休眠后 step 不再推进（moved=false, stepsDelta 0）；
  - T9 457 粒 10s 耗时 208ms（0.69ms/帧，PBD 固定子步在 30fps 下）。

## 三、首页 `components/HomeFields.ets`（819 行 / 28,111 B / sha256 `73549d22b5bb51add60dbcd0d0b933a518bde16cf96c7c47a25e145343f6b822`）

- **TiltBody** 新增 `@Track z`（按下置顶）与 `@Track pressed`（按压形变）；保留 `id/x/y/sx/sy/ang`。
- **TiltToken**：果冻用 `IconForm.jellyRadii(side)` 不对称四角（`private corner(): BorderRadiuses`）替代旧统一 46%；底板加 0.8–1.2vp 半透明厚边；`side≥28` 时加右下反光点与柔和投影（稠密 457 粒省节点）； pressed 时 scale×1.12/0.893；`.zIndex(body.z)`；`.accessibilityText(displayName)` + `.accessibilityLevel('yes')`；保留 `onClick` 并加 400ms 触摸屏蔽窗 `TiltTouchGuard.lastTouch`（读屏/TV 回车可用）。
- **GravityField 生命周期**：`@StorageProp('curTab'/'homeVisible'/'appForeground') @Watch('onActiveChange')` → `syncActive()` 启停 `setInterval(33ms)` 与 `sensor.on/off(GRAVITY)`；`canRun()=alive && tab===0 && homeVisible && appForeground`；日志 `TILT_VIS active=1/0 reason=appear|watch|disappear tab=…`。
- **setup 复用**：按 id 在旧 `bodies` 中查找并复用旧 TiltBody 实例（更新 x/y/sx/sy/ang/pressed），只对新增 id `new TiltBody()`；日志 `TILT_SETUP n=… token=… tray=… jelly=… reused=… created=…`。
- **触摸**：根 Stack `.onTouch`（`beginPress` 最近中心，命中半径 `max(30, half+12)`；Down 0.15× 慢速、置顶、名称胶囊、`Haptics.tick()`、`TILT_PRESS id=… d=… n=…`；Move >12vp 取消；Up 未取消则 `onOpen`）；名称胶囊顶部居中（深色半透明底白字，`hitTestBehavior(None)`）。
- **泵**：`pump()` 固定采样 `this.ids.join(',')`/尺寸键 → setup；果冻切换 `TILT_MODE`；`phys.step(dt*slow, gx, gy)`；仅 `phys.moved` 时写 @Track；`TILT_WAKE reason=gravity`、`TILT_SLEEP n=… pumps=… writes=… steps=…`；每 90 泵 `TILT_STAT tab=… active=… pumps=… writes=… steps=… sleeping=… n=… slow=…`。

## 四、接线与规格统一

- `pages/Index.ets`（803 行）：`aboutToAppear` 写 `homeVisible=true`/`appForeground=true`/`curTab=this.current`；`onPageShow` 置 true；新增 `onPageHide` 置 false（router.pushUrl 覆盖首页）；Tabs onChange 既有写 `curTab`。
- `entryability/EntryAbility.ets`（565 行）：`onForeground` 置 `appForeground=true`；`onBackground` 置 false。
- `components/GamesTab.ets`（3,253 行）：`effLayout()` 增加 `Tv.on()` 回退竖列（无触摸陀螺仪不可用）。
- `core/IconForm.ets`（131 行）：`radiusForSize('jelly')` 48%→46% 与 jellyRadii 首角一致；注释如实说明果冻贴合仅在陀螺仪物理生效、其他布局维持网格间距。
- `components/IconFace.ets`（272 行）：果冻底板/厚边改用 `corner()`（IconForm.jellyRadii），删除 blobR 统一 46% 旧实现。
- `components/SettingsTab.ets`（3,322 行）：果冻设置预览用 `IconForm.jellyRadii(22)` 四角（与运行一致）。
- `core/IconTint.ets`（468 行）：头注释 442→457 款（仅注释）。
- **零新增 i18n 键**：全部复用既有 32 语键（`倾斜手机，图标滚向低处` 等）与游戏本地化名称；无占位符/字典变更。

## 五、构建与归档

- **构建 #1（成功，增量）**：`BUILD SUCCESSFUL in 1 min 54 s 160 ms`（CompileArkTS 50 s 840 ms；PackageHap 16 s 192 ms；SignHap 31 s 282 ms）；HAP **1,050,519,573 B（1001.86 MiB，+57,739 B vs RC806）/ sha256 `7a36f3684085429bbb9c3a5f4ab04e9b82177af014a4bde979c4a8b449dc5c60`**（certutil 独立复核一致）。
- `entry/build/default/outputs` 2,123,585,776 B（4 文件：signed 1,050,519,573 / unsigned 1,050,016,195 / pack.info 1,009 / sourceMaps.map 23,048,999）已删。
- 迷你验证包 `out/rc807_mini_verify.hap` **100,217,160 B / sha256 `069de563363e633cdb0aeae57df3e27045f976f25dda5077573ae3ad06b1c665`**（kept 630 / dropped 290 / droppedMB 905.7）仅用于模拟器验证，验后已删；**最终包与迷你包严格分开，release 最终包未用于模拟器安装**。
- 构建日志：`D:\work\one-more\.hvigor\outputs\build-logs\build.log` 2027-01-01 14:27:26。

## 六、真机验收（onemore_fold 无窗口模拟器）

- **启动波折**：第一次以 config 3072/4 启动时，宿主可用内存一度仅 521MB，模拟器内核 14:33:34 panic（kernel sysrq triggered crash）未开机；处置：config 临时改 `hw.ramSize=1536` / `hw.cpu.ncore=4`（备份 `config.ini.bak-before-rc806-20270101` 保留），重启后 **冷启 254s** 开机。收尾恢复 `hw.ramSize=3072` / `hw.cpu.ncore=4`。
- 迷你包安装后（探针 `out/verify/rc807/gyro_probe.py`；记录 `gyro_device.json`；启动参数 `--ps layout gravity --ps iconForm jelly --ps tilt 0,1 --ps lang … --ps theme …`）：
  - **zh 浅色 full（全链路）**：`hint_found=true`；`TILT_SETUP n=457 token=16 tray=712x215 jelly=true reused=0 created=457`；`TILT_SLEEP n=457 pumps=15 writes=15 steps=206`；静置两帧 `TILT_STAT pumps 90→180 sleeping=true，steps 206→206 writes 15→15`（零写入零步进）；触摸 `[1112,2134]` → `TILT_PRESS id=pyramid d=10 n=457` → `opened=true`（最近中心命中开局）；`TILT_VIS active=0 reason=watch tab=0`；点 `‹` 返回 → `TILT_VIS active=1 reason=watch tab=0`、`back_hint=true`；切「统计」→ `TILT_VIS active=0 reason=watch tab=1`，隐藏 4.2s 内 `TILT_STAT` 增长 **0**；切回「游戏」→ `active=1 reason=watch tab=0`，`TILT_STAT` 恢复 +1；筛选「棋类」→ `TILT_SETUP n=56 token=41 tray=712x215 jelly=true reused=56 created=0`（复用旧 TiltBody 不冻结）；切回「全部」→ `TILT_SETUP n=457 token=16 reused=56 created=401`。
  - **en 浅色**：hint `Tilt your phone — icons roll downhill` 命中；sleep steps=206；静置 steps 206→206 / writes 15→15。
  - **zh 深色**：hint 命中；sleep steps=206 pumps=16 writes=16；静置 206→206 / 16→16。
  - **ar 深色 RTL**：hint 命中；tray=712x204（阿语提示行高不同）；sleep steps=222 pumps=16 writes=16；静置 222→222 / 16→16；截图 RTL 镜像正确、底部三标签正确。
  - **zh 左倾（tilt=-1,0）**：sleep steps=479 pumps=35 writes=35；静置 479→479 / 35→35；截图 457 图标堆到左壁、右半清空，确认重力方向响应。
  - **zh 非果冻 classic（iconForm=classic）**：`TILT_SETUP jelly=false token=16`；sleep steps=171 pumps=13 writes=13；静置 171→171 / 13→13。
- **截图目检（Lead）**：`gyro_zh_light_b.jpeg`（483,263 B）、`gyro_en_light_b.jpeg`、`gyro_zh_dark_b.jpeg`（495,039 B）、`gyro_ar_dark_b.jpeg`（483,175 B）、`gyro_zh_tilt_left_b.jpeg`（479,260 B）、`gyro_zh_classic_b.jpeg`（487,539 B）等：457 个果冻图标呈不对称大圆角＋顶部高光＋厚边，紧密贴合无裁切；深浅色与 RTL 可读；左倾方向正确；非果冻 classic 排布正常。
- **32 语浅色矩阵**（`gyro_matrix.py light`，每语 basic 探针：hint 命中 + `TILT_SETUP` + `TILT_SLEEP` + 静置两条 `TILT_STAT` steps/writes 不变）：**浅色 32/32 + 深色 32/32 全过**（`gyro_matrix.py light/dark`，每语 quick 探针：本地化 hint 命中 + `TILT_SETUP n=457 token=16 tray=… jelly=true reused=0 created=457` + `TILT_SLEEP` + `TILT_STAT … sleeping=true` + 截图 ≥472KB；浅 32/32、深 32/32 共 64 语次 0 失败；托盘高度随提示行高：712×215 ×24、712×206 ×2、712×204 ×3（ar/fa/ur）、712×209 ×2（hi/mr）、712×208 ×1（he）；浅色截图合计 15,745,270 B、深色 16,079,272 B；全部探针+矩阵共 79 张 jpeg / 36,589,296 B；矩阵 json `out/verify/rc807/matrix_light.json`、`matrix_dark.json`）。

## 七、门禁与自检

- `python tools/check_all.py` → **GATES PASS 52/52**（新增第 52 道「陀螺仪物理」`check_tilt_selftest.py`；总览同步门禁数 51→52 已更新）；日志 `out/verify/rc807/gates.log`。
- `python tools/selfcheck_ai_guardrails.py` → **RC804_GUARDRAIL_SELFCHECK PASS 145/145**（RC770 TiltPhysics 断言串更新为 PBD 新实现；新增 RC807 守卫块：TiltPhysics 新常量/API、HomeFields 生命周期/复用/触摸/胶囊/无障碍/果冻规格、IconFace/Settings 统一、Index/EntryAbility/GamesTab/IconTint、测试与门禁存在）；日志 `out/verify/rc807_selfcheck.log`。
- ArkTS 检查：9 个修改文件 `arkts_check` 0 errors / 0 warnings（改造过程中 1 次通过）。
- i18n：零新增键、零文本改动；既有 32 语门禁（占位符/覆盖/归属/卫生/标题）全部 PASS。

## 八、文档同步

- 新增本文件 `docs/RC807-精打磨-陀螺仪x果冻-固定步长PBD-休眠-生命周期-最近中心触摸-32语.md`；
- `README.md`（RC807 最新可安装包；RC806 标历史）；`docs/2.1.0-交付总览-20261214.md`（最新包/SHA/体积；新增 RC807 行；门禁 52）；`docs/2.1.0-最终验收-20261209.md`（RC807 补记）；`交接-当前状态.md`（第 95 轮）；指标 `out/verify/rc807/rc807_build_metrics.json`、`rc807_device_metrics.json`。

## 九、遗留与边界（如实披露）

- **真实 GRAVITY 传感器方向/符号未在实体机验证**：本轮全部为 emulator_fold + `--ps tilt` 注入；`sensor.on(GRAVITY)` 代码路径沿用 RC770（当时只做注入验证），需要在真实手机上四向倾斜/平放/快速晃动复核。
- **本轮未做**：长按收藏、碰撞音效/粒子（Haptics 仅在按下 tick 一次，无碰撞限速音效）、果冻空闲呼吸共享 clock（休眠时保持零唤醒，牺牲空闲呼吸）、蜂窝/横列/竖列的间距收紧、非果冻重力场 457 个完整 IconFace 的轻量化、设置页图标形态说明文案改写（需 32 语，未改）。
- **resize/折叠/分屏路径**：筛选变化触发的 `setup()` 复用已真机验证（reused=56 / created=0）；屏幕尺寸变化（onAreaChange）复用逻辑同一入口但未在模拟器触发（竖屏锁定 + 无窗口折叠），需真机/分屏复核。
- **名称胶囊视觉**未截到图（轻点即开局；`TILT_PRESS id=pyramid d=10` 日志证明命中/置顶/慢速逻辑）；建议下一轮用长按/拖动取消路径补拍。
- 拟物边界：457 款在 712×215 托盘时 token=16vp（手机 360×520 自测 token=18vp），密集时图标较小，依赖「最近中心 ≥30vp」命中；更小的物理托盘（<320×260）未在真机覆盖。
- 30 语未母语审校（沿用既有）；未逐皮肤/风格包截图；`onemore_fold` userdata 现为 RC807 迷你验证包；既有遗留不变。
- **2027-01-05 晚饭前**：把 v2.1.0 最终正式包（绝不是迷你包）放到 HP 桌面 `C:\Users\Administrator\Desktop`，不提前；之后继续精打磨其余项。
