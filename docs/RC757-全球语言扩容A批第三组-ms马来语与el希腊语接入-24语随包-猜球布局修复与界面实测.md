# RC757：全球语言扩容 · A 批第三组 —— 新增 **ms 马来语** 与 **el 希腊语**（24 语随包，首个希腊字母文字）+ 奥森反馈两处视觉修复（猜球页面垂直均衡、首页「展开 ▼」长语种裁切）

> 2026-12-27 中午｜起点为已验证的 RC756（`504816ca`，22 语）。本轮按 `out/i18n_expand/i18n_expansion_plan.md` 的 A 批顺序新增 **ms（Bahasa Melayu）** 与 **el（Ελληνικά，现代标准希腊语单调拼写）**：随包语言 **22 → 24**，每语补齐约 **9,984 格**（DICT 7,180 + GAME_TAGLINE 437 + GAME_NAME 439 + EXTRA 573 + HowTo 1,345 + 桌面卡片 10），两语合计 **19,968 格**；el 是工程首个**希腊字母**随包语言，hygiene/titles 门禁新增 `SCRIPT_LANGS['el']` 希腊字母规则（U+0370–03FF）。同时按奥森真机反馈修复：① **猜球（GShellGame）页面内容偏上、底部大片留白**；② ms/el 首页「按喜好挑游戏」行 `Kembangkan ▼`/`Ανάπτυξη ▼` 被挤出屏幕。

## 一、最终包与构建

- 起点 HEAD `504816ca207754f01f75557d02ad24f1f8962a89`（RC756，clean）。旧包 RC756：320,048,033 B，SHA `fa04cabc…a00911`。
- 最终 [onemore-2.1.0-rc757-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc757-debug-signed.hap>)：**322,332,516 B ≈ 307.40 MiB**，SHA-256 **`b57d4bdc5713bcdc7e29da722a7114ac21fbe294ad7494457e36c6e185bda3d8`**，release 与 entry 同 SHA，较 RC756 **+2,284,483 B**。onemore7 安装成功：version 2.1.0 / versionCode 2100001，`updateTime=1798341128012`。
- 构建记录：① 语言全量构建 `BUILD SUCCESSFUL in 26 min 56 s 788 ms`（09:24:01→09:51:08；CompileArkTS 26m10.0s、PackageHap 4.7s，新增两列后大文件全量重编译；HAP 322,328,897 B `d7c2be26…`）；② 猜球布局修复重建 `BUILD SUCCESSFUL in 19 min 55 s 359 ms`（10:06:48→10:26:49；322,332,369 B `50dddbf3…`）；③ 首页 tagEntry/ms·el 译文修复重建 `BUILD SUCCESSFUL in 1 min 10 s 127 ms`（11:08:12→11:09:26，增量 CompileArkTS 43.0s / PackageHap 4.7s）→ 最终 `b57d4bdc…`。

## 二、改动

### 2.1 代码（8 个 `.ets` + 2 张旗）

| 文件 | 改动 |
|---|---|
| `core/I18n.ets` | `Lang` 加 `MS = 'ms'`、`EL = 'el'`；`LANGS` 追加 `{ code: Lang.MS, native: 'Bahasa Melayu', zh: '马来语', flag: '🇲🇾' }`、`{ code: Lang.EL, native: 'Ελληνικά', zh: '希腊语', flag: '🇬🇷' }`（共 24 项）；`GAME_TAGLINE` 437 / `GAME_NAME` 439 / `EXTRA` 573 行逐行加 ms/el；`按喜好挑游戏` 的 ms 改 `Pilih ikut citarasa`、el 改 `Διαλέξτε κατά προτίμηση`（避免首页该行过长） |
| `core/GameI18n.ets` | `DICT` 7,180 行逐行在对象末尾追加 `"ms"`、`"el"`（每行 23 个存储译语列） |
| `core/GameHowTo.ets` | `HowTo` 接口加 `ms?: string[]; el?: string[];`；437 款各追加 ms/el 数组（各 1,345 条，与 zh 一一对应；多行格式） |
| `pages/GuidePage.ets` | `tipsForLang` 加 `ms → h.ms`、`el → h.el` 分支 |
| `components/SettingsTab.ets` | `flagArt` 加 `ms → app.media.fl_my`、`el → app.media.fl_gr` |
| `formwidget/StatsCardAbility.ets` | `T_TODAY_YET/T_TODAY_DONE/T_FOOTER/T_TIERS` 四表加 ms/el（取翻译产出 `card_1` 的 10 串/语） |
| `games/GShellGame.ets` | **奥森反馈修复①**：提示/统计固定在顶部；三杯 + 提示语 + 重开 + 判定收进下方弹性 `Column`（`.width('100%').layoutWeight(1).justifyContent(Bp.isShort() ? FlexAlign.Start : FlexAlign.Center)`），高屏在剩余高度内垂直居中、矮屏保持原紧凑顶对齐；纯展示层，不改玩法/判定/计分/日志 |
| `components/GamesTab.ets` | **奥森反馈修复②**：`tagEntry()` 行标题 Text 加 `.layoutWeight(1).maxLines(1).textOverflow(Ellipsis)` 并去掉 `Blank()`，长语种标题省略而右侧「展开 ▼/收起 ▲」始终完整可见（zh 等短语言视觉不变） |
| `resources/base/media/fl_my.png` | 355 B，96×64 RGB：红白 14 条纹 + 蓝底黄新月星（马来西亚旗）；SHA-256 `0bdc1c446b485a21daa58ff37f97237a9894df5ccf7a7255430c3903e4445151` |
| `resources/base/media/fl_gr.png` | 269 B，96×64 RGB：蓝白 9 条纹 + 蓝底白十字旗角（希腊旗）；SHA-256 `bea592a0859796d3711c2e993a6fce1558e85580989c6d78d03355f57868018f` |

### 2.2 翻译（19,968 格）

| 面 | 行/条 | ms+el 格数 |
|---|---:|---:|
| DICT（`GameI18n.ets`） | 7,180 | 14,360 |
| `GAME_TAGLINE` | 437 | 874 |
| `GAME_NAME` | 439 | 878 |
| `EXTRA` | 573 | 1,146 |
| HowTo（437 款） | 1,345 | 2,690 |
| 桌面卡片 / 称号档位 | 10 | 20 |
| **合计** | **9,984 条/语** | **19,968** |

- 8 路子智能体并行：5 路 DICT 分片（1423/2152/1713/1195/697 行）+ 1 路小表 + 2 路 HowTo（301/136 款）；输入带 zh 原文 + en/ru/de/sv 参考；规范 `out/rc757_t/SPEC.md`（ms/el 术语表；el 希腊字母硬规则：含拉丁字母的值必须同时含希腊字母，AI→ΤΝ、OK→Εντάξει、XP→Πόντοι εμπειρίας、LV→Επίπεδο、CPU→Επεξεργαστής、LAN→Τοπικό δίκτυο；名称音译 Μπαγκ-Τσαλ/Χιντάτο/Σουντόκου；纯数字 `2048` 允许）。
- 执行过程：翻译中途 DSH 更新重启，按已落盘部分计算缺失索引生成 `in_resume/`，8 路续译与旧会话恢复并行，出现并发重复分片（dict_1/2/3）——按 design 归并去重（保留完整 `dict_*.out.jsonl` 或单套分片，重复 resume 分片移入 `_superseded_*`/`_scratch_dict2`），最终 `node out/rc757_t/check_out.cjs all` 11 个 base **ALL_OK**（dict_1 1423、dict_2 2152、dict_3 1713、dict_4 1195、dict_5 697、extra 571、tagline 437、name 439、card 10、howto_1 301、howto_2 136）。
- 2 条 4 空格缩进 EXTRA 手工补译：`按「{0}」找：` → ms `Cari «{0}»: ` / el `Αναζήτηση για «{0}»: `；`碎片时间，随时开局` → ms `Masa lapang – mula bila-bila masa` / el `Ελεύθερος χρόνος – ξεκινήστε όποτε θέλετε`。

### 2.3 门禁与自检（16 个工具文件 + RC757 护栏）

- 同步 24 语：`check_i18n.py`（LANGS/LANGS_REQ/LANGS10 + ms/el）；`check_i18n_coverage.py`（REQ12/EX15 + ms/el）；`check_i18n_placeholders.py`（thinRow 21→23）；`check_i18n_language_hygiene.py`（TARGET15 + ms/el；**新增 `SCRIPT_LANGS['el'] = [\u0370-\u03ff]`**）；`check_i18n_titles_hygiene.py`（**新增 `SCRIPT_LANGS['el']`**）；`check_dict_langs.py`（23 列）；`check_name_langs.py`（LANGS + MIN 19→21）；`check_style_pack_integrity.py`（EXPECT_LANGS + ms/el）；`check_lan_item/replay/restart/watch.py`（语种列表 + `>=16→>=18`）；`check_howto_langs.py`（16→18）；`check_howto_untranslated.py`（+ ms/el）；`check_howto_latin_terms.py`（+ el）。
- `selfcheck_ai_guardrails.py`：所有语种列表 + ms/el，去重/条数 21→23；**新增 RC757 护栏**：Lang/LANGS 24 语注册；hygiene 含 `'el': re.compile(r'[\u0370-\u03ff]')`；I18n 表 ms/el 各 ≥1,449；DICT 7,180 行每行含 `"ms":` 与 `"el":`；HowTo 437 块均含 ms/el 且接口有字段；GuidePage/SettingsTab/StatsCard 接线；fl_my/fl_gr 字节+SHA+PNG 头+96×64；横幅 `RC757_GUARDRAIL_SELFCHECK`，总数 **99→100**。
- 结果：`GATES PASS 51/51`、`RC757_GUARDRAIL_SELFCHECK PASS 100/100`、`AICHECK 57/57` + `ADVISORY_INLINE 3/3`；`DICTLANG PASS（全部 7177 行 23 语）`；`I18NLANG PASS rows=7180 hanChecked=150780 hanLegacy=0 scriptChecked=50260 scriptLegacy=0 latinLegacy=12 latinAllow=12 violations=0`；`I18NTITLE PASS names=439 taglines=437 nameValues=9277 tagValues=9293 hanHits=0 latinLegacy=9 latinAllow=9 violations=0`；`I18NCOV PASS games=437 howto12min3=437`；`HOWTOLANG total=437 under12=0`（全部 ≥18）；`NAMEPOISON PASS`；`STYLEPACK_INTEGRITY PASS`。
- 既有欠账（非本次引入）：`tools/check_i18n.py`（不在 51 道内）报 EXTRA 58 条缺既有 ja/ru/fr（HEAD `504816ca` 同样）；ms/el 在 573 条 EXTRA 零缺失。

## 三、奥森反馈的视觉修复（真机前后数值 + 目视）

### 3.1 猜球（GShellGame）页面偏上 → 垂直均衡

- 现象（奥森真机截图 + UI 树复现）：内容 Column `.justifyContent(FlexAlign.Start)` 顶对齐，判定文字底边 y=**1628**（容器底 1995，底部空 **367px** ≈ 内容区 21%），三杯以上全挤在上半屏。
- 修复：顶部保留 DemoBar/HintBar/统计行；把「三杯 Row + 提示语 + 重开按钮 + 判定」包进弹性 `Column`（`layoutWeight(1)`，高屏 `FlexAlign.Center`、矮屏 `FlexAlign.Start`）。
- 修复后（`out/rc757_layout.cjs`，最终修复包 `50dddbf3…`，GShellGame 代码与最终包相同）：弹性块 Column `[60,726][1020,1995]`；判定文字底边 y=**1812**（pt/el/ms）/ **1791**（zh）；底部留白 **183–204px**（与统计行到三杯的上方间距对称）；三杯中心 ≈ 屏幕中线。示例文本：pt `Debaixo de qual tigela está a bola? / Reiniciar / Aprovado: 4 níveis seguidos; cada nível soma 2 embaralhadas`；zh `球在哪个碗下? / 重开 / 判定：连中 4 关通关；每过一关多洗 2 次`；el `Κάτω από ποιο μπολ είναι η μπάλα; / Επανεκκίνηση / Κρίση: 4 επίπεδα συνεχόμενα για να περάσετε· κάθε επίπεδο προσθέτει 2 ακόμα ανακατέματα`。目视 `out/verify/rc757_layout/layout_dark_pt.png`（奥森同场景深色）、`layout_light_zh.png`、`layout_light_el.png`：三杯/提示/按钮/判定均匀分布，背景插画在底部自然透出，无大片空白。

### 3.2 首页「按喜好挑游戏」行长语种裁切

- 现象（ms 首页实拍）：`Pilih permainan mengikut citarasa` 过长把右侧 `Kembangkan ▼` 挤出屏（显示成 `Kembanka`）；el `Ανάπτυξη ▼` 同样被裁。
- 修复：`GamesTab.tagEntry()` 标题 `.layoutWeight(1).maxLines(1).textOverflow(Ellipsis)`、移除 `Blank()`；ms/el 该键译文缩短为 `Pilih ikut citarasa` / `Διαλέξτε κατά προτίμηση`。
- 修复后（最终包 `b57d4bdc…`，`out/rc757_homefix.cjs`）：ms 首页文本完整含 `Pilih ikut citarasa` + `Kembangkan ▼`（`home_fix_light_ms.png` 目视无裁切）；el 完整含 `Διαλέξτε κατά προτίμηση` + `Ανάπτυξη ▼`（`home_fix_light_el.png` 目视无裁切）。

## 四、真机验收（onemore7 模拟器）

- **猜球 24 语矩阵 27 样本**（`out/rc757_smoke.cjs`：浅 zh/ms/el + 深全 24 语）：**27/27 ready、27/27 art 期望匹配、27/27 bigOk**（bounds 全部 `[60,285][1020,1995]`）；uk/sv/da/nb/ms/el `art=default` 回退原图（文化背景仍 18 语 / 36 张）；**27 张截图 SHA 互异**；亮度 浅 224.8–244.7 / 深 6.1–32.9；ms 可见文本 `Permainan Cengkerang / Mudah / Teka betul / Kocak / 4 kali / Status / Pilihan pantas / Di bawah mangkuk manakah bola itu?`，el `Παιχνίδι με Κύπελλα / Εύκολο / Σωστή μαντεψιά / Ανακάτεμα / 4 φορές / Κατάσταση / Γρήγορη επιλογή / Κάτω από ποιο μπολ είναι η μπάλα;`（cjk=0）。矩阵 27/27 在布局修复后构建 `50dddbf3…` 上跑完；最终包 `b57d4bdc…`（仅 GamesTab 布局 + 2 条首页标题译文变化）复跑 part1 浅色 zh/ms/el **3/3**。
- **界面 4 组（浅/深 × ms/el）**（`out/rc757_ui.cjs` + `rc757_elguide2.cjs`）：
  - 首页 ms：`One More / MS / LV 1 / Kumpul 54 mata pengalaman lagi untuk naik tahap / 46% / 2 hari / Pilih ikut citarasa / Kembangkan ▼ / Pusingan hari ini / Anjakan Grid · Bergerak mengikut arahan anjakan / Mula › / Main satu pusingan rawak / Semua / Kegemaran saya / Permainan papan 45 / Bejeweled / Tukar dan hapuskan permata / Breakout / Penembak Buih / Dam / Permainan / Statistik / Tetapan`（CJK=0；`home_fix_light_ms.png` 目视）；el：`EL / Μαζέψτε ακόμη 54 πόντους εμπειρίας για να ανεβείτε επίπεδο / 2 ημέρες / Διαλέξτε κατά προτίμηση / Ανάπτυξη ▼ / Ο γύρος της ημέρας / Μετατόπιση Πλέγματος · Κινήσου με εντολές μετατόπισης / Έναρξη › / Ένας τυχαίος γύρος / Όλα / Αγαπημένα μου / Επιτραπέζια 45 / Μπεζούελντ / Μπρέικαουτ / Σκοπευτής Φυσαλίδων / Ντάμα / Παιχνίδια / Στατιστικά / Ρυθμίσεις`（CJK=0；`home_fix_light_el.png` 目视）。
  - 设置页（浅/深 × ms/el）：ms `Tetapan / Sesuaikan mengikut citarasa anda – boleh ubah bila-bila masa / Penampilan / Mod penampilan / Cerah / Gelap / Ikut sistem / Bahasa / Selepas ditukar, paparan berubah serta-merta dan nama permainan turut bertukar`；el `Ρυθμίσεις / Ρυθμίστε τα όπως σας βολεύει, αλλάζουν οποτεδήποτε / Εμφάνιση / Λειτουργία εμφάνισης / Φωτεινό / Σκοτεινό / Σύμφωνα με το σύστημα / Γλώσσα / Μετά την αλλαγή, η διεπαφή αλλάζει αμέσως και τα ονόματα παιχνιδιών αλλάζουν μαζί`；**24 个语言芯片**含 `Bahasa Melayu`（马来西亚旗）与 `Ελληνικά`（希腊旗，浅色选中高亮；`settings_light_el.png` 目视，列表可滚动，选中芯片位于底部）；深色正常。
  - 规则页（MathGuess，浅/深 × ms/el）：ms `Cara bermain / Teka Nombor / Ruang / Satu ayat / Teka nombor secara dua bahagi / Langkah pertama / 1 / Nombor rahsia berada antara 1 hingga 100 dan anda diberi 7 peluang / Inti pati permainan / 2 / Selepas setiap tekaan, anda akan diberitahu sama ada terlalu besar atau terlalu kecil — sempitkan julat seperti carian binari / 3 / Teka dengan betul dalam 7 cubaan untuk lulus; jika cubaan habis, anda gagal / Pencapaian permainan ini 0 / 4`；el `Πώς να παίξετε / Μάντεψε τον Αριθμό / Χώρος / Μία φράση / Μάντεψε τον αριθμό με διχοτόμηση / Πρώτο βήμα / 1 / Ένας μυστικός αριθμός βρίσκεται ανάμεσα στο 1 και το 100 και έχετε 7 ευκαιρίες / Βασικά σημεία παιχνιδιού / 2 / Μετά από κάθε εικασία σας λέει αν πέσατε πιο ψηλά ή πιο χαμηλά — στενέψτε το εύρος σαν δυαδική αναζήτηση / 3 / Βρείτε τον σωστό αριθμό μέσα σε 7 προσπάθειες για να περάσετε· αν εξαντληθούν οι προσπάθειες, αποτυγχάνετε`（`guide_light_el.png` 目视：希腊字形全部正常渲染，无豆腐块）。el 规则页首轮驱动 `guide=false` 因希腊问号是 `;` 不在 `[?？؟]` 集合——改为接受希腊问号/表头帮助图标几何后 light+dark 均成功（18 条文本）。
- 证据：`out/verify/rc757_smoke*`、`rc757_layout*`、`rc757_ui*`、`rc757_elguide2.log`、`rc757_homefix.log`、`out/rc757_check_out.txt`、`out/rc757_selfcheck.txt`、`out/rc757_gates.txt`、`out/rc757_ai_direct.txt`。**模拟器已停**。

## 五、边界与后续

- **翻译审校口径**：19,968 格由 8 路子智能体产出 + 程序化自检（覆盖/占位符/长度/无汉字/el 希腊字母/数字保留/ms 非印尼语）+ 51 道门禁 + 100 条自检；**无人工母语审校 / 全量回译**。
- **字体**：el 依赖系统字体（未打包字体）；onemore7 实测希腊字母（含 ά έ ή ί ό ύ ώ ς）全部正常渲染；其他 ROM 的系统希腊字体覆盖未多机型验证。
- **真机覆盖**：猜球全 24 语 + 首页/设置/规则页在 ms/el 浅深 4 组实拍；其余 436 款游戏与统计/成就墙/风格包选择器/周期任务/局域网大厅/桌面卡片未逐页实拍 ms/el（文案全量覆盖并由门禁静态保障）；成就墙既有 64 对无 EXTRA 等欠账仍为既有行为。
- **文化背景**：`LangCultureBg.SLICE` 仍 18 语，uk/sv/da/nb/ms/el 显示游戏原背景（`art=default` 已实测）；六新语专属文化背景图未生成。
- **既有欠账（非本次引入）**：`check_i18n.py` 报 EXTRA 58 条缺 ja/ru/fr（HEAD 同样）；`HowTo` 的 pl/tr/nl 个别条数与 zh 不一致（历史）。
- **后续**：A 批余下 4 语（fi、cs、ro、fil）；B 批 RTL（fa/ur/he，需扩展 `I18n.isRTL()` 与 RTL 清单验收）；C 批字体先行（mr/th/bn/ta/te/gu/pa，先补 Noto 子集与 Canvas 字体链）；六新语专属文化背景；多游戏×24 语矩阵；豆包放量生图继续。**模拟器已停**。
