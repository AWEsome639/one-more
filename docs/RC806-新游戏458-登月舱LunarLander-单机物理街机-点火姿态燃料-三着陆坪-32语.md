# RC806：新游戏 #458 登月舱 Lunar Lander —— 单机物理街机 · 确定性 Euler 物理 · 点火/姿态/燃料 · 三个着陆坪 ×1×2×3 · 32 语；457 款 / CLASSIC 67

> 2027-01-01 第 94 轮｜**最终包 `release/onemore-2.1.0-rc806-debug-signed.hap` 1,050,461,834 B（1001.80 MiB，较 RC805 +355,825 B）/ SHA-256 `3c71adcd38d91da1899d04ec18c2dbf4b613894082a75a841891863435888d76`**；最终构建 `BUILD SUCCESSFUL in 13 min 51 s 361 ms`（CompileArkTS 12 min 52 s 348 ms；PackageHap 12 s 440 ms；SignHap 19 s 267 ms；第 4 次构建；#3 因图标资源按门禁改名后重建，终版与提交源码逐字一致）；**457 款 / CLASSIC 67 / BOARD 56 / 32 语 / 100 成就 / 51 门禁**；`RC806_GUARDRAIL_SELFCHECK PASS 144/144`；真机 32 语浅色 32/32（492s）+ 深色 32/32（459s）+ zh/en/ar 三探针（点火→熄火→旋转→重开→自由落体坠毁/结算）。

## 一、登月舱 Lunar Lander 规则定稿（本应用明确边界）

- **单机**：玩家驾驶登月舱从 (500,400) 静止开始（角度 0，机头朝上），固定步长 dt=0.05s 确定性 Euler 物理：重力 g=28 向下；点火时沿机头方向推力 T=72（ax=sin(a)·T，ay=cos(a)·T−28），每秒消耗燃料 10；不点火则 vx 不变、vy 每 tick −1.4。
- **操作**：左转/右转每次 ±12°，角度夹取 [−55°, +55°]；点火/熄火切换（无燃料不能点火）；旋转不耗 tick/燃料。**首次点任意控制键才开始计时**（开局暂停在 400 高度，避免未操作就坠毁）。
- **燃料**：上限按难度 140（简单）/110（普通）/80（困难）；燃料耗尽自动熄火并提示「燃料耗尽！」。
- **地形与着陆坪**：崎岖地形高度 `h(x)=18+26·(0.5+0.5·sin(0.021x+0.8))+10·(0.5+0.5·sin(0.057x+2.1))`（18..54）；三个平顶着陆坪：x∈[110,200] ×1、[430,540] ×2、[760,870] ×3（高度 0，绿色）。
- **着陆成功**：触地（y ≤ 地形高度）时 x 位于着陆坪内，且下降速度 −vy ≤ 22、|vx| ≤ 14、|angle| ≤ 12°。
  - 得分 = 100 × 着陆坪倍率 + 柔和度 max(0, round((22 − 下降速度)×2)) + 倾角奖励 max(0, round((12 − |angle|)×1.5)) + 燃料奖励 round(剩余燃料×0.4)。
- **坠毁**：`terrain`（落在崎岖地面）、`speed`（下降太快）、`drift`（水平速度太快）、`angle`（倾角过大）、`bounds`（x<0、x>1000 或 y>600）。
- **日志**：`LUNAR_START diff= fuel=`、`LUNAR_THRUST on=0|1 fuel=`、`LUNAR_ROT dir=l|r angle=`、`LUNAR_LAND pad=1|2|3 vy= vx= angle= fuel= score=`、`LUNAR_CRASH reason= vy= vx= angle= x= y=`、`LUNAR_RESULT success=0|1 score= ticks= fuel=`、`LUNARTEST self=PASS|FAIL groups=8/8 t1=…t8=…`。

## 二、引擎 `GLunar.ets`（456 行 / 25,497 B / sha256 `b882cc34b785b986999fad34b8530fb98caef25a3b7980fef2cb7354c9ff1646`）

- **纯逻辑**：`luPadAt/luRoughH/luTerrainH/luNew/luMake/luClone/luRotate/luToggleThrust/luScore/luStep/luSelfTest`；`LState{x,y,vx,vy,angle,fuel,thrust,running,over,success,winner,pad,score,ticks,reason,diff}`。
- **自测 `LUNARTEST t1..t8`**（真机启动 80ms 后运行；镜像 4ms）：t1 着陆坪边界/地形范围与确定性；t2 三档难度燃料 140/110/80 与初始状态；t3 自由落体 Euler 数值（1 tick vy=−1.4/y=399.93；10 tick vy=−14/y=396.15）；t4 旋转 ±55° 夹取与 36°/0° 推力/油耗数值；t5 燃料耗尽自动熄火与空油箱点火拒绝；t6 三个着陆坪成功着陆与计分（159/259/359、慢/小角度/多油得分更高、倾角 8° 扣分）；t7 五类坠毁 reason（speed/drift/angle/terrain/bounds）；t8 确定性、无输入 107 ticks 坠毁终止、over 状态 no-op。
- **UI**：`@Component export struct GLunar`；`Canvas 332×186vp` 手绘星空（12 星点）、月面地形多边形、三个绿色加亮着陆坪（含浅色高光条）、登月舱（圆舱体+蓝舷窗+橙底灯+支腿，角度旋转，点火时橙/黄双层火焰随 tick 抖动）；HUD **固定高度 3 行**（高度/燃料、垂直速度/倾角、水平速度）避免数值变化引起按钮位移；大按钮「左转 / 点火|熄火 / 右转」（点火中为红底），下方「重开 / 怎么玩▾」；终局显示结果文案并可重开；`setInterval 45ms` 仅在首次操作后启动，`aboutToDisappear` 清理。

## 三、独立参考实现 `lunar_ref.cjs`（子代理交付，零依赖 CommonJS，53,269 B，sha256 `113719c0…09ff`）

- **465 / 465 具名断言 PASS**（`LUNARTEST self=PASS groups=8/8 … assertions=465 failed=0`；t1 63 / t2 55 / t3 39 / t4 69 / t5 46 / t6 84 / t7 56 / t8 53）；规格 t3 半隐式 Euler 精确值 396.15 修正已在报告注明；日志 7 类 12 项正则全部匹配；25 个着陆/坠毁样本得分独立复算全部一致、单调性成立。
- **1000 局无输入自由落体**：全部坠毁 1000/1000（成功 0、未终止 0、违规 0），全部 107 tick、reason 全 `speed`（约 −149.8 撞 pad2）；1000 局终态序列化 sha256 `dbf71a12…16bcc`，重跑不一致 0；扩展 1000 起点扫描 1000/1000 坠毁（terrain 690 / speed 310），0 未终止。
- **参数/策略扫描（证明可通关）**：垂直策略基线 pad2：diff0 2052/2754 成功（74.51%，得分 231..302）、diff1 2004/2754（72.77%，219..290）、diff2 1775/2754（64.45%，218..278）；横向 PD 策略 52,488 局 19,376 成功（36.92%；pad1 963 / pad2 17,145 / pad3 1,268）；三档难度下 pad1/pad2/pad3 最佳得分：**pad1 187/175/163、pad2 302/290/278、pad3 387/375/363**（例 diff0 pad3：`LUNAR_LAND pad=3 vy=-1.91 vx=7.743 angle=0 fuel=71.5 score=387`，347 tick）。

## 四、图标（第 90 号图标轮，豆包原创水彩）

- `gico_lunar_lander.png`：148,431 B、sha256 `569330be66875b2294a680df2787c01802250444f554f5f15413d86603b1a380`、256×256 8-bit RGBA（IHDR/IDAT/IEND）；画面：圆润银白登月舱（大金色发光舷窗、顶部天线、四条着陆腿、橙金水彩火焰）悬在泛金内环的翠绿发光着陆环上方，背后奶白色大新月与深靛青星空、暖金星点；无文字/水印/第三方 IP；Lead read_image 目检通过。
- tint `#606974`（n=216）；`IconTint.ets` `case 'lunar_lander': return '#606974';`（457 cases）；`assets/rc806_lunar/{icon_raw_1024.png（2,846,776 B sha256 a7296ba1…793c，候选 lunar_icon_c）, icon_src_1024.png（1,905,669 B sha256 a3ff828c…4a25）, PROVENANCE.json}`；round=90、rc=RC806、game=#458 登月舱 Lunar Lander；三候选 a/b/c 中选 c（大金窗+橙焰+绿环+大新月，48px 轮廓/对比最强）；`verify.py` 25 项 PASS。

## 五、多语言（23 键 × 31 列全新增；HowTo 31 语 × 3 段 = 93 段；I18n 2 行 × 31）

- **23 键**：登月舱、标语（「控制推力与姿态，平稳降落在着陆坪上！」）、左转、右转、点火、熄火、高度 {0}、垂直速度 {0}、水平速度 {0}、倾角 {0}、燃料 {0}%、准备降落：调整姿态，稳稳落在绿色着陆坪上！、着陆成功！得分 {0}、下降太快，坠毁了！、倾角过大，坠毁了！、水平速度太快，坠毁了！、撞上了崎岖地面，坠毁了！、飞出了着陆区！、燃料耗尽！、着陆坪 ×{0} + 3 段规则长文。
- 30 语 6 路子代理并行翻译；`validate.cjs` 30/30 errors=0（warnings 仅预期：ja 5 条自然汉字同形、fr/pt 各 1 条 Altitude 同 en、fil 3 条专名/短语同 en）；`merge.cjs` 写回 `GameI18n.ets` 23 行（@8660）、`I18n.ets` `lunar_lander` 2 行（@920/@1403）、`GameHowTo.ets` `'lunar_lander'` 31 语 ×3 段（93 段，entries 457）。
- 真机：32 语浅/深各 32/32 全过（含 ar/fa/ur/he RTL、de/ru/uk 长文案、zh-Hant），每语 14 个启动文案键 `missing=[]` + `LUNARTEST PASS` + `LUNAR_START diff=1 fuel=110`。

## 六、接线与门禁

- `GameRegistry.ets`：`id: 'lunar_lander', name: '登月舱', tagline: '控制推力与姿态，平稳降落在着陆坪上！', category: CLASSIC, enName: 'Lunar Lander', enTagline: 'Control your thrust and attitude to touch down softly on a landing pad!'` → **457 款**；分类 `{CLASSIC:67, BOARD:56, LOGIC:57, SPATIAL:81, MATH:68, MEMORY:75, WORD:53}`。`GameIcons.ets` 457 cases（`case 'lunar_lander': return $r('app.media.gico_lunar');`）；`IconTint.ets` 457 cases（`#606974`）；`GameHost.ets` import `GLunar` + `this.gameId === 'lunar_lander'` 分支。
- `tools/selfcheck_ai_guardrails.py`：全局计数升级（id/cases/how 456→457、CLASSIC 66→67、HowTo blocks 457、arrays 14167）+ 新增 RC806 守卫块（图标字节+sha+PROVENANCE；注册 457/67/56/… + 行串；接线 icons/tint(457)/host；引擎常数/函数/日志/onFinish 串；23 键×31 列；i18n 2 行×31；HowTo 31 语 93 段含 457 entries），banner `RC806_GUARDRAIL_SELFCHECK`；**PASS 144/144**（`out/verify/rc806_selfcheck.log`；最终 HUD 改动后复跑结果见提交）。
- `python tools/check_all.py` → **GATES PASS 51/51**（文档同步后复跑，见提交）。

## 七、构建（4 次：1 次成功但布局缺陷 + 1 次语法错误 + 1 次资源改名前成功 + 最终重建成功）

- **#1 成功（31 min 49 s 838 ms，HAP 1,050,462,684 B sha `28842ecb…`）**：真机 zh 探针暴露问题——HUD 用 `Flex wrap` 自动换行，数值变化导致行数变化、按钮整体位移，缓存坐标点击落空（点熄火/旋转/重开无效，全程只会升空到 bounds）。
- **修复**：HUD 改为固定高度 3 行（每行 19vp，`Row` 不换行）彻底消除运行中布局位移；探针改为快速连点（hdc 单次命令耗时 0.5–2s，期间模拟继续运行）；重启后单独旋转启动计时验证自然坠落。
- **#2 失败（24 min 52 s 545 ms）**：HUD 替换时把 `Canvas(this.ctx)` 拼成重复两次（GLunar.ets:416 `';' expected`），修好后 `arkts_check` 0 err/28 warn 再编。
- **#3 成功（17 min 33 s 514 ms；CompileArkTS 16 min 39 s 511 ms / PackageHap 12 s 819 ms / SignHap 18 s 643 ms）**：HAP 1,050,461,834 B sha256 `9d77270e…a10e`（固定高度 3 行 HUD），真机三探针 + 32 语矩阵全过；随后 `check_all.py` 报「游戏图标」门禁失败：图标文件名必须是 `gico_<id>.png`，于是把 `gico_lunar.png` 改名 `gico_lunar_lander.png`（PNG 字节/大小/sha `569330be…` 不变），同步 GameIcons/GLunar 引用、自检、PROVENANCE 与文档；**#3 HAP 内资源名与提交源码不一致，故重建 #4 为终版**。
- **#4 最终成功（13 min 51 s 361 ms；CompileArkTS 12 min 52 s 348 ms / PackageHap 12 s 440 ms / SignHap 19 s 267 ms）**：HAP **1,050,461,834 B（1001.80 MiB，+355,825 B vs RC805）/ sha256 `3c71adcd38d91da1899d04ec18c2dbf4b613894082a75a841891863435888d76`**（certutil 独立复核一致）；终版与提交源码逐字对应；`entry/build/default/outputs` 2,123,446,157 B 已删；迷你验证包 `out/rc806_mini_verify.hap` **100,184,780 B**（kept 630 / dropped 290 / droppedMB 905.7；sha256 `9143210a72fedfa6e6049c06abf255d9678052b87405751669e54f1614d656fa`，验后已删）。指标 `out/verify/rc806/rc806_build_metrics.json`。**注：最终包与模拟器迷你验证包始终分开，release 最终包未用于模拟器安装。**

## 八、真机验收（onemore_fold 无窗口模拟器，冷启 123s，config 保持 3072 / 4 核）

- 最终迷你包安装后：14 键 `missing=[]`、`LUNARTEST self=PASS groups=8/8 t1..t8`、`LUNAR_START diff=1 fuel=110`；开局暂停（首次操作才计时），HUD 400/0/0/0°/100%。
- **三探针**（`lunar_drive.py` + `lunar_expected.json` 32 语）：**zh 浅色 / en 深色 / ar 深色 RTL 全 PASS**——快速连点完成 `LUNAR_THRUST on=1 fuel=110` → `LUNAR_THRUST on=0 fuel=95.5/93/97.5`（快速连点耗时差异导致油耗略异）→ `LUNAR_ROT dir=r angle=12/24`、`dir=l angle=12` → 工具栏重开 `LUNAR_START diff=1 fuel=110`；重开后点左转启动计时（−12°），无推力自由落体 → `LUNAR_CRASH reason=speed vy=-149.8 vx=0 angle=-12 x=500 y=0` → `LUNAR_RESULT success=0 score=0 ticks=107 fuel=110`；每探针 3 张截图（start 166–186KB / mid 重启暂停态 166–186KB / after 结算浮层 173–184KB）。
  - 结算态由 App 统一 GameHost 结果浮层覆盖（「登月舱 20 本局 20 最佳 下一款/再来一局/返回列表」），与既有游戏一致；探针的重开在结算前执行，结算后的控件由统一浮层接管（不属本游戏缺陷，已在边界说明）。
- **32 语矩阵**（`lunar_matrix.py` + `lunar_run_both.py`）：**浅色 32/32（合计 492s）+ 深色 32/32（合计 459s）**，0 失败；每语 `allOk` = 14 键 `missing=[]` + `LUNARTEST self=PASS` + t1/t8=true + `LUNAR_START diff=1 fuel=110`；nTexts 最小 22；73 张截图 13,542,648 B。
- **Lead 目检截图**：zh 重启暂停态（固定 3 行 HUD 400/100%/0/0°/0，星空+月面地形+三个绿色着陆坪×1/2/3，按钮与图例清晰无错位）；zh 结算态（GameHost 结果浮层 20/20/下一款/再来一局/返回列表，底层 HUD 与按钮正常）；并抽查 en/ar 深色首屏与 de/he 矩阵图。
- **收尾**：停模拟器（无 Emulator/emulator-crash-service 进程）、确认 `config.ini` `hw.ramSize=3072`/`hw.cpu.ncore=4`（终验未改配置）；删迷你包 100,184,780 B；杀 memwatch；清理 `userdata.tmp.img.qcow2` 894,828,544 B（记账 `C:\dsh-work\cleanup-20270101-rc806.json`）；磁盘 C 12.50 GiB / D 36.41 GiB；设备指标 `out/verify/rc806/rc806_device_metrics.json`。

## 九、遗留与边界

- **真机未做安全着陆**：三探针验证了点火/熄火/旋转/重开与无推力坠毁（speed, 107 ticks）；安全着陆与计分（t6）、五类坠毁（t7）、三着陆坪倍率由 `LUNARTEST t1..t8` + 参考实现 465 断言 + 策略扫描（pad1/2/3 三档均有成功策略，最佳 187–387 分）覆盖；未在真机点击难度切换（难度仅影响燃料 140/110/80，DVTEST t2 覆盖）。
- 结算后 App 统一结果浮层接管控件（既有全局行为）；开局需点一次控制键才开始计时（设计取舍，便于预热与真机抓屏）；30 语为并行翻译未母语审校（个别措辞可润色）；未逐皮肤/风格包截图；HowTo 长文未单独展开；`onemore_fold` userdata 现为 RC806 迷你验证包；既有遗留不变（GAME_NAME 孤儿行 life/sieve、ur 深色首启按钮、Onitama 真机项、RC798/RC799 AI 资产待接入）。
- **新指示（奥森 2027-01-01）**：最终包与模拟器迷你包严格分开（上架用最终包）；**2027-01-05 晚饭前把 v2.1.0 最终包放到 HP 桌面（不要提前）**；后续进入精打磨阶段（优先陀螺仪主界面 × 果冻图标等），新游戏暂缓。