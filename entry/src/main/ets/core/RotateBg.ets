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
   *  RC768：节令日（festival 非空）展示的是节令原图（均为明亮浅彩/墨韵），不再套用四季暮色折减。 */
  static layerOpacity(dark: boolean, paperMode: string, mode: string, hour: number, season: string = '', variant: number = 0, festival: string = ''): number {
    let op: number = RotateBg.opacityFor(dark, paperMode);
    if (!dark && mode === 'time') {
      const period: string = RotateBg.periodForHour(hour);
      if (period === 'night' || period === 'midnight') {
        op = op * 0.42;
      }
    }
    if (!dark && mode === 'season' && festival.length === 0) {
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

  // ───────── RC768：节令彩蛋 —— 四季风物档在节庆/节气当日优先展示对应的豆包原创节庆图（2024–2040 日期表；平日仍回退当季四季图） ─────────
  static readonly FEST_START: number = 2024;
  static readonly FEST_YEARS: number = 17;
  static readonly FEST_SLOTS: number = 11;
  /** 11 个节令槽位（按年顺序）：除夕、春节、元宵、立春、清明、端午、七夕、中秋、重阳、腊八、冬至 → 素材池 gid（除夕与春节共用 spring_festival 素材） */
  static readonly FEST_GIDS: string[] = ['spring_festival', 'spring_festival', 'lantern_festival', 'li_chun', 'qingming', 'dragon_boat', 'qixi', 'mid_autumn', 'double_ninth', 'laba', 'winter_solstice'];
  static readonly FEST_NAMES: string[] = ['除夕', '春节', '元宵', '立春', '清明', '端午', '七夕', '中秋', '重阳', '腊八', '冬至'];
  /** 2024–2040 节令公历日期表（month*100+day），按年×11 槽位展平共 187 项；由 lunardate（农历）+ cnlunar（节气：立春/清明/冬至）生成并与已知历法核对；腊八按所在公历年归属 */
  static readonly FEST_MMDD: number[] = [
    209, 210, 224, 204, 404, 610, 810, 917, 1011, 118, 1221, // 2024
    128, 129, 212, 203, 404, 531, 829, 1006, 1029, 107, 1221, // 2025
    216, 217, 303, 204, 405, 619, 819, 925, 1018, 126, 1222, // 2026
    205, 206, 220, 204, 405, 609, 808, 915, 1008, 115, 1222, // 2027
    125, 126, 209, 204, 404, 528, 826, 1003, 1026, 104, 1221, // 2028
    212, 213, 227, 203, 404, 616, 816, 922, 1016, 122, 1221, // 2029
    202, 203, 217, 204, 405, 605, 805, 912, 1005, 111, 1222, // 2030
    122, 123, 206, 204, 405, 624, 824, 1001, 1024, 101, 1222, // 2031
    210, 211, 225, 204, 404, 612, 812, 919, 1012, 120, 1221, // 2032
    130, 131, 214, 203, 404, 601, 801, 908, 1001, 108, 1221, // 2033
    218, 219, 305, 204, 405, 620, 820, 927, 1020, 127, 1222, // 2034
    207, 208, 222, 204, 405, 610, 810, 916, 1009, 116, 1222, // 2035
    127, 128, 211, 204, 404, 530, 828, 1004, 1027, 105, 1221, // 2036
    214, 215, 301, 203, 404, 618, 817, 924, 1017, 123, 1221, // 2037
    203, 204, 218, 204, 405, 607, 807, 913, 1007, 112, 1222, // 2038
    123, 124, 207, 204, 405, 527, 826, 1002, 1026, 102, 1222, // 2039
    211, 212, 226, 204, 404, 614, 814, 920, 1014, 121, 1221 // 2040
  ];

  /** RC768：给定本地公历年月日返回当日节令素材 gid；非节令日或超出 2024–2040 返回 '' */
  static festivalFor(year: number, month: number, day: number): string {
    const yi: number = Math.floor(year) - RotateBg.FEST_START;
    if (yi < 0 || yi >= RotateBg.FEST_YEARS) { return ''; }
    const md: number = Math.floor(month) * 100 + Math.floor(day);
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

  /** RC768：四季风物档统一入口 —— 节令当日优先节令图（立春墨韵缺图回退春季墨韵四季图），平日回退当季四季图 */
  static seasonModeRes(season: string, tone: string, variant: number, year: number, month: number, day: number): Resource {
    const gid: string = RotateBg.festivalFor(year, month, day);
    if (gid === 'li_chun') {
      if (tone === 'dark') { return RotateBg.seasonRes('spring', 'dark', variant); }
      return $r('app.media.bg_fest_li_chun_light');
    }
    if (gid.length > 0) {
      return RotateBg.festivalRes(gid, tone);
    }
    return RotateBg.seasonRes(season, tone, variant);
  }

}
