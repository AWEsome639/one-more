# RC760：全球语言扩容 B 批（RTL）—— 新增 **fa 波斯语 / ur 乌尔都语 / he 希伯来语**（随包 28→31，4 种 RTL 语言）+ 首页卡片阿拉伯字母标语裁切修复

> 2026-12-27 下午｜起点为已验证的 RC759（`d323c7a0`，28 语）。本轮完成 **B 批 RTL 三语**：**fa（فارسی / 伊朗波斯语）**、**ur（اردو / 乌尔都语）**、**he（עברית / 现代希伯来语）**，随包语言 **28 → 31**（RTL 语言由 1 种 ar 增至 4 种 ar/fa/ur/he）；三语各 9,984 格、合计 **29,952 格**。**`I18n.isRTL()` 由「仅 ar」扩展为 ar/fa/ur/he 四语**——首页/设置/统计/游戏宿主/规则页/局域网大厅已有的 RTL 镜像与箭头翻转逻辑自动对三语生效；hygiene/titles 门禁新增 fa/ur（阿拉伯字母 U+0600–06FF）与 he（希伯来字母 U+0590–05FF）本土地文字规则。同时修复本轮真机 RTL 核验发现的**首页卡片阿拉伯字母标语被底边硬裁**（fa/ur 及既有 ar 同病同修）。

## 一、最终包与构建

- 起点 HEAD `d323c7a006ae31e1fd0c108966f292a07f2c4fcf`（RC759，clean，28 语）。旧包 RC759：326,013,631 B，SHA `d919b71c…d687c039`。
- 最终 [onemore-2.1.0-rc760-debug-signed.hap](<D:/work/one-more/release/onemore-2.1.0-rc760-debug-signed.hap>)：**329,386,431 B ≈ 314.13 MiB**，SHA-256 **`0100b77db206ae60e88fcc352522e5e2c30a993df262d310a3372200fd9ec9b6`**，release 与 entry 同 SHA；较 RC759 **+3,372,800 B**。
- 构建记录：① 语言全量构建 `BUILD SUCCESSFUL in 29 min 27 s 374 ms`（13:54:57→14:24:25；CompileArkTS 28 min 42 s 987 ms、PackageHap 7 s 454 ms；`HVIGOR_EXIT=0`；HAP 329,386,820 B `9980cefd…`，日志 `out/build760_pre_cardfix.log`）；② 卡片裁切修复后的增量重建 `BUILD SUCCESSFUL in 2 min 21 s 892 ms`（15:10:55→15:13:17；CompileArkTS 1 min 28 s 629 ms、PackageHap 9 s 906 ms；`HVIGOR_EXIT=0`；最终 HAP 329,386,431 B `0100b77d…`，较 interim −389 B；日志 `out/build760.log`）。
- onemore7 最终安装：version 2.1.0 / versionCode 2100001，`updateTime=1798355993802`。

## 二、翻译与合并（每语独立分片，15 路并行）

- 本轮采用「**每语种独立分片、每片只写一种语言**」派工：15 路子智能体 = fa/ur/he × {dict_1/2/3（DICT 7,180 行按 2,394/2,394/2,392 切三段）、small（EXTRA 571+标语 437+名称 439+卡片 10）、howto（437 款 1,345 条）}。规范 `out/rc760_t/SPEC.md`。
- 每语 9,984 格：DICT 7,180 + GAME_TAGLINE 437 + GAME_NAME 439 + EXTRA 573 + HowTo 1,345 + 卡片 10；三语合计 **29,952 格**。
- 新校验器 `out/rc760_t/check_out.cjs`（`<lang>_<base>` 单语检查 + `all`）：覆盖/唯一/非空/占位符集合/无汉字假名/全角标点，另加 **RTL 专属规则**：fa/ur 含拉丁字母时必须同时含阿拉伯字母；he 含拉丁字母时必须同时含希伯来字母；fa/ur **禁止阿拉伯式 `ي`(U+064A) `ك`(U+0643) `ة`(U+0629)**（须用波斯/乌尔都形式 `ی ک` 等）；he 不得混入阿拉伯字母、fa/ur 不得混入希伯来字母。
  - 开发插曲：`check_out.cjs` 初版 `checkText` 调用沿用了旧签名（多传一个 `lang` 实参）导致所有语言自检 `TypeError`，由 6 路子智能体第一时间反馈，修复两处调用后全部通过——**24 个分片基全部 `OK`、`CHECK_OUT ALL_OK`**（`out/rc760_check_out.txt`）。
- `consolidate.cjs` 汇总为合并文件（DICT 7,180、EXTRA 571、标语 437、名称 439、卡片 10、HowTo 437）；三语版 `merge.cjs` 合并：DICT 7,180/7,180 行追加 `"fa"`/`"ur"`/`"he"` 尾列（27→**30 存储列** = zh + 29 译语）；EXTRA 573、GAME_TAGLINE 437、GAME_NAME 439 匹配 skipped 0；StatsCard 四表 3 语；HowTo 437 款 ×3 语（各 1,345 条）写入 `GameHowTo.ets`。
- 手工定稿（短文案护栏）：`按喜好挑游戏` → fa `انتخاب سلیقهای` / ur `پسند کے مطابق` / he `בחירה לפי טעם`；`按「{0}」找：` → fa `جستجو با «{0}»: ` / ur `«{0}» سے تلاش: ` / he `חיפוש לפי «{0}»: `；`碎片时间，随时开局` → fa `حتی یک لحظه – هر زمان که خواستید شروع کنید` / ur `تھوڑا سا وقت – جب چاہیں شروع کریں` / he `אפילו רגע קטן – מתחילים מתי שרוצים`。翻译产出的展开/收起：fa `نمایش ▼`/`بستن ▲`、ur `دکھائیں ▼`/`چھپائیں ▲`、he `הצג ▼`/`הסתר ▲`。

## 三、RTL 接线与代码改动

| 文件 | 改动 |
|---|---|
| `core/I18n.ets` | `Lang` 加 `FA = 'fa'`、`UR = 'ur'`、`HE = 'he'`；`LANGS` 追加 `{ code: Lang.FA, native: 'فارسی', zh: '波斯语', flag: '🇮🇷' }`、`{ code: Lang.UR, native: 'اردو', zh: '乌尔都语', flag: '🇵🇰' }`、`{ code: Lang.HE, native: 'עברית', zh: '希伯来语', flag: '🇮🇱' }`（28→31 项）；**`isRTL()` 改为 `const c = I18n.current(); return c === Lang.AR || c === Lang.FA || c === Lang.UR || c === Lang.HE;`**；`EXTRA`/`GAME_TAGLINE`/`GAME_NAME` 每行追加 `"fa"`/`"ur"`/`"he"` |
| `core/GameI18n.ets` | `DICT` 7,180 行各追加 `"fa"`/`"ur"`/`"he"` 尾列（30 存储列，21,540 格） |
| `core/GameHowTo.ets` | 接口加 `fa?: string[]; ur?: string[]; he?: string[];`；437 款各加三语数组（各 1,345 条，共 4,035 格） |
| `pages/GuidePage.ets` | `tipsForLang()` 加 `else if (lang === 'fa') { arr = h.fa; } else if (lang === 'ur') { arr = h.ur; } else if (lang === 'he') { arr = h.he; }` |
| `components/SettingsTab.ets` | `flagArt()` 加 `if (code === 'fa') { return $r('app.media.fl_ir'); }`、`if (code === 'ur') { return $r('app.media.fl_pk'); }`、`if (code === 'he') { return $r('app.media.fl_il'); }` |
| `formwidget/StatsCardAbility.ets` | 四表加 fa/ur/he（`T_TODAY_YET`/`T_TODAY_DONE`/`T_FOOTER`/`T_TIERS`，由合并脚本写入 10 串 ×3） |
| **`components/Common.ets`** | **`GameCard` 卡片标语裁切修复**：新增 `private arabicScriptTag(): boolean { const c: string = I18n.current(); return c === 'ar' || c === 'fa' || c === 'ur'; }`；`maxLines` 条件由 `title>12 ? 1 : (tagline>24 ? 3 : …)` 改为 `title>12 ? 1 : ((tagline>24 && !arabicScriptTag()) ? 3 : ((zh/zh-Hant && 宽屏) ? 1 : 2))`——阿拉伯字母文字行高显著大于拉丁文字，3 行会超出按 3 行拉丁预留的卡片高度被底边硬裁（`Ellipsis` 只管行数不管容器高度）；改后 ar/fa/ur 长标语统一 2 行 + 省略号，其余语言与 he（行高近拉丁，实测 3 行完整）完全不变 |
| `resources/base/media/fl_ir.png` | 新旗：伊朗绿/白/红横三色，**214 B**，SHA-256 `ba8d18f4bb1d8cb73447a1f8df4e50b6d65ff57af219b4152370e43be424bb9f`，96×64 RGB |
| `resources/base/media/fl_pk.png` | 新旗：巴基斯坦深绿底 + 靠旗杆白色竖条 + 白色新月与五角星，**286 B**，SHA-256 `229d049f17653b8d9eb8b634c3ba3ad913d61f21abc4a0d86a454ba4fe8d3559`，96×64 RGB |
| `resources/base/media/fl_il.png` | 新旗：以色列白底 + 上下蓝条 + 蓝色大卫星（六角星线框），**354 B**，SHA-256 `cfb27922d11b396380fd98dd990d586b7543c039f790827cc58ad8e2494a0385`，96×64 RGB |

（新旗由 `out/rc760_t/gen_flags.py` 生成，几何与既有旗一致；生成后目视核对图案。RTL 镜像由既有 `Index/GamesTab/SettingsTab/StatsTab/GameHost/GuidePage/LanLobby` 的 `this.rtl() ? Direction.Rtl : Direction.Ltr` 驱动、箭头 `this.rtl() ? '›' : '‹'` 自动翻转、游戏棋盘/方向键 `.direction(Direction.Ltr)` 钉死——本轮仅扩展 `isRTL()`，无需改动这些组件。）

## 四、工具与门禁（16 个文件）

- 语种清单与阈值：`check_i18n.py`（LANGS/LANGS_REQ/LANGS10 +fa/ur/he）、`check_i18n_coverage.py`（REQ12/EX15）、`check_i18n_placeholders.py`（thinRow `<27`→`<30`）、`check_i18n_language_hygiene.py`（TARGET15 +fa/ur/he；**SCRIPT_LANGS 加 `'fa'`/`'ur'` 阿拉伯字母正则、`'he'` 希伯来字母正则**）、`check_i18n_titles_hygiene.py`（SCRIPT_LANGS 同步加三语）、`check_howto_latin_terms.py`（langs +fa/ur/he，只报告：fa 17 / ur 8 / he 16 条含 4+ 拉丁字母，与 ar 17 同量级）、`check_dict_langs.py`（`<27`→`<30`、`full30=%d`、目标 31：zh + 30 译语）、`check_howto_langs.py`（`<22`→`<25`、全部 ≥25）、`check_howto_untranslated.py`（+fa/ur/he）、`check_name_langs.py`（LANGS 集合 +fa/ur/he、`MIN = 25`→`28`）、`check_style_pack_integrity.py`（EXPECT_LANGS +fa/ur/he）、`check_lan_item.py` / `check_lan_replay.py` / `check_lan_restart.py` / `check_lan_watch.py`（langs +fa/ur/he、`>= 22`→`>= 25`）。
- `selfcheck_ai_guardrails.py`：10 处语种清单 +fa/ur/he、memory 计数 27→30、横幅 `RC760_GUARDRAIL_SELFCHECK`；新增 **RC760 护栏**（FA/UR/HE 枚举与 LANGS 三项 native 原文、**`isRTL` 四语表达式**、hygiene/titles 的 fa/ur/he 脚本正则与 TARGET15、DICT 7,180 行含三语、三表计数 ≥1449、HowTo 437 块含 `\n    fa: [`/`\n    ur: [`/`\n    he: [` 与接口、GuidePage/SettingsTab 精确接线、StatsCard `'fa':`/`'ur':`/`'he':`、**`Common.ets` 的 `arabicScriptTag()` 修复断言**、`fl_ir/fl_pk/fl_il` 字节+SHA+96×64 PNG 签名），自检 **102 → 103** 项；并收紧 RC759 护栏里随清单增长会失效的卫生检查串（去掉闭括号）。

## 五、验证（onemore7 真机 + 静态）

- **门禁**：`GATES PASS 51/51`（文档同步后）、`RC760_GUARDRAIL_SELFCHECK PASS 103/103`、`AICHECK 57/57` + `ADVISORY_INLINE 3/3`。
- **语种门禁细节**：`DICTLANG rows=7177 full30=7177 below=0`（全部 30 语）；`I18NLANG PASS rows=7180 hanChecked=201040 hanLegacy=0 scriptChecked=71800 scriptLegacy=0 latinLegacy=12 latinAllow=12 violations=0`（scriptChecked 由 50260→71800，新增 fa/ur/he 全部受本土文字规则检查）；`I18NTITLE PASS names=439 taglines=437 nameValues=12350 tagValues=12352 violations=0`；`I18NCOV PASS games=437 howto12min3=437 name15=437 tag15=437 enFields=437`；`HOWTOLANG total=437 under12=0`（全部 ≥25 语）；`NAMEPOISON PASS`。
- **`check_rtl.py`（静态 RTL 陷阱工具，非 51 道门禁）**：`①方向符号硬编码 0 处、②绝对对齐 0 处、③单边绝对边距 5 处`——这 5 处（`Common.ets:1942`、`GamesTab.ets:2295`、`SettingsTab.ets:1646` 主题色块、`GShogi.ets:826`、`GShutBox.ets:541`）经 `git diff` 证实为 **HEAD 既有**（RC760 未触碰相关行；工具输出与前几轮一致），本轮新增代码 0 陷阱；已记入后续待办。
- **猜球 31 语矩阵**：**35/35** 全过——浅色 zh/fa/ur/he 4 组 + 深色全部 31 语（part2 11/11：zh…it；part3 11/11：tr…nb；part4 9/9：ms, el, fi, cs, ro, fil, fa, ur, he）；35 组 ready=true、art=expected、大图 `[60,285][1020,1995]` 与 origBounds 相等；35 张截图 SHA 互异；背景亮度 浅 224.8–244.7 / 深 6.1–32.9；fa/ur/he `art=default` 回退原图。**注**：35 语矩阵在 interim 包 `9980cefd…` 上完成（`rc760_smoke_part1..4.log`）；最终包 `0100b77d…` 复跑 part1 浅色 zh/fa/ur/he **4/4**（`out/verify/rc760_smoke_final_part1.log`，另存 final 批次截图于 `rc760_smoke/` 同名覆盖）。
  - fa 游戏页：`پیدا کردن توپ / آسان / درست حدس زدید 0/4 / بُر زدن 4 بار / وضعیت / انتخاب سریع / توپ زیر کدام کاسه است؟`（按钮 `شروع دوباره`，规则 `شرط قبولی: 4 مرحله پشتسرهم · هر مرحله ۲ بر زدن بیشتر دارد`）
  - ur 游戏页：`پیالوں کے نیچے گیند / آسان / درست 0/4 / شفل 4 بار / حالت / فوری انتخاب / گیند کس پیالے کے نیچے ہے؟`（按钮 `دوبارہ شروع کریں`，规则 `پاس ہونے کا معیار: لگاتار 4 لیول؛ ہر لیول مزید 2 گڈمڈ بڑھانا ہے`）
  - he 游戏页：`משחק הכוסות / קל / ניחוש נכון 0/4 / ערבבו 4 פעמים / מצב / בחירה מהירה / מתחת לאיזו קערה הכדור?`（按钮 `התחילו מחדש`，规则 `הכרעה: 4 שלבים ברצף כדי לעבור; בכל שלב עוברים 2 ערבובים נוספים`）
  - 页头为 RTL 镜像（返回箭头在最右、`?` 在左、`⌂/难度/重开` 反向）；`AI` 按钮为 `HintBar` 既有短标签路径 `TG('AI')`（`TG('AI 代打').length > 14` 时启用，DICT `AI：`/`AI 走子` 等均本地化为 `رایانه`/`کمپیوٹر`/`המחשב`）。
- **界面 6 组（浅/深 × fa/ur/he）主体全部通过**（`rc760_ui.cjs`，18 张截图）：6/6 首页加载、设置 tab 通过本地化标签（`تنظیمات`/`ترتیبات`/`הגדרות`）点中并进入、规则页打开（`tab=true, guide=true, homeCjk=0, guideCjk=0`）：
  - fa 首页：`54 تجربه دیگر تا ارتقای سطح / 46% / 2 روز / انتخاب سلیقهای / نمایش ▼ / دور امروز / جابهجایی شبکهای · طبق فرمان جابهجایی حرکت کنید / شروع › / یک دور تصادفی`；底栏 `بازیها / آمار / تنظیمات`；规则页 `نحوه بازی / حدس عدد / فضایی / یک جمله / با دو بخش کردن عدد را حدس بزنید / گام اول / 1 / عددی مخفی بین ۱ تا ۱۰۰ در نظر گرفته شده و ۷ فرصت دارید / نکات کلیدی بازی / 2 / پس از هر حدس به شما میگویند بزرگتر است یا کوچکتر؛ با روش دو بخشی محدوده را تنگ کنید / 3 / اگر در ۷ فرصت عدد را درست حدس بزنید مرحله را رد میکنید؛ اگر فرصتها تمام شود شکست میخورید / دستاوردهای این بازی`。
  - ur 首页：`مزید 54 تجربہ جمع کریں اور لیول بڑھ جائے گا / 46% / 2 دن / پسند کے مطابق / دکھائیں ▼ / آج کا راؤنڈ / گرڈ ہٹاؤ · ہٹاؤ کی ہدایت کے مطابق چلیں / شروع کریں › / بے ترتیب ایک راؤنڈ`；底栏 `کھیل / شماریات / ترتیبات`；规则页 `کیسے کھیلیں / عدد پہچانیں / فضا / ایک جملہ / آدھا آدھا کر کے عدد پہچانیں / پہلا قدم / 1 / خفیہ نمبر 1 سے 100 کے درمیان ہے، آپ کو 7 مواقع ملیں گے / اہم نکات / 2 / … / 3 / … / اس کھیل کی کامیابیاں`。
  - he 首页：`עוד 54 נקודות ניסיון ותעלו רמה / 46% / 2 ימים / בחירה לפי טעם / הצג ▼ / הסיבוב של היום / הזזת רשת · זוזו לפי הוראות ההזזה / התחילו › / סיבוב אקראי`；底栏 `משחקים / סטטיסטיקה / הגדרות`；规则页 `איך לשחק / ניחוש מספרים / מרחב / במשפט אחד / נחשו מספר בשיטת החצייה / צעד ראשון / 1 / המספר הסודי נמצא בין 1 ל־100, ויש לכם 7 ניסיונות / עיקרי המשחק / 2 / … / 3 / … / ההישגים של המשחק הזה`。
  - 说明：主驱动 `dark he` 首页 dump 抓早只含状态栏 4 条文本（截图实际完整），`hasNative=false` 属 31 芯片折叠线以下预期；补充驱动 `rc760_fix.cjs` 重抓 `dark he` 首页 **40 条文本** 完整（见 `fix_summary.json`）。
- **设置页滚动补充验收 6/6**：31 个语言芯片使尾部三枚落到首屏折叠线下方；滚动后 6 组（浅/深 × fa/ur/he）全部检出 `فارسی`、`اردو`、`עברית` 芯片并截图（`settings_scrolled_{light,dark}_{fa,ur,he}.png`）：RTL 镜像排列 `… Čeština / Suomi / Ελληνικά / Română / Filipino / فارسی / اردو / עברית`，当前语言高亮（希伯来界面选 `עברית` 以色列旗、波斯界面选 `فارسی` 伊朗旗、乌尔都界面选 `اردو` 巴基斯坦旗）；下方分区标题随语言：he `קרב ברשת מקומית / צבע ראשי`、fa `نبرد در شبکه محلی / رنگ پوسته`、ur `مقامی نیٹ ورک پر مقابلہ / تھیم کا رنگ`。主滚动驱动首次 4/6 命中（light he / dark fa 因首页未就绪 tab=null），补充驱动重跑 3 场景全部通过 → 6/6。
- **首页卡片阿拉伯字母标语裁切修复（目视前后对照）**：
  - 修前：`out/verify/rc760_ui/crop_home_light_fa_cards.png` —— fa 首页「جواهرات」（Bejeweled）卡片标语第 3 行「پاک کنید」被卡片底边硬裁（只露上半截）；同屏「آجرشکن」3 行勉强完整。根因：卡片高度按 3 行拉丁文字预算，阿拉伯字母行高更大，3 行超高被容器硬裁。
  - 修后（最终包 `0100b77d…`）：`crop_home_light_fa_afterfix_cards.png` —— 「جواهرات را عوض / کنید و پاک کنید」两行**完整**显示、「آجرشکن」两行完整；`crop_home_light_ur_afterfix_cards.png` —— 「جواہرات بدل کر / تین یا زیادہ ملائیں」两行完整，Breakout 两行末尾体面省略号 `…`；`crop_home_light_ar_afterfix_cards.png` —— 既有 ar 同病同修，卡片两行完整；`crop_home_light_he_afterfix_cards.png` —— 希伯来语保持 3 行完整（行高近拉丁，不受影响）。深色 fa/ur 修复后首页也已抓图（`home_dark_fa_afterfix.png`、`home_dark_ur_afterfix.png`）。
- **目视截图**（已逐张看图）：`rc760_smoke/light_fa.png`、`light_ur.png`、`light_he.png`；`rc760_ui/home_light_fa.png`、`home_dark_he.png`、`guide_light_ur.png`、`settings_scrolled_light_he.png`、`settings_scrolled_dark_fa.png`、`crop_home_light_fa_cards.png`（修前）、`crop_home_light_{fa,ur,ar,he}_afterfix_cards.png`（修后）。

## 六、证据与复算

- 翻译：`out/rc760_t/`（SPEC、in、out 全部单语分片、check_out.cjs、prep_inputs.cjs、consolidate.cjs、merge.cjs、merge_howto_fix.py、gen_flags.py、patch_tools.cjs、syntax_check.cjs、lumina.py）；`out/rc760_check_out.txt`。
- 构建：`out/build760_pre_cardfix.log`（29m27s，interim HAP `9980cefd…`）、`out/build760.log`（2m21s，最终 HAP `0100b77d…`）。
- 真机：`out/verify/rc760_smoke/`（summary.json + 35 png + 35 ui json + lumina.json；`rc760_smoke_part{1,2,3,4}.log` DONE 4/4、11/11、11/11、9/9；`rc760_smoke_final_part1.log` DONE 4/4）；`out/verify/rc760_ui/`（summary.json + 18 png + ui json；`rc760_ui.log`、`rc760_settings_scroll.log`、`rc760_fix.log`、`rc760_homeprobe.log`、`settings_scrolled_summary.json`、`fix_summary.json`、修前/修后裁剪图）；驱动 `out/rc760_smoke.cjs`、`out/rc760_ui.cjs`、`out/rc760_settings.cjs`、`out/rc760_fix.cjs`、`out/rc760_homeprobe.cjs`。
- 静态与元数据：`out/verify/rc760_gates.txt`、`rc760_selfcheck.txt`、`rc760_ai_direct.txt`、`rc760_check_out.txt`、`rc760_meta.json`。

## 七、边界与后续

- 翻译由模型产出并自动校验，**无人工母语审校**；fa/ur/he 未做全量回译。
- fa/ur/he 用系统字体渲染（未打包字体）：onemore7 实测波斯语/乌尔都语/希伯来语字形全部正常（含 `پ چ ژ گ ک ی`、`ٹ ڈ ڑ ں ے ھ ہ`、希伯来字母与元音点式标点），无豆腐块。
- 真机矩阵为猜球全 31 语 + 首页/设置/规则页 fa/ur/he 6 组 + 设置页滚动 6 组 + 首页卡片修后 fa/ur/ar/he 对照；其余 436 款游戏、统计/成就墙/风格包/周期任务/局域网/桌面卡片未逐页实拍 fa/ur/he（它们共用既有 ar 的 RTL 镜像基础设施）。
- `check_rtl.py` 仍有 5 处既有单边 margin 陷阱（非本轮引入，不在 51 道门禁内；ar/fa/ur/he 均会经过这些位置），未在本轮改动，列入后续 RTL 深化清理。
- 设置页语言芯片 31 项，末行三枚（فارسی/اردو/עברית）位于首屏折叠线下方需滚动可见（列表增长的自然结果；滚动实测可正常选中）。
- `LangCultureBg.SLICE` 仍 18 语，fa/ur/he（及 uk/sv/da/nb/ms/el/fi/cs/ro/fil）游戏背景回退原图（`art=default` 已实测）。
- `check_i18n.py`（非 51 道内）报 EXTRA 58 条缺 ja/ru/fr 为 HEAD 既有欠账；HowTo 的 pl/tr/nl 个别条数历史差异仍在。
- 后续：**C 批字体先行**（mr 马拉地语 / th 泰语 / bn 孟加拉语 / ta 泰米尔语 / te 泰卢固语 / gu 古吉拉特语 / pa 旁遮普语：先验证系统字体、必要时打 Noto 子集与 Canvas 字体链）；RTL 深化（清理 5 处既有单边 margin、更多页面/游戏 RTL 抽查）；新语种文化背景补齐；多游戏 × 31 语矩阵；既有 EXTRA/HowTo 欠账清理；豆包放量生图继续。**模拟器已停**。
