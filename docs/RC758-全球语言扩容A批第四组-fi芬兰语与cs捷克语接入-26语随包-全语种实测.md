# RC758：全球语言扩容 · A 批第四组 —— 新增 **fi 芬兰语** 与 **cs 捷克语**（26 语随包）

> 2026-12-27 中午｜起点为已验证的 RC757（`fc800357`，24 语）。本轮按 `out/i18n_expand/i18n_expansion_plan.md` 的 A 批顺序新增 **fi（suomi / Finnish 芬兰语）** 与 **cs（čeština / Czech 捷克语）**：随包语言 **24 → 26**，每语补齐约 **9,984 格**（DICT 7,180 + GAME_TAGLINE 437 + GAME_NAME 439 + EXTRA 573 + HowTo 1,345 + 桌面卡片 10），两语合计 **19,968 格**。两语均为拉丁字母文字，但带丰富变音符：fi 用 `ä ö`（以及 `å` 借用），cs 用 `á č ď é ě í ň ó ř š ť ú ů ý ž`；onemore7 真机实测全部字形正常渲染、无豆腐块。本轮无游戏玩法规格改动（纯语言扩容 + 接线 + 门禁），未触碰 GShellGame/GamesTab 等上一轮修复的布局。

## 一、最终包与构建

- 起点 HEAD `fc800357c25f8fc1c441d4bc278d43d8b6416c9a`（RC757，clean，24 语）。旧包 RC757：322,332,516 B，SHA `b57d4bdc…bda3d8`。
- 最终 [onemore-2.1.0-rc758-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc758-debug-signed.hap>)：**324,127,884 B ≈ 309.11 MiB**，SHA-256 **`8e3a9989246c55c0fdcf62eda229d2655866e93faf8cfd3d1f74b2996cf0320b`**，release 与 entry 同 SHA，较 RC757 **+1,795,368 B**。
- 构建记录：单次增量构建 `BUILD SUCCESSFUL in 16 min 21 s 117 ms`（11:40:36→11:56:58；CompileArkTS 15 min 50 s 86 ms、PackageHap 5 s 729 ms；`HVIGOR_EXIT=0`，日志 `out/build758.log`）。
- onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798344012784`。

## 二、翻译与合并

- 8 路翻译子智能体并行（`r758-dict1..5`、`r758-small`、`r758-howto1`、`r758-howto2`），规范 `out/rc758_t/SPEC.md`（fi 现代标准书面芬兰语、cs 标准捷克语 spisovná čeština；术语表、占位符/字符集硬规则、参考列 en/de/ru/sv 仅作意思参考）。
- 输入分片 `out/rc758_t/in/`：DICT 1,423 + 2,152 + 1,713 + 1,195 + 697 = 7,180 行；howto_1 301 款（932 条 tips）、howto_2 136 款（413 条 tips）共 437 款 1,345 条；small（EXTRA 571、标语 437、名称 439、卡片 10）。
- `node out/rc758_t/check_out.cjs all` → **CHECK_OUT ALL_OK**（`out/rc758_check_out.txt`）：覆盖/唯一性/非空/占位符集合/无汉字假名/全角标点，加 fi 禁捷克语字母（ě ř ů ť ď ň）、cs 无斯洛伐克语特征扫描；输出 0 条问题。
- `merge.cjs` 合并：DICT 7,180/7,180 行追加 `"fi"`/`"cs"` 尾列（25 存储列）；EXTRA 573、GAME_TAGLINE 437、GAME_NAME 439 匹配 573/437/439、skipped 0；StatsCard 四表 10 串；HowTo 437 款 ×2 语（1,345 条/语）追加进 `GameHowTo.ets`。
- 手工定稿（与 ms/el 同款短文案，避免首页裁切；fi/cs 各 19 字符）：`按喜好挑游戏` → fi `Valitse maun mukaan` / cs `Vyberte podle chuti`；`按「{0}」找：` → fi `Hae ”{0}”: ` / cs `Hledat „{0}“: `；`碎片时间，随时开局` → fi `Hetki aikaa – aloita milloin vain` / cs `I chvilka stačí – začněte kdykoli`。
- **质检修正①（名称串味门禁）**：`check_name_poison.py` 命中 freecell 的 GAME_TAGLINE cs 译文 `Klasický solitaire – čtyři volná místa`（规则禁止 solitaire 系列之外的名称/标语出现 `Solitaire` 词）→ 改为捷克语自然表达 **`Klasická karetní hra – čtyři volná místa`**（同值同步回 `out/rc758_t/out/tagline_1.out.part06.jsonl`，i=406）。
- **质检修正②（自检护栏抓出合并脚本 bug）**：`merge.cjs` 的 StatsCard 卡片段残留 RC757 字面键 `.ms/.el`，初合并把 `'ms': 'undefined', 'el': 'undefined'` 追加进四表（fi/cs 未写入）；RC758 护栏子条件 `'fi': in StatsCard` 失败（自检 100/101）→ 修复 `StatsCardAbility.ets` 四表为正确 fi/cs 值（`T_TODAY_YET` fi `Tänään ei vielä pelattu` / cs `Dnes ještě nehráno`；`T_TODAY_DONE` fi `Tänään käyty` / cs `Dnes odškrtnuto`；`T_FOOTER` fi `Yhteensä {n} peliä · napauta ja pelaa` / cs `Celkem {n} her · klepněte a hrajte`；`T_TIERS` 七档各 7 项），并把 `merge.cjs` 卡片段改为 `L1/L2` 通用索引。

## 三、代码与资源改动

| 文件 | 改动 |
|---|---|
| `core/I18n.ets` | `Lang` 加 `FI = 'fi'`、`CS = 'cs'`；`LANGS` 追加 `{ code: Lang.FI, native: 'Suomi', zh: '芬兰语', flag: '🇫🇮' }`、`{ code: Lang.CS, native: 'Čeština', zh: '捷克语', flag: '🇨🇿' }`（24→26 项）；`EXTRA`(573)/`GAME_TAGLINE`(437)/`GAME_NAME`(439) 每行追加 `"fi"`/`"cs"`；`按喜好挑游戏` 等短文案定稿 |
| `core/GameI18n.ets` | `DICT` 7,180 行各追加 `"fi"`/`"cs"` 尾列（23→25 存储列，14,360 格） |
| `core/GameHowTo.ets` | 接口加 `fi?: string[]; cs?: string[];`；437 款各加 fi/cs 两个数组（各 1,345 条，共 2,690 格） |
| `pages/GuidePage.ets` | `tipsForLang()` 加 `else if (lang === 'fi') { arr = h.fi; } else if (lang === 'cs') { arr = h.cs; }` |
| `components/SettingsTab.ets` | `flagArt()` 加 `if (code === 'fi') { return $r('app.media.fl_fi'); }`、`if (code === 'cs') { return $r('app.media.fl_cs'); }` |
| `formwidget/StatsCardAbility.ets` | 四表（`T_TODAY_YET`/`T_TODAY_DONE`/`T_FOOTER`/`T_TIERS`）加 fi/cs |
| `resources/base/media/fl_fi.png` | 新旗：白底蓝色北欧十字（竖臂按芬兰国旗比例偏向旗杆侧），**227 B**，SHA-256 `0bb092963da9307b80f0fd08900f4bf8446a5e4b7e854f91b502e7ee32f4e407`，96×64 RGB |
| `resources/base/media/fl_cs.png` | 新旗：上白下红 + 靠旗杆侧蓝色三角，**339 B**，SHA-256 `c4d92f41dc63e25ce3810222a98dd13a7be5d34a2ae53929ab38462d10efd4bf`，96×64 RGB |

（新旗均用 Pillow 脚本 `out/rc758_t/gen_flags.py` 生成，几何与既有 `fl_my.png`/`fl_gr.png` 一致：96×64 深底 + 12..84×17..47 旗面；生成后目视核对图案正确。）

## 四、工具与门禁（14 个文件）

- 语种清单与阈值：`check_i18n.py`（LANGS/LANGS_REQ/LANGS10 +fi/cs）、`check_i18n_coverage.py`（REQ12/EX15）、`check_i18n_placeholders.py`（thinRow `<23`→`<25`）、`check_i18n_language_hygiene.py`（TARGET15 +fi/cs；SCRIPT_LANGS 不改，fi/cs 为拉丁字母）、`check_dict_langs.py`（`<23`→`<25`、`full25=%d`、目标 26：zh + 25 译语）、`check_howto_langs.py`（`<18`→`<20`、全部 ≥20）、`check_howto_untranslated.py`（+fi/cs）、`check_name_langs.py`（LANGS 集合 +fi/cs、`MIN = 21`→`23`）、`check_style_pack_integrity.py`（EXPECT_LANGS +fi/cs）、`check_lan_item.py` / `check_lan_replay.py` / `check_lan_restart.py` / `check_lan_watch.py`（langs +fi/cs、`>= 18`→`>= 20`）。
- `selfcheck_ai_guardrails.py`：9 处语种清单 +fi/cs、`loc18` 集合、memory 计数 23→25、横幅 `RC758_GUARDRAIL_SELFCHECK`；新增 **RC758 护栏**（FI/CS 枚举与 LANGS 两项、DICT 7,180 行含 fi/cs、三表计数 ≥1449、HowTo 437 块含 `\n    fi: [` / `\n    cs: [` 与接口、GuidePage/SettingsTab 精确接线、StatsCard `'fi':`/`'cs':`、`fl_fi.png`/`fl_cs.png` 字节 + SHA + 96×64 PNG 签名），自检 **100 → 101** 项。

## 五、验证（onemore7 真机 + 静态）

- **门禁**：`GATES PASS 51/51`（含 NAMEPOISON PASS、STYLEPACK_INTEGRITY PASS、名称串味修正后）、`RC758_GUARDRAIL_SELFCHECK PASS 101/101`、`AICHECK 57/57` + `ADVISORY_INLINE 3/3`。
- **语种门禁细节**：`DICTLANG rows=7177 full25=7177 below=0`（全部 25 语）；`I18NLANG PASS rows=7180 hanChecked=165140 hanLegacy=0 scriptChecked=50260 scriptLegacy=0 latinLegacy=12 latinAllow=12 violations=0`；`I18NTITLE PASS names=439 taglines=437 nameValues=10155 tagValues=10167 violations=0`；`I18NCOV PASS games=437 howto12min3=437 name15=437 tag15=437 enFields=437`；`HOWTOLANG total=437 under12=0`（全部 ≥20 语）。
- **猜球 26 语矩阵**：**29/29** 全过——浅色 zh/fi/cs 3 组 + 深色全部 26 语（zh、zh-Hant、en、ja、ko、es、fr、de、pt、ru、it、ar、tr、vi、id、hi、nl、pl、uk、sv、da、nb、ms、el、fi、cs）；29 组 ready=true、art=expected（match 29/29）、大图 `[60,285][1020,1995]` 与 origBounds 相等（eq 29/29）；29 张截图 SHA 互异；背景亮度 浅 224.8–244.7 / 深 6.1–32.9；fi/cs 无专属文化背景 `art=default` 回退原图（与 uk/sv/da/nb/ms/el 相同）。
  - fi 游戏页文本：`Kuppipeli / Helppo / Osuma 0/4 / Sekoita 4 kertaa / Tila / Pikavalinta / Minkä kulhon alla pallo on? / Aloita alusta / Läpäisy: 4 tasoa putkeen; jokainen taso lisää 2 sekoitusta`
  - cs 游戏页文本：`Skořápková hra / Lehká / Trefa 0/4 / Zamíchat 4 krát / Stav / Rychlá volba / Pod kterou miskou je míček? / Restart / Splnění: 4 úrovní v řadě; každá úroveň přidá 2 zamíchání`
- **界面 4 组（浅/深 × fi/cs）全部通过**（`rc758_ui.cjs`，12 张截图 + ui dump）：
  - fi 首页：`Kerää vielä 54 kokemuspistettä, niin nouset tasolle / 46% / 2 päivää / Valitse maun mukaan / Näytä ▼ / Tämän päivän peli / Ruudukkosiirtymä · Liiku siirtymäohjeiden mukaan / Aloita › / Satunnainen peli`；底栏 `Pelit / Tilastot / Asetukset`。
  - cs 首页：`Zbývá 54 zkušeností do další úrovně / 46% / 2 dní / Vyberte podle chuti / Rozbalit ▼ / Dnešní hra / Posun mřížkou · Pohybujte se podle pokynů k posunu / Začít › / Náhodná hra`；底栏 `Hry / Statistiky / Nastavení`。
  - 设置页：26 个语言芯片，尾部新增 `Suomi`（芬兰旗）与 `Čeština`（捷克旗，界面高亮选中），前有 `Bahasa Melayu`、`Ελληνικά` 等；fi `Asetukset`、cs `Nastavení` 全语种界面文案正常。
  - 规则页（MathGuess `math_guess`）：fi `Näin pelaat / Lukuarvaus / Tila / Yhdellä lauseella / Arvaa luku puolittamalla / Ensimmäinen askel / Salainen luku on välillä 1–100, ja sinulla on 7 arvausta. / Pelin kulmakivet / …`；cs `Jak hrát / Hádání čísel / Prostorové / Jednou větou / Hádejte číslo půlením / První krok / Tajné číslo je mezi 1 a 100 a máte 7 pokusů. / Klíčové body / … / Úspěchy této hry / První dokončení / Zdatný / Mistr / Velmistr`（fi/cs 变音符全部正常，guideOpened=true ×4、guideCjk=0）。
- **目视截图**（已逐张看图）：`out/verify/rc758_smoke/dark_fi.png`、`light_cs.png`、`out/verify/rc758_ui/home_light_fi.png`、`home_light_cs.png`、`home_dark_fi.png`、`settings_light_cs.png`、`guide_light_cs.png` 等。

## 六、证据与复算

- 翻译：`out/rc758_t/`（SPEC、in、out 全部分片、check_out.cjs、merge.cjs、merge_howto_fix.py、gen_flags.py、patch_tools.cjs、syntax_check.cjs、lumina.py）；`out/rc758_check_out.txt`。
- 构建：`out/build758.log`（`HVIGOR_EXIT=0`，16m21s）；最终 HAP `release/onemore-2.1.0-rc758-debug-signed.hap`。
- 真机：`out/verify/rc758_smoke/`（summary.json + 29 png + 29 ui json + lumina.json）、`out/verify/rc758_smoke_part{1,2,3}.log`（DONE 3/3、12/12、14/14）；`out/verify/rc758_ui/`（summary.json + 12 png + 12 ui json）、`out/verify/rc758_ui.log`。
- 静态与元数据：`out/verify/rc758_gates.txt`、`rc758_selfcheck.txt`、`rc758_ai_direct.txt`、`rc758_check_out.txt`、`rc758_meta.json`；`git show --stat` 见提交。
- 真机命令复算：`hdc shell aa start -b com.andrewoscar.onemore -a EntryAbility --ps gameId shell_game --ps lang fi --ps theme dark --ps diff easy`，再 `uitest dumpLayout` / `screenCap`；驱动 `out/rc758_smoke.cjs 1|2|3`、`out/rc758_ui.cjs`。

## 七、边界与后续

- 翻译由模型产出并自动校验，**无人工母语审校**；fi/cs 均未做全量回译。
- 真机矩阵为猜球全 26 语 + fi/cs 首页/设置/规则页 4 组；其余 436 款游戏、统计/成就墙/风格包/周期任务/局域网/桌面卡片未逐页实拍 fi/cs。
- `LangCultureBg.SLICE` 仍 18 语，fi/cs 游戏背景回退原图（`art=default` 已实测）；六新语（uk/sv/da/nb/ms/el/fi/cs 中的非 18 语）专属文化背景图未生成。
- `check_i18n.py`（非 51 道内）报 EXTRA 58 条缺 ja/ru/fr 为 HEAD 既有欠账，非本轮引入；HowTo 的 pl/tr/nl 个别条数历史差异仍在。
- 后续：A 批余下 2 语 **ro 罗马尼亚语、fil 菲律宾语**；B 批 RTL（fa/ur/he，需扩 `I18n.isRTL()` 与 RTL 清单）；C 批字体先行（mr/th/bn/ta/te/gu/pa，先补 Noto 子集与 Canvas 字体链）；多游戏 × 26 语矩阵；文化背景补齐；豆包放量生图继续。**模拟器已停**。
