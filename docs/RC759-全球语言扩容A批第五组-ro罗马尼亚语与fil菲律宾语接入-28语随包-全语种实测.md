# RC759：全球语言扩容 · A 批第五组（收官）—— 新增 **ro 罗马尼亚语** 与 **fil 菲律宾语**（28 语随包，A 批 10 语全部到位）

> 2026-12-27 下午｜起点为已验证的 RC758（`600b09a4`，26 语）。本轮按 `out/i18n_expand/i18n_expansion_plan.md` 的 A 批顺序新增 **ro（Română / Romanian 罗马尼亚语）** 与 **fil（Filipino / 菲律宾语）**：随包语言 **26 → 28**，每语补齐约 **9,984 格**（DICT 7,180 + GAME_TAGLINE 437 + GAME_NAME 439 + EXTRA 573 + HowTo 1,345 + 桌面卡片 10），两语合计 **19,968 格**。至此 A 批 10 语（uk、sv、da、nb、ms、el、fi、cs、ro、fil）全部到位，随包语言由 18 增至 **28**。两语均为拉丁字母：ro 使用 `ă â î ș ț`（严格采用逗号下加符 ș/ț，不用旧式软音符 ş/ţ）；fil 以他加禄语为基础的现代菲律宾语（自然通用借词保留）。onemore7 实测两语变音符全部正常渲染、无豆腐块。本轮无玩法/布局改动。

## 一、最终包与构建

- 起点 HEAD `600b09a431510ff1b8318b87dc1d988b0c891e27`（RC758，clean，26 语）。旧包 RC758：324,127,884 B，SHA `8e3a9989…6cf0320b`。
- 最终 [onemore-2.1.0-rc759-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc759-debug-signed.hap>)：**326,013,631 B ≈ 310.91 MiB**，SHA-256 **`d919b71c9576dfa9f03a1aaf2f961a5f3e373b340d53a0813b9c2cedd687c039`**，release 与 entry 同 SHA，较 RC758 **+1,885,747 B**。
- 构建记录：单次增量构建 `BUILD SUCCESSFUL in 22 min 13 s 359 ms`（12:40:36→13:02:50；CompileArkTS 21 min 24 s 52 ms、PackageHap 7 s 547 ms；`HVIGOR_EXIT=0`，日志 `out/build759.log`）。
- onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798347969265`。

## 二、翻译与合并

- 8 路翻译子智能体并行（`r759-dict1..5`、`r759-small`、`r759-howto1`、`r759-howto2`），规范 `out/rc759_t/SPEC.md`（ro 现代标准罗马尼亚语：逗号下加符 ă â î ș ț、祈使复数；fil 现代菲律宾语：Piliin/Simulan/Subukan muli/Mga Setting，自然通用借词可保留但不得整句留英文；术语表、占位符/字符集硬规则）。
- 输入分片 `out/rc759_t/in/`：DICT 1,423 + 2,152 + 1,713 + 1,195 + 697 = 7,180 行；howto_1 301 款（932 条 tips）、howto_2 136 款（413 条 tips）共 437 款 1,345 条；small（EXTRA 571、标语 437、名称 439、卡片 10）。
- `node out/rc759_t/check_out.cjs all` → **CHECK_OUT ALL_OK**（`out/rc759_check_out.txt`）：覆盖/唯一性/非空/占位符集合/无汉字假名/全角标点，另加 ro 禁捷克字母（ě ř ů ť ď ň）与**禁软音符 ş ţ**、fil 禁罗马尼亚/捷克字母（ă â î ș ț ě ř ů ť ď ň ş ţ）扫描；输出 0 条问题。
- 分片产出：dict_1 43 片/1423、dict_2 43 片/2152、dict_3 29 片/1713、dict_4 20 片/1195、dict_5 14 片/697；extra_1 2 片/571、tagline_1 2 片/437、name_1 2 片/439、card_1 10；howto_1 12 片/301 款 932 条、howto_2 9 片/136 款 413 条。
- `merge.cjs` 合并：DICT 7,180/7,180 行追加 `"ro"`/`"fil"` 尾列（27 存储列 = zh + 26 译语）；EXTRA 573、GAME_TAGLINE 437、GAME_NAME 439 匹配 573/437/439、skipped 0；StatsCard 四表 10 串；HowTo 437 款 ×2 语（1,345 条/语）追加进 `GameHowTo.ets`。
- 手工定稿（短文案，避免首页裁切）：`按喜好挑游戏` → ro `Alegeți după gust`（17 字符）/ fil `Piliin ayon sa gusto`（20 字符）；`按「{0}」找：` → ro `Căutați „{0}”: ` / fil `Hanapin ang „{0}”: `；`碎片时间，随时开局` → ro `Chiar și-o clipă – începeți oricând` / fil `Kahit maikling oras – magsimula agad`。翻译产出的展开/收起按钮为 ro `Extindeți ▼`/`Restrângeți ▲`、fil `Palawakin ▼`/`Itago ▲`（均完整可见）。
- 本轮合并一次通过、零质检修正（没有触发名称串味/StatsCard 键名等上一轮问题；`merge.cjs` 沿用 RC758 修正后的 L1/L2 通用索引）。

## 三、代码与资源改动

| 文件 | 改动 |
|---|---|
| `core/I18n.ets` | `Lang` 加 `RO = 'ro'`、`FIL = 'fil'`；`LANGS` 追加 `{ code: Lang.RO, native: 'Română', zh: '罗马尼亚语', flag: '🇷🇴' }`、`{ code: Lang.FIL, native: 'Filipino', zh: '菲律宾语', flag: '🇵🇭' }`（26→28 项）；`EXTRA`(573)/`GAME_TAGLINE`(437)/`GAME_NAME`(439) 每行追加 `"ro"`/`"fil"`；`按喜好挑游戏` 等短文案定稿 |
| `core/GameI18n.ets` | `DICT` 7,180 行各追加 `"ro"`/`"fil"` 尾列（25→27 存储列，14,360 格） |
| `core/GameHowTo.ets` | 接口加 `ro?: string[]; fil?: string[];`；437 款各加 ro/fil 两个数组（各 1,345 条，共 2,690 格） |
| `pages/GuidePage.ets` | `tipsForLang()` 加 `else if (lang === 'ro') { arr = h.ro; } else if (lang === 'fil') { arr = h.fil; }` |
| `components/SettingsTab.ets` | `flagArt()` 加 `if (code === 'ro') { return $r('app.media.fl_ro'); }`、`if (code === 'fil') { return $r('app.media.fl_ph'); }` |
| `formwidget/StatsCardAbility.ets` | 四表加 ro/fil：`T_TODAY_YET` ro `Încă nu ați jucat astăzi` / fil `Wala pang laro ngayon`；`T_TODAY_DONE` ro `Check-in astăzi` / fil `Naka-check in ngayon`；`T_FOOTER` ro `Total {n} runde · atingeți pentru a juca` / fil `Kabuuang {n} round · i-tap para maglaro`；`T_TIERS` ro `['Începător','Primii pași','Se încălzește','Pe drumul cel bun','Minte sclipitoare','Expert în puzzle','Mare maestru']`、fil `['Baguhan','Unang hakbang','Nag-iinit na','Umuunlad na','Matalinong manlalaro','Dalubhasa sa palaisipan','Grandmaster']` |
| `resources/base/media/fl_ro.png` | 新旗：蓝/黄/红竖三色，**208 B**，SHA-256 `152605011118cbdb0698e48ac9a8f73e065461a1301bcacbc6026156c524016d`，96×64 RGB |
| `resources/base/media/fl_ph.png` | 新旗：上蓝下红 + 靠旗杆侧白色三角 + 金色太阳与三颗星，**418 B**，SHA-256 `d6a6de32271c0c5c0e7c674827b8bf7e78f8882b13bcc018fe8bab0cd79c53a8`，96×64 RGB |

（新旗由 Pillow 脚本 `out/rc759_t/gen_flags.py` 生成，几何与既有旗一致：96×64 深底 + 12..84×17..47 旗面；生成后目视核对图案正确。）

## 四、工具与门禁（14 个文件）

- 语种清单与阈值：`check_i18n.py`（LANGS/LANGS_REQ/LANGS10 +ro/fil）、`check_i18n_coverage.py`（REQ12/EX15）、`check_i18n_placeholders.py`（thinRow `<25`→`<27`）、`check_i18n_language_hygiene.py`（TARGET15 +ro/fil；SCRIPT_LANGS 不变，ro/fil 为拉丁字母）、`check_dict_langs.py`（`<25`→`<27`、`full27=%d`、目标 28：zh + 27 译语）、`check_howto_langs.py`（`<20`→`<22`、全部 ≥22）、`check_howto_untranslated.py`（+ro/fil）、`check_name_langs.py`（LANGS 集合 +ro/fil、`MIN = 23`→`25`）、`check_style_pack_integrity.py`（EXPECT_LANGS +ro/fil）、`check_lan_item.py` / `check_lan_replay.py` / `check_lan_restart.py` / `check_lan_watch.py`（langs +ro/fil、`>= 20`→`>= 22`）。
- `selfcheck_ai_guardrails.py`：10 处语种清单 +ro/fil、memory 计数 25→27、横幅 `RC759_GUARDRAIL_SELFCHECK`；新增 **RC759 护栏**（RO/FIL 枚举与 LANGS 两项、DICT 7,180 行含 ro/fil、三表计数 ≥1449、HowTo 437 块含 `\n    ro: [` / `\n    fil: [` 与接口、GuidePage/SettingsTab 精确接线、StatsCard `'ro':`/`'fil':`、`fl_ro.png`/`fl_ph.png` 字节 + SHA + 96×64 PNG 签名），自检 **101 → 102** 项。另把 RC758 护栏里一条随清单增长会失效的检查串（`"'ms','el','fi','cs']"` 带闭括号）收紧为不带闭括号的 `"'ms', 'el', 'fi', 'cs'"`，使其在 28 语清单下仍成立。

## 五、验证（onemore7 真机 + 静态）

- **门禁**：`GATES PASS 51/51`（含 NAMEPOISON PASS、STYLEPACK_INTEGRITY PASS）、`RC759_GUARDRAIL_SELFCHECK PASS 102/102`、`AICHECK 57/57` + `ADVISORY_INLINE 3/3`。
- **语种门禁细节**：`DICTLANG rows=7177 full27=7177 below=0`（全部 27 语）；`I18NLANG PASS rows=7180 hanChecked=179500 hanLegacy=0 scriptChecked=50260 scriptLegacy=0 latinLegacy=12 latinAllow=12 violations=0`；`I18NTITLE PASS names=439 taglines=437 nameValues=11033 tagValues=11041 violations=0`；`I18NCOV PASS games=437 howto12min3=437 name15=437 tag15=437 enFields=437`；`HOWTOLANG total=437 under12=0`（全部 ≥22 语）。
- **猜球 28 语矩阵**：**31/31** 全过——浅色 zh/ro/fil 3 组 + 深色全部 28 语（zh、zh-Hant、en、ja、ko、es、fr、de、pt、ru、it、ar、tr、vi、id、hi、nl、pl、uk、sv、da、nb、ms、el、fi、cs、ro、fil）；31 组 ready=true、art=expected（match 31/31）、大图 `[60,285][1020,1995]` 与 origBounds 相等（eq 31/31）；31 张截图 SHA 互异；背景亮度 浅 224.8–244.7 / 深 6.1–32.9；ro/fil 无专属文化背景 `art=default` 回退原图（与 uk/sv/da/nb/ms/el/fi/cs 相同）。
  - ro 游戏页文本：`Jocul cu paharele / Ușor / Nimerit 0/4 / Amestecă 4 ori / Stare / Alegere rapidă / Sub care bol este bila? / Reîncepeți / Trecere: 4 niveluri la rând; fiecare nivel adaugă 2 amestecări`（顶部按钮 `Indiciu` / `Al joacă`）
  - fil 游戏页文本：`Hanapin ang Bola / Madali / Tumpak 0/4 / Ihalu 4 beses / Katayuan / Mabilisang pili / Sa ilalim ng aling mangkok ang bola? / Magsimula ulit / Pagpasa: 4 antas nang sunod-sunod; bawat antas ay may dagdag na 2 shuffle`（顶部按钮 `Pahiwatig` / `AI`）
- **界面 4 组（浅/深 × ro/fil）主体全部通过**（`rc759_ui.cjs`，12 张截图 + dump）：首页加载、切设置、开规则页均成功，homeCjk=0、guideCjk=0：
  - ro 首页：`Încă 54 puncte de experiență până la nivelul următor / 46% / 2 zile / Alegeți după gust / Extindeți ▼ / Runda de azi / Deplasare pe grilă · Mutați-vă exact cum indică instrucțiunile de deplasare! / Începeți › / O rundă la întâmplare`；底栏 `Jocuri / Statistici / Setări`。
  - fil 首页：`54 pang puntos na karanasan para umakyat ng antas / 46% / 2 araw / Piliin ayon sa gusto / Palawakin ▼ / Round ngayong araw / Paggalaw sa Grid · Gumalaw ayon sa mga utos ng paglilipat! / Simulan › / Random na round`；底栏 `Mga Laro / Istatistika / Mga Setting`。
  - 规则页（MathGuess `math_guess`）：ro `Cum se joacă / Ghicește numărul / Spațiu / Într-o frază / Ghiciți numărul tăind intervalul în două! / Primul pas / 1 / Numărul secret este între 1 și 100 și aveți 7 încercări. / Puncte cheie / 2 / După fiecare încercare vi se spune dacă ați nimerit prea mare sau prea mic — îngustați intervalul ca la căutarea binară. / 3 / Găsiți numărul în 7 încercări ca să treceți nivelul; dacă se termină încercările, eșuați.`；fil `Paano Maglaro / Hulaan ang Numero / Espasyo / Sa isang pangungusap / Hulaan ang numero sa pamamagitan ng paghati sa dalawa! / Unang hakbang / 1 / May lihim na numero sa pagitan ng 1 at 100, at may 7 pagkakataon ka. / Mga mahahalagang punto / 2 / Pagkatapos ng bawat hula, sasabihin kung masyadong mataas o masyadong mababa — paliitin ang saklaw gamit ang binary search. / 3 / Hulaan ito sa loob ng 7 pagsubok para makapasa; kapag naubos ang pagkakataon, mabibigo ka.`（ro/fil 变音符全部正常，guideOpened=true ×4）。
  - **设置页新芯片补充验收（`rc759_settings.cjs`）**：28 个语言芯片使列表变长，Română / Filipino 位于首屏折叠线下方（首屏截图可见至 `Suomi`、`Čeština`），因此主驱动 `hasNative=false` 属预期；滚动设置页后 4/4 组合（浅/深 × ro/fil）均检出并截图：`Bahasa Melayu → Suomi → Čeština → Română → Filipino`，ro 界面高亮选中 `Română`（罗马尼亚蓝黄红旗）、fil 界面高亮选中 `Filipino`（菲律宾旗）；其下 ro `Duel în rețea locală` / `Culoare temă`、fil `Labanan sa lokal na network` / `Kulay ng tema`，全部随包语言文案完整。截图：`settings_scrolled_light_ro.png`、`settings_scrolled_light_fil.png`、`settings_scrolled_dark_ro.png`、`settings_scrolled_dark_fil.png`。
- **目视截图**（已逐张看图）：`out/verify/rc759_smoke/dark_ro.png`、`light_fil.png`、`out/verify/rc759_ui/home_light_ro.png`、`home_light_fil.png`、`guide_light_fil.png`、`settings_light_ro.png`、`settings_scrolled_light_ro.png`、`settings_scrolled_dark_fil.png`。

## 六、证据与复算

- 翻译：`out/rc759_t/`（SPEC、in、out 全部分片、check_out.cjs、merge.cjs、merge_howto_fix.py、gen_flags.py、patch_tools.cjs、syntax_check.cjs、lumina.py）；`out/rc759_check_out.txt`。
- 构建：`out/build759.log`（`HVIGOR_EXIT=0`，22m13s）；最终 HAP `release/onemore-2.1.0-rc759-debug-signed.hap`。
- 真机：`out/verify/rc759_smoke/`（summary.json + 31 png + 31 ui json + lumina.json）、`out/verify/rc759_smoke_part{1,2,3}.log`（DONE 3/3、12/12、16/16）；`out/verify/rc759_ui/`（summary.json + 12 png + 12 ui json + settings_scrolled_summary.json + 4 张滚动截图）、`out/verify/rc759_ui.log`、`out/verify/rc759_settings_scroll.log`；驱动 `out/rc759_smoke.cjs`、`out/rc759_ui.cjs`、`out/rc759_settings.cjs`。
- 静态与元数据：`out/verify/rc759_gates.txt`、`rc759_selfcheck.txt`、`rc759_ai_direct.txt`、`rc759_check_out.txt`、`rc759_meta.json`。

## 七、边界与后续

- 翻译由模型产出并自动校验，**无人工母语审校**；ro/fil 未做全量回译。
- 真机矩阵为猜球全 28 语 + ro/fil 首页/规则页 4 组 + 设置页滚动核验新芯片 4 组；其余 436 款游戏、统计/成就墙/风格包/周期任务/局域网/桌面卡片未逐页实拍 ro/fil。
- `LangCultureBg.SLICE` 仍 18 语，ro/fil（以及 uk/sv/da/nb/ms/el/fi/cs）游戏背景回退原图（`art=default` 已实测）；新语种专属文化背景图未生成。
- 设置页语言芯片列表已到 28 项，最后两枚芯片位于首屏折叠线下方（需滚动才能看到）——属列表长度增长的自然结果，滚动后可正常选中；后续可考虑语言区增高/双列或"最近使用"置顶优化（未在本轮改动）。
- `check_i18n.py`（非 51 道内）报 EXTRA 58 条缺 ja/ru/fr 为 HEAD 既有欠账，非本轮引入；HowTo 的 pl/tr/nl 个别条数历史差异仍在。
- 后续：**B 批 RTL**（fa 波斯语 / ur 乌尔都语 / he 希伯来语：需扩展 `I18n.isRTL()` 与 RTL 清单、按 `docs/RTL-检查清单.md` 逐语真机验收）；**C 批字体先行**（mr 马拉地语 / th 泰语 / bn 孟加拉语 / ta 泰米尔语 / te 泰卢固语 / gu 古吉拉特语 / pa 旁遮普语：先验证系统字体、必要时打 Noto 子集与 Canvas 字体链）；新语种文化背景补齐；多游戏 × 28 语矩阵；既有 EXTRA/HowTo 欠账清理；豆包放量生图继续。**模拟器已停**。
