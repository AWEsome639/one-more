/**
 * RC764 · 背景图轮换（奥森 2026-12-27 晚：多用豆包 CLI 生图——很多地方都可以有背景图，还可以来很多背景图轮换）
 *
 * 8 张豆包 CLI 原创水彩/水墨背景（4 主题 × 浅色淡彩 / 深色墨韵）：晨雾星林、潮汐纸月、暖纸花园、极光书页。
 *   · 轮换规则：冷启动一次换一张（启动序号 bgLaunchSeq 递增）+ 每 6 小时时段（slotForLaunch）；
 *     同一时段内多次打开也会按启动序号前进 4 套循环，不会长时间停在同一张。
 *   · 浅色主题用 *_light 淡彩图，深色主题用 *_dark 墨韵图；阅读模式（护眼/绿色/羊皮纸）下降低透明度让纸张色仍主导。
 *   · 设置页「背景图轮换」开关（默认开，bgRotateOn 持久化）；关闭后不显示任何背景图，纯底色。
 *   · 调试参数 `--ps bgSlot 0..3` 可强制指定某一张（只用于真机截图验收）。
 *   · 图层 HitTestMode.None、不拦截触摸；置于首页/统计/设置三页根 Stack 的底色之上、内容之下（卡片与文字全部在图像之上）。
 */
export class RotateBg {
  static readonly IDS: string[] = ['dawn', 'tide', 'garden', 'aurora'];
  /** 淡彩图叠加强度（浅色主题） */
  static readonly OPACITY_LIGHT: number = 0.62;
  /** 墨韵图叠加强度（深色主题） */
  static readonly OPACITY_DARK: number = 0.86;
  /** 阅读模式（护眼/绿色/羊皮纸）下的透明度折减：让纸张色仍主导 */
  static readonly OPACITY_PAPER_FACTOR: number = 0.62;
  /** 时段轮换周期：6 小时 */
  static readonly PERIOD_MS: number = 6 * 3600 * 1000;

  static count(): number {
    return RotateBg.IDS.length;
  }

  static normalizeSlot(v: number): number {
    const n: number = RotateBg.IDS.length;
    let i: number = Math.floor(v) % n;
    if (i < 0) {
      i = i + n;
    }
    return i;
  }

  /** 冷启动序号 + 6 小时时段共同决定当前背景槽位 */
  static slotForLaunch(seq: number): number {
    const bucket: number = Math.floor(Date.now() / RotateBg.PERIOD_MS);
    return RotateBg.normalizeSlot(bucket + seq);
  }

  static idAt(slot: number): string {
    return RotateBg.IDS[RotateBg.normalizeSlot(slot)];
  }

  static lightRes(slot: number): Resource {
    const s: number = RotateBg.normalizeSlot(slot);
    if (s === 1) { return $r('app.media.bg_rot_tide_light'); }
    if (s === 2) { return $r('app.media.bg_rot_garden_light'); }
    if (s === 3) { return $r('app.media.bg_rot_aurora_light'); }
    return $r('app.media.bg_rot_dawn_light');
  }

  static darkRes(slot: number): Resource {
    const s: number = RotateBg.normalizeSlot(slot);
    if (s === 1) { return $r('app.media.bg_rot_tide_dark'); }
    if (s === 2) { return $r('app.media.bg_rot_garden_dark'); }
    if (s === 3) { return $r('app.media.bg_rot_aurora_dark'); }
    return $r('app.media.bg_rot_dawn_dark');
  }

  static opacityFor(dark: boolean, paperMode: string): number {
    let op: number = dark ? RotateBg.OPACITY_DARK : RotateBg.OPACITY_LIGHT;
    if (paperMode !== 'default') {
      op = op * RotateBg.OPACITY_PAPER_FACTOR;
    }
    return op;
  }

  /** 开关是否开启（默认开；AppStorage 'bgRotateOn' 由 EntryAbility 首帧前恢复、SettingsTab 切换时落盘） */
  static enabled(): boolean {
    try {
      const v: boolean | undefined = AppStorage.get<boolean>('bgRotateOn');
      return v !== undefined ? v : true;
    } catch (e) {
      return true;
    }
  }

  // ───────── RC765：本地时段 + 语言文化背景（奥森 2026-12-28：根据手机时间调整背景图；根据语言不同切换） ─────────
  /** 背景切换方式：time=本地时段 / lang=语言文化 / season=四季风物（RC767） / classic=经典 4 主题轮换 */
  static readonly MODES: string[] = ['time', 'lang', 'season', 'classic'];
  static readonly PERIODS: string[] = ['dawn', 'morning', 'afternoon', 'dusk', 'night', 'midnight'];
  static readonly LANG_KEYS: string[] = ['zh', 'zh_hant', 'en', 'ja', 'ko', 'fr', 'es', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl', 'uk', 'sv', 'da', 'nb', 'ms', 'el', 'fi', 'cs', 'ro', 'fil', 'fa', 'ur', 'he', 'mr'];

  static normalizeMode(m: string): string {
    if (m === 'time' || m === 'lang' || m === 'season' || m === 'classic') { return m; }
    return 'time';
  }

  /** 本地小时 → 时段：清晨[5,8) 上午[8,11) 午后[11,16) 黄昏[16,19) 夜晚[19,23) 深夜[23,5) */
  static periodForHour(hour: number): string {
    let h: number = Math.floor(hour);
    if (isNaN(h)) { h = new Date().getHours(); }
    h = ((h % 24) + 24) % 24;
    if (h >= 5 && h < 8) { return 'dawn'; }
    if (h >= 8 && h < 11) { return 'morning'; }
    if (h >= 11 && h < 16) { return 'afternoon'; }
    if (h >= 16 && h < 19) { return 'dusk'; }
    if (h >= 19 && h < 23) { return 'night'; }
    return 'midnight';
  }

  /** 时段模式：6 时段 × 4 主题变体 × 浅/深 = 48 张（variant 由启动轮换序号归一化到 0..3） */
  static timeRes(period: string, tone: string, variant: number): Resource {
    const v: number = RotateBg.normalizeSlot(variant) + 1;
    const t: string = tone === 'dark' ? 'dark' : 'light';
    const key: string = period + '_' + t + '_' + v;
    if (key === 'dawn_light_1') { return $r('app.media.bg_tm_dawn_light_1'); }
    if (key === 'dawn_light_2') { return $r('app.media.bg_tm_dawn_light_2'); }
    if (key === 'dawn_light_3') { return $r('app.media.bg_tm_dawn_light_3'); }
    if (key === 'dawn_light_4') { return $r('app.media.bg_tm_dawn_light_4'); }
    if (key === 'dawn_dark_1') { return $r('app.media.bg_tm_dawn_dark_1'); }
    if (key === 'dawn_dark_2') { return $r('app.media.bg_tm_dawn_dark_2'); }
    if (key === 'dawn_dark_3') { return $r('app.media.bg_tm_dawn_dark_3'); }
    if (key === 'dawn_dark_4') { return $r('app.media.bg_tm_dawn_dark_4'); }
    if (key === 'morning_light_1') { return $r('app.media.bg_tm_morning_light_1'); }
    if (key === 'morning_light_2') { return $r('app.media.bg_tm_morning_light_2'); }
    if (key === 'morning_light_3') { return $r('app.media.bg_tm_morning_light_3'); }
    if (key === 'morning_light_4') { return $r('app.media.bg_tm_morning_light_4'); }
    if (key === 'morning_dark_1') { return $r('app.media.bg_tm_morning_dark_1'); }
    if (key === 'morning_dark_2') { return $r('app.media.bg_tm_morning_dark_2'); }
    if (key === 'morning_dark_3') { return $r('app.media.bg_tm_morning_dark_3'); }
    if (key === 'morning_dark_4') { return $r('app.media.bg_tm_morning_dark_4'); }
    if (key === 'afternoon_light_1') { return $r('app.media.bg_tm_afternoon_light_1'); }
    if (key === 'afternoon_light_2') { return $r('app.media.bg_tm_afternoon_light_2'); }
    if (key === 'afternoon_light_3') { return $r('app.media.bg_tm_afternoon_light_3'); }
    if (key === 'afternoon_light_4') { return $r('app.media.bg_tm_afternoon_light_4'); }
    if (key === 'afternoon_dark_1') { return $r('app.media.bg_tm_afternoon_dark_1'); }
    if (key === 'afternoon_dark_2') { return $r('app.media.bg_tm_afternoon_dark_2'); }
    if (key === 'afternoon_dark_3') { return $r('app.media.bg_tm_afternoon_dark_3'); }
    if (key === 'afternoon_dark_4') { return $r('app.media.bg_tm_afternoon_dark_4'); }
    if (key === 'dusk_light_1') { return $r('app.media.bg_tm_dusk_light_1'); }
    if (key === 'dusk_light_2') { return $r('app.media.bg_tm_dusk_light_2'); }
    if (key === 'dusk_light_3') { return $r('app.media.bg_tm_dusk_light_3'); }
    if (key === 'dusk_light_4') { return $r('app.media.bg_tm_dusk_light_4'); }
    if (key === 'dusk_dark_1') { return $r('app.media.bg_tm_dusk_dark_1'); }
    if (key === 'dusk_dark_2') { return $r('app.media.bg_tm_dusk_dark_2'); }
    if (key === 'dusk_dark_3') { return $r('app.media.bg_tm_dusk_dark_3'); }
    if (key === 'dusk_dark_4') { return $r('app.media.bg_tm_dusk_dark_4'); }
    if (key === 'night_light_1') { return $r('app.media.bg_tm_night_light_1'); }
    if (key === 'night_light_2') { return $r('app.media.bg_tm_night_light_2'); }
    if (key === 'night_light_3') { return $r('app.media.bg_tm_night_light_3'); }
    if (key === 'night_light_4') { return $r('app.media.bg_tm_night_light_4'); }
    if (key === 'night_dark_1') { return $r('app.media.bg_tm_night_dark_1'); }
    if (key === 'night_dark_2') { return $r('app.media.bg_tm_night_dark_2'); }
    if (key === 'night_dark_3') { return $r('app.media.bg_tm_night_dark_3'); }
    if (key === 'night_dark_4') { return $r('app.media.bg_tm_night_dark_4'); }
    if (key === 'midnight_light_1') { return $r('app.media.bg_tm_midnight_light_1'); }
    if (key === 'midnight_light_2') { return $r('app.media.bg_tm_midnight_light_2'); }
    if (key === 'midnight_light_3') { return $r('app.media.bg_tm_midnight_light_3'); }
    if (key === 'midnight_light_4') { return $r('app.media.bg_tm_midnight_light_4'); }
    if (key === 'midnight_dark_1') { return $r('app.media.bg_tm_midnight_dark_1'); }
    if (key === 'midnight_dark_2') { return $r('app.media.bg_tm_midnight_dark_2'); }
    if (key === 'midnight_dark_3') { return $r('app.media.bg_tm_midnight_dark_3'); }
    if (key === 'midnight_dark_4') { return $r('app.media.bg_tm_midnight_dark_4'); }
    return $r('app.media.bg_tm_dawn_light_1');
  }

  static langKey(code: string): string {
    if (code === 'zh-Hant' || code === 'zh_hant' || code === 'zh_TW') { return 'zh_hant'; }
    return code;
  }

  /** 语言文化模式：32 语 × 浅/深 = 64 张；当前语言缺图时回退英文背景 */
  static langRes(langCode: string, tone: string): Resource {
    const k: string = RotateBg.langKey(langCode);
    if (tone === 'dark') {
      if (k === 'zh') { return $r('app.media.bg_lang_zh_dark'); }
      if (k === 'zh_hant') { return $r('app.media.bg_lang_zh_hant_dark'); }
      if (k === 'en') { return $r('app.media.bg_lang_en_dark'); }
      if (k === 'ja') { return $r('app.media.bg_lang_ja_dark'); }
      if (k === 'ko') { return $r('app.media.bg_lang_ko_dark'); }
      if (k === 'fr') { return $r('app.media.bg_lang_fr_dark'); }
      if (k === 'es') { return $r('app.media.bg_lang_es_dark'); }
      if (k === 'de') { return $r('app.media.bg_lang_de_dark'); }
      if (k === 'pt') { return $r('app.media.bg_lang_pt_dark'); }
      if (k === 'ru') { return $r('app.media.bg_lang_ru_dark'); }
      if (k === 'it') { return $r('app.media.bg_lang_it_dark'); }
      if (k === 'ar') { return $r('app.media.bg_lang_ar_dark'); }
      if (k === 'tr') { return $r('app.media.bg_lang_tr_dark'); }
      if (k === 'vi') { return $r('app.media.bg_lang_vi_dark'); }
      if (k === 'id') { return $r('app.media.bg_lang_id_dark'); }
      if (k === 'hi') { return $r('app.media.bg_lang_hi_dark'); }
      if (k === 'nl') { return $r('app.media.bg_lang_nl_dark'); }
      if (k === 'pl') { return $r('app.media.bg_lang_pl_dark'); }
      if (k === 'uk') { return $r('app.media.bg_lang_uk_dark'); }
      if (k === 'sv') { return $r('app.media.bg_lang_sv_dark'); }
      if (k === 'da') { return $r('app.media.bg_lang_da_dark'); }
      if (k === 'nb') { return $r('app.media.bg_lang_nb_dark'); }
      if (k === 'ms') { return $r('app.media.bg_lang_ms_dark'); }
      if (k === 'el') { return $r('app.media.bg_lang_el_dark'); }
      if (k === 'fi') { return $r('app.media.bg_lang_fi_dark'); }
      if (k === 'cs') { return $r('app.media.bg_lang_cs_dark'); }
      if (k === 'ro') { return $r('app.media.bg_lang_ro_dark'); }
      if (k === 'fil') { return $r('app.media.bg_lang_fil_dark'); }
      if (k === 'fa') { return $r('app.media.bg_lang_fa_dark'); }
      if (k === 'ur') { return $r('app.media.bg_lang_ur_dark'); }
      if (k === 'he') { return $r('app.media.bg_lang_he_dark'); }
      if (k === 'mr') { return $r('app.media.bg_lang_mr_dark'); }
      return $r('app.media.bg_lang_en_dark');
    }
    if (k === 'zh') { return $r('app.media.bg_lang_zh_light'); }
    if (k === 'zh_hant') { return $r('app.media.bg_lang_zh_hant_light'); }
    if (k === 'en') { return $r('app.media.bg_lang_en_light'); }
    if (k === 'ja') { return $r('app.media.bg_lang_ja_light'); }
    if (k === 'ko') { return $r('app.media.bg_lang_ko_light'); }
    if (k === 'fr') { return $r('app.media.bg_lang_fr_light'); }
    if (k === 'es') { return $r('app.media.bg_lang_es_light'); }
    if (k === 'de') { return $r('app.media.bg_lang_de_light'); }
    if (k === 'pt') { return $r('app.media.bg_lang_pt_light'); }
    if (k === 'ru') { return $r('app.media.bg_lang_ru_light'); }
    if (k === 'it') { return $r('app.media.bg_lang_it_light'); }
    if (k === 'ar') { return $r('app.media.bg_lang_ar_light'); }
    if (k === 'tr') { return $r('app.media.bg_lang_tr_light'); }
    if (k === 'vi') { return $r('app.media.bg_lang_vi_light'); }
    if (k === 'id') { return $r('app.media.bg_lang_id_light'); }
    if (k === 'hi') { return $r('app.media.bg_lang_hi_light'); }
    if (k === 'nl') { return $r('app.media.bg_lang_nl_light'); }
    if (k === 'pl') { return $r('app.media.bg_lang_pl_light'); }
    if (k === 'uk') { return $r('app.media.bg_lang_uk_light'); }
    if (k === 'sv') { return $r('app.media.bg_lang_sv_light'); }
    if (k === 'da') { return $r('app.media.bg_lang_da_light'); }
    if (k === 'nb') { return $r('app.media.bg_lang_nb_light'); }
    if (k === 'ms') { return $r('app.media.bg_lang_ms_light'); }
    if (k === 'el') { return $r('app.media.bg_lang_el_light'); }
    if (k === 'fi') { return $r('app.media.bg_lang_fi_light'); }
    if (k === 'cs') { return $r('app.media.bg_lang_cs_light'); }
    if (k === 'ro') { return $r('app.media.bg_lang_ro_light'); }
    if (k === 'fil') { return $r('app.media.bg_lang_fil_light'); }
    if (k === 'fa') { return $r('app.media.bg_lang_fa_light'); }
    if (k === 'ur') { return $r('app.media.bg_lang_ur_light'); }
    if (k === 'he') { return $r('app.media.bg_lang_he_light'); }
    if (k === 'mr') { return $r('app.media.bg_lang_mr_light'); }
    return $r('app.media.bg_lang_en_light');
  }

  /** RC765：图层不透明度 —— 阅读模式已由 opacityFor 折减；浅色主题 + 时段模式遇到夜晚/深夜暗画面时再 ×0.42，
   *  把画面上半部提亮到浅色底（顶栏 One More 墨色与副标题仍清晰可读；夜晚/深夜水彩变成很淡的月夜薄雾）。
   *  RC767：浅色主题 + 季节模式遇到暮色/夜色场景（summer 第 3 景、winter 第 4 景）再 ×0.55，其余浅彩场景不折减。
   *  RC768：节令日（festival 非空）展示的是节令原图（均为明亮浅彩/墨韵），不再套用四季暮色折减。
   *  RC773：节气原画日（term 非空）同理不套用四季暮色折减；无原画节气 term 传空串，仍按当季图折减。 */
  static layerOpacity(dark: boolean, paperMode: string, mode: string, hour: number, season: string = '', variant: number = 0, festival: string = '', term: string = ''): number {
    let op: number = RotateBg.opacityFor(dark, paperMode);
    if (!dark && mode === 'time') {
      const period: string = RotateBg.periodForHour(hour);
      if (period === 'night' || period === 'midnight') {
        op = op * 0.42;
      }
    }
    if (!dark && mode === 'season' && festival.length === 0 && term.length === 0) {
      op = op * RotateBg.seasonLightDim(season, variant);
    }
    return op;
  }

  // ───────── RC767：四季风物 —— 按本地月份自动换季（春 3–5 / 夏 6–8 / 秋 9–11 / 冬 12–2），同季 4 场景按冷启动序号轮换 ─────────
  static readonly SEASONS: string[] = ['spring', 'summer', 'autumn', 'winter'];

  /** RC767：浅色主题下两张暮色/夜色季节场景（夏季第 3 景「夏夜庭院」、冬季第 4 景「冬夜雪乡」）再乘此系数，
   *  把背景压淡以保顶栏标题与灰色副标题可读；其余浅彩场景系数为 1（不折减）。墨韵（深色）图不受影响。 */
  static readonly SEASON_DIM_FACTOR: number = 0.55;

  static seasonLightDim(season: string, variant: number): number {
    const key: string = season + '_light_' + (RotateBg.normalizeSlot(variant) + 1);
    if (key === 'summer_light_3' || key === 'winter_light_4') {
      return RotateBg.SEASON_DIM_FACTOR;
    }
    return 1;
  }

  /** 本地公历月份（1..12）→ 季节：春 3–5 / 夏 6–8 / 秋 9–11 / 冬 12,1,2；NaN 时取当前本地月份 */
  static seasonForMonth(month: number): string {
    let m: number = Math.floor(month);
    if (isNaN(m)) { m = new Date().getMonth() + 1; }
    m = ((m - 1) % 12 + 12) % 12 + 1;
    if (m >= 3 && m <= 5) { return 'spring'; }
    if (m >= 6 && m <= 8) { return 'summer'; }
    if (m >= 9 && m <= 11) { return 'autumn'; }
    return 'winter';
  }

  /** 季节模式：4 季 × 4 场景 × 浅彩/墨韵 = 32 张（variant 由启动轮换序号归一化到 0..3 → 场景 1..4） */
  static seasonRes(season: string, tone: string, variant: number): Resource {
    const v: number = RotateBg.normalizeSlot(variant) + 1;
    const t: string = tone === 'dark' ? 'dark' : 'light';
    const sea: string = (season === 'spring' || season === 'summer' || season === 'autumn' || season === 'winter') ? season : 'spring';
    const key: string = sea + '_' + t + '_' + v;
    if (key === 'spring_light_1') { return $r('app.media.bg_season_spring_light_1'); }
    if (key === 'spring_light_2') { return $r('app.media.bg_season_spring_light_2'); }
    if (key === 'spring_light_3') { return $r('app.media.bg_season_spring_light_3'); }
    if (key === 'spring_light_4') { return $r('app.media.bg_season_spring_light_4'); }
    if (key === 'spring_dark_1') { return $r('app.media.bg_season_spring_dark_1'); }
    if (key === 'spring_dark_2') { return $r('app.media.bg_season_spring_dark_2'); }
    if (key === 'spring_dark_3') { return $r('app.media.bg_season_spring_dark_3'); }
    if (key === 'spring_dark_4') { return $r('app.media.bg_season_spring_dark_4'); }
    if (key === 'summer_light_1') { return $r('app.media.bg_season_summer_light_1'); }
    if (key === 'summer_light_2') { return $r('app.media.bg_season_summer_light_2'); }
    if (key === 'summer_light_3') { return $r('app.media.bg_season_summer_light_3'); }
    if (key === 'summer_light_4') { return $r('app.media.bg_season_summer_light_4'); }
    if (key === 'summer_dark_1') { return $r('app.media.bg_season_summer_dark_1'); }
    if (key === 'summer_dark_2') { return $r('app.media.bg_season_summer_dark_2'); }
    if (key === 'summer_dark_3') { return $r('app.media.bg_season_summer_dark_3'); }
    if (key === 'summer_dark_4') { return $r('app.media.bg_season_summer_dark_4'); }
    if (key === 'autumn_light_1') { return $r('app.media.bg_season_autumn_light_1'); }
    if (key === 'autumn_light_2') { return $r('app.media.bg_season_autumn_light_2'); }
    if (key === 'autumn_light_3') { return $r('app.media.bg_season_autumn_light_3'); }
    if (key === 'autumn_light_4') { return $r('app.media.bg_season_autumn_light_4'); }
    if (key === 'autumn_dark_1') { return $r('app.media.bg_season_autumn_dark_1'); }
    if (key === 'autumn_dark_2') { return $r('app.media.bg_season_autumn_dark_2'); }
    if (key === 'autumn_dark_3') { return $r('app.media.bg_season_autumn_dark_3'); }
    if (key === 'autumn_dark_4') { return $r('app.media.bg_season_autumn_dark_4'); }
    if (key === 'winter_light_1') { return $r('app.media.bg_season_winter_light_1'); }
    if (key === 'winter_light_2') { return $r('app.media.bg_season_winter_light_2'); }
    if (key === 'winter_light_3') { return $r('app.media.bg_season_winter_light_3'); }
    if (key === 'winter_light_4') { return $r('app.media.bg_season_winter_light_4'); }
    if (key === 'winter_dark_1') { return $r('app.media.bg_season_winter_dark_1'); }
    if (key === 'winter_dark_2') { return $r('app.media.bg_season_winter_dark_2'); }
    if (key === 'winter_dark_3') { return $r('app.media.bg_season_winter_dark_3'); }
    if (key === 'winter_dark_4') { return $r('app.media.bg_season_winter_dark_4'); }
    return $r('app.media.bg_season_spring_light_1');
  }

  // ───────── RC768/RC769：节令彩蛋 —— 四季风物档在节庆/节气当日优先展示对应的豆包原创节庆图（RC802：2000–2099 基准 100 年表：10 固定槽×100 年 + 腊八单独表；每 100 年轮换，2100–2199 及之后各世纪按 (year−2000) mod 100 复用同一套；平日仍回退当季四季图） ─────────
  static readonly FEST_START: number = 2000;
  static readonly FEST_YEARS: number = 100;
  static readonly FEST_SLOTS: number = 10;
  /** RC769：10 个固定节令槽位（按年顺序）：除夕、春节、元宵、立春、清明、端午、七夕、中秋、重阳、冬至 → 素材池 gid（除夕与春节共用 spring_festival 素材）；腊八单独表 FEST_LABA（个别公历年两次或零次） */
  static readonly FEST_GIDS: string[] = ['spring_festival', 'spring_festival', 'lantern_festival', 'li_chun', 'qingming', 'dragon_boat', 'qixi', 'mid_autumn', 'double_ninth', 'winter_solstice'];
  static readonly FEST_NAMES: string[] = ['除夕', '春节', '元宵', '立春', '清明', '端午', '七夕', '中秋', '重阳', '冬至'];
  /** RC769/RC802：2000–2099 固定节令公历日期表（month*100+day），按年×10 槽位展平共 1000 项（每 100 年轮换）；由 lunardate（农历）+ cnlunar（节气：立春/清明/冬至）生成并与已知历法核对；同日时按槽位顺序优先（春节/除夕先于立春：2038/2057/2076/2087 四年二者同日） */
  static readonly FEST_MMDD: number[] = [
    204, 205, 219, 204, 404, 606, 806, 912, 1006, 1221, // 2000
    123, 124, 207, 204, 405, 625, 825, 1001, 1025, 1222, // 2001
    211, 212, 226, 204, 405, 615, 815, 921, 1014, 1222, // 2002
    131, 201, 215, 204, 405, 604, 804, 911, 1004, 1222, // 2003
    121, 122, 205, 204, 404, 622, 822, 928, 1022, 1221, // 2004
    208, 209, 223, 204, 405, 611, 811, 918, 1011, 1222, // 2005
    128, 129, 212, 204, 405, 531, 731, 1006, 1030, 1222, // 2006
    217, 218, 304, 204, 405, 619, 819, 925, 1019, 1222, // 2007
    206, 207, 221, 204, 404, 608, 807, 914, 1007, 1221, // 2008
    125, 126, 209, 204, 404, 528, 826, 1003, 1026, 1222, // 2009
    213, 214, 228, 204, 405, 616, 816, 922, 1016, 1222, // 2010
    202, 203, 217, 204, 405, 606, 806, 912, 1005, 1222, // 2011
    122, 123, 206, 204, 404, 623, 823, 930, 1023, 1221, // 2012
    209, 210, 224, 204, 404, 612, 813, 919, 1013, 1222, // 2013
    130, 131, 214, 204, 405, 602, 802, 908, 1002, 1222, // 2014
    218, 219, 305, 204, 405, 620, 820, 927, 1021, 1222, // 2015
    207, 208, 222, 204, 404, 609, 809, 915, 1009, 1221, // 2016
    127, 128, 211, 203, 404, 530, 828, 1004, 1028, 1222, // 2017
    215, 216, 302, 204, 405, 618, 817, 924, 1017, 1222, // 2018
    204, 205, 219, 204, 405, 607, 807, 913, 1007, 1222, // 2019
    124, 125, 208, 204, 404, 625, 825, 1001, 1025, 1221, // 2020
    211, 212, 226, 203, 404, 614, 814, 921, 1014, 1221, // 2021
    131, 201, 215, 204, 405, 603, 804, 910, 1004, 1222, // 2022
    121, 122, 205, 204, 405, 622, 822, 929, 1023, 1222, // 2023
    209, 210, 224, 204, 404, 610, 810, 917, 1011, 1221, // 2024
    128, 129, 212, 203, 404, 531, 829, 1006, 1029, 1221, // 2025
    216, 217, 303, 204, 405, 619, 819, 925, 1018, 1222, // 2026
    205, 206, 220, 204, 405, 609, 808, 915, 1008, 1222, // 2027
    125, 126, 209, 204, 404, 528, 826, 1003, 1026, 1221, // 2028
    212, 213, 227, 203, 404, 616, 816, 922, 1016, 1221, // 2029
    202, 203, 217, 204, 405, 605, 805, 912, 1005, 1222, // 2030
    122, 123, 206, 204, 405, 624, 824, 1001, 1024, 1222, // 2031
    210, 211, 225, 204, 404, 612, 812, 919, 1012, 1221, // 2032
    130, 131, 214, 203, 404, 601, 801, 908, 1001, 1221, // 2033
    218, 219, 305, 204, 405, 620, 820, 927, 1020, 1222, // 2034
    207, 208, 222, 204, 405, 610, 810, 916, 1009, 1222, // 2035
    127, 128, 211, 204, 404, 530, 828, 1004, 1027, 1221, // 2036
    214, 215, 301, 203, 404, 618, 817, 924, 1017, 1221, // 2037
    203, 204, 218, 204, 405, 607, 807, 913, 1007, 1222, // 2038
    123, 124, 207, 204, 405, 527, 826, 1002, 1026, 1222, // 2039
    211, 212, 226, 204, 404, 614, 814, 920, 1014, 1221, // 2040
    131, 201, 215, 203, 404, 603, 803, 910, 1003, 1221, // 2041
    121, 122, 205, 204, 404, 622, 822, 928, 1022, 1222, // 2042
    209, 210, 224, 204, 405, 611, 811, 917, 1011, 1222, // 2043
    129, 130, 213, 204, 404, 531, 731, 1005, 1029, 1221, // 2044
    216, 217, 303, 203, 404, 619, 819, 925, 1018, 1221, // 2045
    205, 206, 220, 204, 404, 608, 808, 915, 1008, 1222, // 2046
    125, 126, 209, 204, 405, 529, 827, 1004, 1027, 1222, // 2047
    213, 214, 228, 204, 404, 615, 816, 922, 1016, 1221, // 2048
    201, 202, 216, 203, 404, 604, 805, 911, 1005, 1221, // 2049
    122, 123, 206, 203, 404, 623, 823, 930, 1024, 1222, // 2050
    210, 211, 225, 204, 405, 613, 812, 919, 1013, 1222, // 2051
    131, 201, 215, 204, 404, 601, 801, 907, 1030, 1221, // 2052
    218, 219, 305, 203, 404, 620, 820, 926, 1020, 1221, // 2053
    207, 208, 222, 203, 404, 610, 810, 916, 1009, 1222, // 2054
    127, 128, 211, 204, 405, 530, 829, 1005, 1028, 1222, // 2055
    214, 215, 229, 204, 404, 617, 817, 924, 1017, 1221, // 2056
    203, 204, 218, 203, 404, 606, 806, 913, 1006, 1221, // 2057
    123, 124, 207, 203, 404, 625, 825, 1002, 1025, 1221, // 2058
    211, 212, 226, 204, 405, 614, 814, 921, 1014, 1222, // 2059
    201, 202, 216, 204, 404, 603, 802, 909, 1002, 1221, // 2060
    120, 121, 204, 203, 404, 622, 821, 928, 1021, 1221, // 2061
    208, 209, 223, 203, 404, 611, 811, 917, 1011, 1221, // 2062
    128, 129, 212, 204, 405, 601, 801, 1006, 1030, 1222, // 2063
    216, 217, 302, 204, 404, 619, 819, 925, 1018, 1221, // 2064
    204, 205, 219, 203, 404, 608, 808, 915, 1008, 1221, // 2065
    125, 126, 209, 203, 404, 528, 827, 1003, 1027, 1221, // 2066
    213, 214, 228, 204, 405, 616, 816, 923, 1016, 1222, // 2067
    202, 203, 217, 204, 404, 604, 804, 911, 1004, 1221, // 2068
    122, 123, 206, 203, 404, 623, 823, 929, 1023, 1221, // 2069
    210, 211, 225, 203, 404, 613, 812, 919, 1012, 1221, // 2070
    130, 131, 214, 204, 405, 602, 802, 908, 1031, 1222, // 2071
    218, 219, 304, 204, 404, 620, 820, 926, 1020, 1221, // 2072
    206, 207, 221, 203, 404, 610, 810, 916, 1009, 1221, // 2073
    126, 127, 210, 203, 404, 530, 828, 1005, 1028, 1221, // 2074
    214, 215, 301, 204, 404, 617, 818, 924, 1018, 1222, // 2075
    204, 205, 219, 204, 404, 606, 806, 912, 1006, 1221, // 2076
    123, 124, 207, 203, 404, 624, 824, 1001, 1025, 1221, // 2077
    211, 212, 226, 203, 404, 614, 814, 920, 1014, 1221, // 2078
    201, 202, 216, 204, 404, 604, 803, 910, 1003, 1222, // 2079
    121, 122, 205, 204, 404, 622, 821, 928, 1021, 1221, // 2080
    208, 209, 223, 203, 404, 611, 811, 917, 1011, 1221, // 2081
    128, 129, 212, 203, 404, 601, 731, 1006, 1030, 1221, // 2082
    216, 217, 303, 203, 404, 619, 819, 926, 1019, 1222, // 2083
    205, 206, 220, 204, 404, 607, 808, 914, 1008, 1221, // 2084
    125, 126, 209, 203, 404, 527, 826, 1003, 1027, 1221, // 2085
    213, 214, 228, 203, 404, 615, 815, 922, 1016, 1221, // 2086
    202, 203, 217, 203, 404, 605, 805, 911, 1005, 1222, // 2087
    123, 124, 207, 204, 404, 623, 823, 929, 1022, 1221, // 2088
    209, 210, 224, 203, 404, 613, 812, 918, 1012, 1221, // 2089
    129, 130, 213, 203, 404, 602, 802, 908, 1031, 1221, // 2090
    217, 218, 304, 203, 404, 621, 821, 927, 1021, 1221, // 2091
    206, 207, 221, 204, 404, 609, 809, 916, 1009, 1221, // 2092
    126, 127, 210, 203, 404, 529, 828, 1005, 1028, 1221, // 2093
    214, 215, 301, 203, 404, 617, 817, 924, 1017, 1221, // 2094
    204, 205, 219, 203, 404, 606, 806, 913, 1006, 1221, // 2095
    124, 125, 208, 204, 404, 624, 824, 930, 1024, 1221, // 2096
    211, 212, 226, 203, 404, 614, 813, 920, 1013, 1221, // 2097
    131, 201, 215, 203, 404, 604, 803, 909, 1003, 1221, // 2098
    120, 121, 204, 203, 404, 623, 822, 929, 1022, 1221 // 2099
  ];
  /** RC769/RC802：腊八单独表（公历日期键 year*10000 + month*100 + day，升序 100 项，2000–2099 基准每 100 年轮换）：腊八在个别公历年出现两次或零次——2041/2060/2068/2079/2098 有两次（如 2041-01-10 与 2041-12-30），2042/2061/2069/2080/2099 零次 */
  static readonly FEST_LABA: number[] = [
    20000114, 20010102, 20020120, 20030110, 20031230, 20050117, 20060107, 20070126,
    20080115, 20090103, 20100122, 20110111, 20120101, 20130119, 20140108, 20150127,
    20160117, 20170105, 20180124, 20190113, 20200102, 20210120, 20220110, 20221230,
    20240118, 20250107, 20260126, 20270115, 20280104, 20290122, 20300111, 20310101,
    20320120, 20330108, 20340127, 20350116, 20360105, 20370123, 20380112, 20390102,
    20400121, 20410110, 20411230, 20430118, 20440107, 20450125, 20460114, 20470103,
    20480122, 20490111, 20500101, 20510120, 20520109, 20530127, 20540116, 20550105,
    20560124, 20570112, 20580102, 20590121, 20600111, 20601230, 20620118, 20630107,
    20640125, 20650114, 20660103, 20670122, 20680112, 20681231, 20700119, 20710108,
    20720127, 20730115, 20740105, 20750124, 20760113, 20770102, 20780121, 20790110,
    20791230, 20810117, 20820106, 20830125, 20840115, 20850103, 20860122, 20870112,
    20880101, 20890119, 20900108, 20910127, 20920116, 20930105, 20940124, 20950113,
    20960103, 20970120, 20980109, 20981229
  ];

  /** RC768/RC769：给定本地公历年月日返回当日节令素材 gid；非节令日返回 ''；腊八先查单独表（同年可两次），再按槽位顺序查固定表（同日优先除夕/春节于立春）。
   *  RC802：以 2000–2099 为一个 100 年基准套，按 (year − 2000) mod 100 轮换：2000–2099、2100–2199、2200–2299… 共用同一套表（更早的世纪也循环取模）。 */
  static festivalFor(year: number, month: number, day: number): string {
    const yy0: number = Math.floor(year);
    const yi: number = ((((yy0 - RotateBg.FEST_START) % RotateBg.FEST_YEARS) + RotateBg.FEST_YEARS) % RotateBg.FEST_YEARS);
    const cyc: number = RotateBg.FEST_START + yi;
    const md: number = Math.floor(month) * 100 + Math.floor(day);
    const key: number = cyc * 10000 + md;
    for (let j: number = 0; j < RotateBg.FEST_LABA.length; j++) {
      if (RotateBg.FEST_LABA[j] === key) {
        return 'laba';
      }
    }
    const base: number = yi * RotateBg.FEST_SLOTS;
    for (let i: number = 0; i < RotateBg.FEST_SLOTS; i++) {
      if (RotateBg.FEST_MMDD[base + i] === md) {
        return RotateBg.FEST_GIDS[i];
      }
    }
    return '';
  }

  /** RC768：节令图 —— 9 个节令素材浅彩/墨韵成对（18 张）；立春仅浅彩（墨韵缺图时回退春季墨韵四季图） */
  static festivalRes(gid: string, tone: string): Resource {
    const t: string = tone === 'dark' ? 'dark' : 'light';
    if (gid === 'li_chun') {
      if (t === 'dark') { return RotateBg.seasonRes('spring', 'dark', 0); }
      return $r('app.media.bg_fest_li_chun_light');
    }
    const key: string = gid + '_' + t;
    if (key === 'spring_festival_light') { return $r('app.media.bg_fest_spring_festival_light'); }
    if (key === 'spring_festival_dark') { return $r('app.media.bg_fest_spring_festival_dark'); }
    if (key === 'lantern_festival_light') { return $r('app.media.bg_fest_lantern_festival_light'); }
    if (key === 'lantern_festival_dark') { return $r('app.media.bg_fest_lantern_festival_dark'); }
    if (key === 'qingming_light') { return $r('app.media.bg_fest_qingming_light'); }
    if (key === 'qingming_dark') { return $r('app.media.bg_fest_qingming_dark'); }
    if (key === 'dragon_boat_light') { return $r('app.media.bg_fest_dragon_boat_light'); }
    if (key === 'dragon_boat_dark') { return $r('app.media.bg_fest_dragon_boat_dark'); }
    if (key === 'qixi_light') { return $r('app.media.bg_fest_qixi_light'); }
    if (key === 'qixi_dark') { return $r('app.media.bg_fest_qixi_dark'); }
    if (key === 'mid_autumn_light') { return $r('app.media.bg_fest_mid_autumn_light'); }
    if (key === 'mid_autumn_dark') { return $r('app.media.bg_fest_mid_autumn_dark'); }
    if (key === 'double_ninth_light') { return $r('app.media.bg_fest_double_ninth_light'); }
    if (key === 'double_ninth_dark') { return $r('app.media.bg_fest_double_ninth_dark'); }
    if (key === 'laba_light') { return $r('app.media.bg_fest_laba_light'); }
    if (key === 'laba_dark') { return $r('app.media.bg_fest_laba_dark'); }
    if (key === 'winter_solstice_light') { return $r('app.media.bg_fest_winter_solstice_light'); }
    if (key === 'winter_solstice_dark') { return $r('app.media.bg_fest_winter_solstice_dark'); }
    return $r('app.media.bg_fest_spring_festival_light');
  }

  // ───────── RC773：24 节气彩蛋 —— 四季风物档在节气当日展示原创节气图（RC802：2000–2099 基准 100 年表：24 槽×100 年；每 100 年轮换） ─────────
  // 节气原画池：RC768 的 19 张节令图 + RC770 预备补跑的 29 张（立春墨韵 + 14 节气×浅彩/墨韵）= 现有 17 个节气有图：
  // 立春/清明/冬至（节庆表优先，图沿用 bg_fest_*）+ 雨水/惊蛰/春分/谷雨/立夏/小满/芒种/夏至/小暑/立秋/处暑/白露/寒露/霜降；
  // RC774：补跑的大暑/秋分/立冬/小雪/大雪/小寒/大寒 × 浅彩/墨韵 14 张入库后，24 个节气全部有原画（TERM_ART_GIDS 24 项）。
  static readonly TERM_START: number = 2000;
  static readonly TERM_YEARS: number = 100;
  static readonly TERM_SLOTS: number = 24;
  /** 24 节气（按年顺序，从小寒起）→ 素材池 gid / 中文名 */
  static readonly TERM_GIDS: string[] = ['xiao_han', 'da_han', 'li_chun', 'yu_shui', 'jing_zhe', 'chun_fen', 'qingming', 'gu_yu', 'li_xia', 'xiao_man', 'mang_zhong', 'xia_zhi', 'xiao_shu', 'da_shu', 'li_qiu', 'chu_shu', 'bai_lu', 'qiu_fen', 'han_lu', 'shuang_jiang', 'li_dong', 'xiao_xue', 'da_xue', 'winter_solstice'];
  static readonly TERM_NAMES: string[] = ['小寒', '大寒', '立春', '雨水', '惊蛰', '春分', '清明', '谷雨', '立夏', '小满', '芒种', '夏至', '小暑', '大暑', '立秋', '处暑', '白露', '秋分', '寒露', '霜降', '立冬', '小雪', '大雪', '冬至'];
  /** RC774：24 个节气全部有原画（含复用节庆图的立春/清明/冬至；立春浅彩复用 bg_fest_li_chun_light，墨韵 bg_term_li_chun_dark；大暑/秋分/立冬/小雪/大雪/小寒/大寒为 RC774 补跑 14 张 bg_term_*） */
  static readonly TERM_ART_GIDS: string[] = ['xiao_han', 'da_han', 'li_chun', 'yu_shui', 'jing_zhe', 'chun_fen', 'qingming', 'gu_yu', 'li_xia', 'xiao_man', 'mang_zhong', 'xia_zhi', 'xiao_shu', 'da_shu', 'li_qiu', 'chu_shu', 'bai_lu', 'qiu_fen', 'han_lu', 'shuang_jiang', 'li_dong', 'xiao_xue', 'da_xue', 'winter_solstice'];
  /** 2000–2099 全部 24 节气公历日期表（month*100+day），按年×24 槽位展平共 2400 项（每 100 年轮换）；由 cnlunar（todaySolarTerms 逐日扫描）生成，
   *  并与 RC769 FEST_MMDD 的立春(槽3)/清明(槽4)/冬至(槽9) 76 年逐项核对 0 不一致；2026 核对：立春204 雨水218 惊蛰305 春分320 清明405 谷雨420 立夏505 小满521 芒种605 夏至621 小暑707 大暑723 立秋807 处暑823 白露907 秋分923 寒露1008 霜降1023 立冬1107 小雪1122 大雪1207 冬至1222 */
  static readonly TERM_MMDD: number[] = [
    106, 121, 204, 219, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2000
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2001
    105, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 621, 707, 723, 808, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2002
    106, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 622, 707, 723, 808, 823, 908, 923, 1009, 1024, 1108, 1123, 1207, 1222, // 2003
    106, 121, 204, 219, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2004
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2005
    105, 120, 204, 219, 306, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2006
    106, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 622, 707, 723, 808, 823, 908, 923, 1009, 1024, 1108, 1123, 1207, 1222, // 2007
    106, 121, 204, 219, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2008
    105, 120, 204, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2009
    105, 120, 204, 219, 306, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2010
    106, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 622, 707, 723, 808, 823, 908, 923, 1008, 1024, 1108, 1123, 1207, 1222, // 2011
    106, 121, 204, 219, 305, 320, 404, 420, 505, 520, 605, 621, 707, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2012
    105, 120, 204, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2013
    105, 120, 204, 219, 306, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2014
    106, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 622, 707, 723, 808, 823, 908, 923, 1008, 1024, 1108, 1122, 1207, 1222, // 2015
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 707, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2016
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2017
    105, 120, 204, 219, 305, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2018
    105, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 621, 707, 723, 808, 823, 908, 923, 1008, 1024, 1108, 1122, 1207, 1222, // 2019
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2020
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2021
    105, 120, 204, 219, 305, 320, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2022
    105, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 621, 707, 723, 808, 823, 908, 923, 1008, 1024, 1108, 1122, 1207, 1222, // 2023
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2024
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2025
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2026
    105, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 621, 707, 723, 808, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2027
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2028
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2029
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2030
    105, 120, 204, 219, 306, 321, 405, 420, 506, 521, 606, 621, 707, 723, 808, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2031
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2032
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2033
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2034
    105, 120, 204, 219, 306, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2035
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2036
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2037
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2038
    105, 120, 204, 219, 306, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2039
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2040
    105, 120, 203, 218, 305, 320, 404, 420, 505, 520, 605, 621, 707, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2041
    105, 120, 204, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2042
    105, 120, 204, 219, 306, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2043
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1122, 1206, 1221, // 2044
    105, 120, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 707, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2045
    105, 120, 204, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2046
    105, 120, 204, 219, 306, 321, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 908, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2047
    106, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1121, 1206, 1221, // 2048
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2049
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2050
    105, 120, 204, 219, 305, 320, 405, 420, 505, 521, 606, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2051
    105, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1121, 1206, 1221, // 2052
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2053
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2054
    105, 120, 204, 219, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2055
    105, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1121, 1206, 1221, // 2056
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2057
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2058
    105, 120, 204, 219, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2059
    105, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2060
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2061
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2062
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2063
    105, 120, 204, 219, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2064
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2065
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2066
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2067
    105, 120, 204, 219, 305, 320, 404, 419, 504, 520, 605, 620, 706, 722, 806, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2068
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2069
    105, 120, 203, 218, 305, 320, 404, 420, 505, 520, 605, 621, 707, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2070
    105, 120, 204, 218, 305, 320, 405, 420, 505, 521, 605, 621, 707, 723, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2071
    105, 120, 204, 219, 305, 320, 404, 419, 504, 520, 605, 620, 706, 722, 806, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2072
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1122, 1206, 1221, // 2073
    105, 120, 203, 218, 305, 320, 404, 420, 505, 520, 605, 621, 707, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2074
    105, 120, 204, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2075
    105, 120, 204, 219, 305, 320, 404, 419, 504, 520, 605, 620, 706, 722, 806, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2076
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1122, 1206, 1221, // 2077
    105, 120, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 823, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2078
    105, 120, 204, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2079
    105, 120, 204, 219, 305, 320, 404, 419, 504, 520, 605, 620, 706, 722, 806, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2080
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1121, 1206, 1221, // 2081
    105, 120, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2082
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2083
    105, 120, 204, 219, 304, 319, 404, 419, 504, 520, 605, 620, 706, 722, 806, 822, 906, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2084
    104, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1121, 1206, 1221, // 2085
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1207, 1221, // 2086
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1222, // 2087
    105, 120, 204, 219, 304, 319, 404, 419, 504, 520, 604, 620, 706, 722, 806, 822, 906, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2088
    104, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1023, 1107, 1121, 1206, 1221, // 2089
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2090
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2091
    105, 120, 204, 219, 304, 319, 404, 419, 504, 520, 604, 620, 706, 722, 806, 822, 906, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2092
    104, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 807, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2093
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2094
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221, // 2095
    105, 120, 204, 218, 304, 319, 404, 419, 504, 520, 604, 620, 706, 722, 806, 822, 906, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2096
    104, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 620, 706, 722, 806, 822, 907, 922, 1007, 1022, 1106, 1121, 1206, 1221, // 2097
    105, 119, 203, 218, 305, 320, 404, 419, 505, 520, 605, 621, 706, 722, 807, 822, 907, 922, 1008, 1023, 1107, 1122, 1206, 1221, // 2098
    105, 120, 203, 218, 305, 320, 404, 420, 505, 521, 605, 621, 707, 722, 807, 823, 907, 923, 1008, 1023, 1107, 1122, 1207, 1221 // 2099
  ];

  /** RC773：给定本地公历年月日返回当日节气 gid；非节气日返回 ''。RC802：2000–2099 基准 100 年表，按 (year − 2000) mod 100 每 100 年轮换。 */
  static termFor(year: number, month: number, day: number): string {
    const yy0: number = Math.floor(year);
    const yi: number = ((((yy0 - RotateBg.TERM_START) % RotateBg.TERM_YEARS) + RotateBg.TERM_YEARS) % RotateBg.TERM_YEARS);
    const md: number = Math.floor(month) * 100 + Math.floor(day);
    const base: number = yi * RotateBg.TERM_SLOTS;
    for (let i: number = 0; i < RotateBg.TERM_SLOTS; i++) {
      if (RotateBg.TERM_MMDD[base + i] === md) { return RotateBg.TERM_GIDS[i]; }
    }
    return '';
  }

  /** RC773：当日有原画的节气 gid（无图/非节气日返回 ''） */
  static termArtFor(year: number, month: number, day: number): string {
    const gid: string = RotateBg.termFor(year, month, day);
    if (gid.length > 0 && RotateBg.TERM_ART_GIDS.indexOf(gid) >= 0) { return gid; }
    return '';
  }

  /** RC773/RC774：节气原画资源 —— 24 个节气全部有原画；立春浅彩沿用 bg_fest_li_chun_light、墨韵 bg_term_li_chun_dark；清明/冬至沿用 bg_fest_*；其余 21 个节气用 bg_term_<gid>_<tone>（RC773：14 节气 28 张 + RC774：7 节气 14 张 + 立春墨韵 1 张 = 43 张 bg_term_*） */
  static termRes(gid: string, tone: string): Resource {
    const t: string = tone === 'dark' ? 'dark' : 'light';
    if (gid === 'li_chun') {
      if (t === 'dark') { return $r('app.media.bg_term_li_chun_dark'); }
      return $r('app.media.bg_fest_li_chun_light');
    }
    const key: string = gid + '_' + t;
    if (key === 'yu_shui_light') { return $r('app.media.bg_term_yu_shui_light'); }
    if (key === 'yu_shui_dark') { return $r('app.media.bg_term_yu_shui_dark'); }
    if (key === 'jing_zhe_light') { return $r('app.media.bg_term_jing_zhe_light'); }
    if (key === 'jing_zhe_dark') { return $r('app.media.bg_term_jing_zhe_dark'); }
    if (key === 'chun_fen_light') { return $r('app.media.bg_term_chun_fen_light'); }
    if (key === 'chun_fen_dark') { return $r('app.media.bg_term_chun_fen_dark'); }
    if (key === 'gu_yu_light') { return $r('app.media.bg_term_gu_yu_light'); }
    if (key === 'gu_yu_dark') { return $r('app.media.bg_term_gu_yu_dark'); }
    if (key === 'li_xia_light') { return $r('app.media.bg_term_li_xia_light'); }
    if (key === 'li_xia_dark') { return $r('app.media.bg_term_li_xia_dark'); }
    if (key === 'xiao_man_light') { return $r('app.media.bg_term_xiao_man_light'); }
    if (key === 'xiao_man_dark') { return $r('app.media.bg_term_xiao_man_dark'); }
    if (key === 'mang_zhong_light') { return $r('app.media.bg_term_mang_zhong_light'); }
    if (key === 'mang_zhong_dark') { return $r('app.media.bg_term_mang_zhong_dark'); }
    if (key === 'xia_zhi_light') { return $r('app.media.bg_term_xia_zhi_light'); }
    if (key === 'xia_zhi_dark') { return $r('app.media.bg_term_xia_zhi_dark'); }
    if (key === 'xiao_shu_light') { return $r('app.media.bg_term_xiao_shu_light'); }
    if (key === 'xiao_shu_dark') { return $r('app.media.bg_term_xiao_shu_dark'); }
    if (key === 'li_qiu_light') { return $r('app.media.bg_term_li_qiu_light'); }
    if (key === 'li_qiu_dark') { return $r('app.media.bg_term_li_qiu_dark'); }
    if (key === 'chu_shu_light') { return $r('app.media.bg_term_chu_shu_light'); }
    if (key === 'chu_shu_dark') { return $r('app.media.bg_term_chu_shu_dark'); }
    if (key === 'bai_lu_light') { return $r('app.media.bg_term_bai_lu_light'); }
    if (key === 'bai_lu_dark') { return $r('app.media.bg_term_bai_lu_dark'); }
    if (key === 'han_lu_light') { return $r('app.media.bg_term_han_lu_light'); }
    if (key === 'han_lu_dark') { return $r('app.media.bg_term_han_lu_dark'); }
    if (key === 'shuang_jiang_light') { return $r('app.media.bg_term_shuang_jiang_light'); }
    if (key === 'shuang_jiang_dark') { return $r('app.media.bg_term_shuang_jiang_dark'); }
    if (key === 'da_shu_light') { return $r('app.media.bg_term_da_shu_light'); }
    if (key === 'da_shu_dark') { return $r('app.media.bg_term_da_shu_dark'); }
    if (key === 'qiu_fen_light') { return $r('app.media.bg_term_qiu_fen_light'); }
    if (key === 'qiu_fen_dark') { return $r('app.media.bg_term_qiu_fen_dark'); }
    if (key === 'li_dong_light') { return $r('app.media.bg_term_li_dong_light'); }
    if (key === 'li_dong_dark') { return $r('app.media.bg_term_li_dong_dark'); }
    if (key === 'xiao_xue_light') { return $r('app.media.bg_term_xiao_xue_light'); }
    if (key === 'xiao_xue_dark') { return $r('app.media.bg_term_xiao_xue_dark'); }
    if (key === 'da_xue_light') { return $r('app.media.bg_term_da_xue_light'); }
    if (key === 'da_xue_dark') { return $r('app.media.bg_term_da_xue_dark'); }
    if (key === 'xiao_han_light') { return $r('app.media.bg_term_xiao_han_light'); }
    if (key === 'xiao_han_dark') { return $r('app.media.bg_term_xiao_han_dark'); }
    if (key === 'da_han_light') { return $r('app.media.bg_term_da_han_light'); }
    if (key === 'da_han_dark') { return $r('app.media.bg_term_da_han_dark'); }
    if (key === 'qingming_light') { return $r('app.media.bg_fest_qingming_light'); }
    if (key === 'qingming_dark') { return $r('app.media.bg_fest_qingming_dark'); }
    if (key === 'winter_solstice_light') { return $r('app.media.bg_fest_winter_solstice_light'); }
    if (key === 'winter_solstice_dark') { return $r('app.media.bg_fest_winter_solstice_dark'); }
    return RotateBg.seasonRes('spring', t, 0);
  }

  /** RC768：四季风物档统一入口 —— 节令当日优先节令图（立春墨韵缺图回退春季墨韵四季图），平日回退当季四季图 */
  static seasonModeRes(season: string, tone: string, variant: number, year: number, month: number, day: number): Resource {
    const gid: string = RotateBg.festivalFor(year, month, day);
    if (gid === 'li_chun') {
      if (tone === 'dark') { return $r('app.media.bg_term_li_chun_dark'); }
      return $r('app.media.bg_fest_li_chun_light');
    }
    if (gid.length > 0) {
      return RotateBg.festivalRes(gid, tone);
    }
    // RC773：节气当日优先节气原画（15 个节气有浅彩/墨韵；其余 7 个或非节气日回退当季四季图）
    const tgid: string = RotateBg.termArtFor(year, month, day);
    if (tgid.length > 0) {
      return RotateBg.termRes(tgid, tone);
    }
    return RotateBg.seasonRes(season, tone, variant);
  }

}
