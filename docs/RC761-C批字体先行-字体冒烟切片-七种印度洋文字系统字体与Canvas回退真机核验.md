# RC761：C 批「字体先行」—— 字体冒烟切片：7 种拟新增文字（mr/th/bn/ta/te/gu/pa）系统字体与 Canvas 回退 onemore7 真机核验

> 2026-12-27 下午｜起点为已验证的 RC760（`5fc0936a`，31 语；A 批 10 语 + B 批 RTL 3 语全部到位）。按 `out/i18n_expand/i18n_expansion_plan.md` 的 C 批顺序（**mr 马拉地语 → th 泰语 → bn 孟加拉语 → ta 泰米尔语 → te 泰卢固语 → gu 古吉拉特语 → pa 旁遮普语（古木基文）**，7 语 69,888 格）与 §4.3「**先验证系统字体，必要时打 Noto 子集**」要求，本轮交付**字体冒烟切片**：新增 debug-only 页 `pages/FontSmoke.ets`（仅 `--ps fontSmoke 1` 可达），用与正式 UI 相同的控件样式 + Canvas `ctx.font` 回退两条带，在 onemore7 真机实拍 7 种文字的渲染结果，**逐文字给出「系统字体够用 / 需打包 Noto」结论**。本轮不改任何语言列表/DICT/现有用户界面。

## 一、结论先行（onemore7 真机，浅/深两主题）

| 文字 | 语言 | ArkUI Text（粗体标题 / 单行省略 / 38vp 固定高单行按钮 / 两行段落） | Canvas `ctx.font`（`17px sans-serif` 与 `bold 20px sans-serif`） | 结论 |
|---|---|---|---|---|
| 天城文 | mr 马拉地语（与既有 hi 同文字） | ✅ 连字/元音符号完整：`शुरू करें · संकेत · सेटिंग्स`、`खेलना शुरू करें`、`कर्म क्षेत्र` | ✅ 正常 | **系统字体够用** |
| 泰文 | th 泰语 | ✅ 上下元音/声调符号完整：`เริ่มเกม · คำใบ้ · ตั้งค่า`、`เริ่มเล่นเกม`、`กำลังใจ`；38vp 单行按钮无裁切 | ✅ 正常 | **系统字体够用**（本机） |
| 孟加拉文 | bn 孟加拉语 | ✅ 连字/元音重排完整：`শুরু করুন · ইঙ্গিত · সেটিংস`、`খেলা শুরু করুন`、`বাংলা লিপি` | ✅ 正常 | **系统字体够用**（本机） |
| 泰米尔文 | ta 泰米尔语 | ✅ `தொடங்கு · குறிப்பு · அமைப்புகள்`、`விளையாட்டைத் தொடங்கு`、`நிலை 1` | ✅ 正常 | **系统字体够用**（本机） |
| 泰卢固文 | te 泰卢固语 | ✅ 上下标组合完整：`ప్రారంభించు · సూచన · సెట్టింగ్‌లు`、`ఆటను ప్రారంభించు`、`స్థాయి 1` | ✅ 正常 | **系统字体够用**（本机） |
| 古吉拉特文 | gu 古吉拉特语 | ✅ `શરૂ કરો · સંકેત · સેટિંગ્સ`、`રમત શરૂ કરો`、`સ્તર 1` | ✅ 正常 | **系统字体够用**（本机） |
| 古木基文 | pa 旁遮普语 | ✅ `ਸ਼ੁਰੂ ਕਰੋ · ਸੰਕੇਤ · ਸੈਟਿੰਗਾਂ`、`ਖੇਡ ਸ਼ੁਰੂ ਕਰੋ`、`ਪੱਧਰ 1`（含 addak/tippi/bindi 等符号） | ✅ 正常 | **系统字体够用**（本机） |

- **7/7 文字在 ArkUI Text 与 Canvas `sans-serif`（常规 17px / 粗体 20px）浅色与深色下全部正确渲染：无豆腐块（□/�）、无缺元音/声调符号、无组合字断裂、固定高 38vp 单行按钮与两行省略段落无裁切。**
- ⇒ **本机 onemore7（HarmonyOS 系统镜像）系统字体已覆盖 C 批全部 7 种文字，不需要为通过本机验收而打包 Noto 子集**；C 批翻译与接入可随时启动（计划 §4.3「路径 A」）。
- ⚠️ **边界**：本轮只在一台设备/一个系统镜像（onemore7）验证；计划 §4.1 已指出泰/孟加拉/泰米尔/泰卢固/古吉拉特/古木基文在部分非对应地区 ROM 上覆盖不确定。正式宣称 C 批上线前，建议在 1–2 台零售 HarmonyOS 真机复跑同一 FontSmoke 页；若出现缺字，再按计划 §4.3「补救 B」打包 Noto Sans \<Script\> 子集（Noto 为 SIL OFL 1.1；预算 2–5 MB，占 4 GiB 的 <0.2%）+ `font.registerFont` + 全局字体链 + Canvas `ctx.font` 追加家族名。

## 二、本轮改了什么

| 文件 | 改动 |
|---|---|
| **`pages/FontSmoke.ets`（新）** | debug-only 字体冒烟页：`@Entry` 组件，`Scroll` 内 7 个文字块（每块 4 种真实 UI 样式：20 粗体标题 / 12 单行省略小字 / 38vp 固定高单行青绿按钮 / 12 两行省略段落）+ 两条 Canvas 带（A：`ctx.font = (bold ? 'bold 20px sans-serif' : '17px sans-serif')` 逐行 `fillText` 7 种文字样张）；支持 `@StorageProp('themeDark')` 浅/深两套配色；返回按钮调 `Back.go('pages/Index')`；页面文案为调试样张（每种文字自身 + 英文/中文标注），**不在任何用户导航/按钮中，故不进入 DICT 词条体系** |
| `entryability/EntryAbility.ets` | `onCreate` 新增调试参数：`--ps fontSmoke 1` → `AppStorage.setOrCreate<string>('fontSmoke', '1')`（与既有 `--ps theme/lang/diff/skin/lanDemo/gameId` 同款写法；默认参数为空零影响） |
| `pages/Index.ets` | 既有 700ms 启动钩子里新增：读 `AppStorage 'fontSmoke' === '1'` → 清标记 → `router.pushUrl({ url: 'pages/FontSmoke' })`（位于 `bootGameId` 调试钩子旁；正常启动该键为空，不触发） |
| `resources/base/profile/main_pages.json` | 路由注册 `"pages/FontSmoke"` |
| `tools/selfcheck_ai_guardrails.py` | 新增 **RC761 护栏**（1 条）：`FontSmoke.ets` 含 7 个 `code: 'mr'…'pa'` 样张、两块 Canvas（ctxA/ctxB）与 `sans-serif` 字体串、`main_pages.json` 注册、EntryAbility `fontSmoke` 参数、Index 跳转钩子；自检 **103 → 104** 项 |

（未改 I18n / GameI18n / GameHowTo / 语言列表 / 任何用户可见文案；所有 51 道门禁与占位符/卫生/标题/字典语种/HowTo 计数保持 RC760 口径不变。）

## 三、验证（onemore7 真机 + 静态）

- **最终包**：`release/onemore-2.1.0-rc761-debug-signed.hap`，**329,413,570 B ≈ 314.15 MiB**，SHA-256 `995ab60757957b20f7779015b9a195da25c2b9a426cf8de123e8979e38eaaabc`（release=entry；较 RC760 +27,139 B）；构建 `HVIGOR_EXIT=0` `BUILD SUCCESSFUL in 1 min 50 s 722 ms`（15:37:43→15:39:34；CompileArkTS 59 s 7 ms、PackageHap 5 s 654 ms；日志 `out/build761.log`）。onemore7 安装 `updateTime=1798357403988`，version 2.1.0 / 2100001。
- **字体冒烟驱动**（`out/rc761_fontsmoke.cjs`，`out/verify/rc761_fontsmoke_run.log`）：
  - 浅色：`aa start … --ps fontSmoke 1 --ps theme light --ps lang zh` → 页面出现（`hasTitle=true`，首屏 dump 31 条文本：`FONT SMOKE · C 批文字样张（debug）`、`MR/Marathi · Devanagari/शुरू करें …`、`TH/Thai/เริ่มเกม …`、`BN/Bengali/…`、`TA/Tamil/…`）；4 屏截图 `fs_light_1..4.png`（覆盖 mr/th/bn/ta → te/gu/pa/Canvas A/Canvas B）。
  - 深色：同样 4 屏 `fs_dark_1..4.png`（深色配色下 ArkUI Text 与 Canvas 带均正常）。
  - 8 张截图 SHA-1 互异（同一页面不同滚动位置/主题）；逐张目视：`fs_light_1.png`（mr/th/bn/ta）、`fs_light_2.png`（ta/te/gu/pa）、`fs_light_3.png`/`fs_light_4.png`（Canvas A 17px 与 Canvas B bold 20px 七语样张 + 页尾）、`fs_dark_4.png`（深色 Canvas）——全部无豆腐块/无裁切。
  - **正常启动回归**：不带 `fontSmoke` 参数 `--ps lang zh --ps theme light` 启动 → 与往常一致（40 条文本、`One More / 中 / LV / 1 / 再攒 54 点经验就升级 / … / 按喜好挑游戏`），`hasFontSmoke=false` —— 调试页对用户流程零影响。
- **门禁**：`GATES PASS 51/51`、`RC761_GUARDRAIL_SELFCHECK PASS 104/104`、`AICHECK 57/57` + `ADVISORY_INLINE 3/3`；`DICTLANG 7177/7177 30 语`、`I18NLANG rows=7180 hanChecked=201040 scriptChecked=71800 violations=0`、`I18NTITLE` / `I18NCOV` / `HOWTOLANG` / `NAMEPOISON` 维持 RC760 结果（本轮未动译文）。
- **注意**：本轮是 C 批的**前置字体切片**，不是 C 批语言上线；C 批 7 语（69,888 格）尚未翻译接入（见边界与后续）。

## 四、证据与复算

- 真机：`out/verify/rc761_fontsmoke/fs_{light,dark}_{1..4}.png`（8 张）、`fs_{light,dark}_{1..4}_ui.json`（dump）、`summary.json`（每屏文本数/前若干文本/截图字节）；`out/verify/rc761_fontsmoke_run.log`。
- 构建：`out/build761.log`（`HVIGOR_EXIT=0`，1m50.7s）；`out/run_build765.cmd`。
- 复算命令：`hdc shell aa start -b com.andrewoscar.onemore -a EntryAbility --ps fontSmoke 1 --ps theme light --ps lang zh`，再 `uitest dumpLayout` / `screenCap`；驱动 `node out/rc761_fontsmoke.cjs`。
- 静态与元数据：`out/verify/rc761_gates.txt`、`rc761_selfcheck.txt`、`rc761_ai_direct.txt`、`rc761_meta.json`。

## 五、边界与后续

- **单一设备/ROM**：onemore7（HarmonyOS 系统镜像）系统字体覆盖 7 种文字；零售真机/其它 ROM 的覆盖未测——发布前建议零售机复跑 FontSmoke，若缺字则按计划打包 Noto 子集（Thai/Bengali/Tamil/Telugu/Gujarati/Gurmukhi/Devanagari，合计估算 2–5 MB）+ registerFont + 字体链（含 Canvas `ctx.font` 追加家族名与 Form 桌面卡片进程单独验证）。
- 冒烟页是 **debug-only 诊断工具**（不在导航中、不属用户界面），样张文案未做 31 语本地化；对外交付的 C 批语言接入时，所有用户可见文案仍须按“全语种覆盖”纪律逐语过门禁与真机验收。
- 本轮未做 C 批翻译/接入：C 批 7 语 69,888 格待后续按计划顺序 mr → th → bn → ta → te → gu → pa 推进（建议 mr、th 先行，注意 th/te 等行高较大的文字在真机逐语验收时重点看固定高按钮/HUD/单行省略与长词断行）。
- 桌面卡片 `StatsCardAbility`（Form 独立进程）自有 4 表当前覆盖 30 语（RC759/760 后 31 语口径内清单），C 批接入时需同步补 10 串/语并真机验 Form 进程渲染；`LangCultureBg` 仍 18 语；`check_rtl.py` 5 处既有单边 margin 陷阱待后续清理；`check_i18n.py` 58 条 EXTRA 缺 ja/ru/fr 为 HEAD 既有欠账。
- 磁盘：C 盘可用约 13.1 GB（<20 GB 报告线，>10 GB 可继续；D 约 27.7 GB）。**模拟器已停**。
