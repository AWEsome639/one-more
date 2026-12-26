/**
 * RC749/RC750/RC754：语言文化背景 —— 背景化机制的语言扩展。
 *
 * 奥森 2026-12-26 晚方向「语言文化背景」：按当前 App 语言（I18n.current()，与 AppStorage 'lang' 同源）
 * 为游戏背景层返回该语言/文化的专属淡色背景图；RC750 起 18 个随包语言全部收录浅色版（culture_bg_<key>.png），
 * RC754 起同时收录 18 张深色专属版（culture_bg_<key>_dark.png），art() 读全局 AppStorage 'themeDark'
 * （ProgressStore 维护，与各游戏 @Prop theme.isDark 同一来源）自动在深色主题切到深色版；
 * 未收录语言回退到各游戏原有背景插画（fallback）。纯展示层：不参与玩法、判定、计分、日志。
 */
import { I18n } from './I18n';

export class LangCultureBg {
  /** 已收录专属文化背景的语言代码（18 个随包语言，顺序同 I18n.LANGS） */
  static readonly SLICE: string[] = ['zh', 'zh-Hant', 'en', 'ja', 'ko', 'es', 'fr', 'de', 'pt', 'ru', 'it', 'ar', 'tr', 'vi', 'id', 'hi', 'nl', 'pl'];

  /** 当前语言命中的文化背景标识：18 语之一；未收录 → 'default'（回退各游戏原图，日志/自检可复算） */
  static tag(): string {
    const cur: string = I18n.current();
    if (LangCultureBg.SLICE.indexOf(cur) >= 0) { return cur; }
    return 'default';
  }

  /** 背景层图片源：命中的语言 → 该语言专属文化背景（深色主题读 themeDark 切深色版；未收录语言 → fallback） */
  static art(fallback: Resource): Resource {
    const t: string = LangCultureBg.tag();
    const dark: boolean = AppStorage.get<boolean>('themeDark') ?? false;
    if (dark) {
      if (t === 'zh') { return $r('app.media.culture_bg_zh_dark'); }
      if (t === 'zh-Hant') { return $r('app.media.culture_bg_zhhant_dark'); }
      if (t === 'en') { return $r('app.media.culture_bg_en_dark'); }
      if (t === 'ja') { return $r('app.media.culture_bg_ja_dark'); }
      if (t === 'ko') { return $r('app.media.culture_bg_ko_dark'); }
      if (t === 'es') { return $r('app.media.culture_bg_es_dark'); }
      if (t === 'fr') { return $r('app.media.culture_bg_fr_dark'); }
      if (t === 'de') { return $r('app.media.culture_bg_de_dark'); }
      if (t === 'pt') { return $r('app.media.culture_bg_pt_dark'); }
      if (t === 'ru') { return $r('app.media.culture_bg_ru_dark'); }
      if (t === 'it') { return $r('app.media.culture_bg_it_dark'); }
      if (t === 'ar') { return $r('app.media.culture_bg_ar_dark'); }
      if (t === 'tr') { return $r('app.media.culture_bg_tr_dark'); }
      if (t === 'vi') { return $r('app.media.culture_bg_vi_dark'); }
      if (t === 'id') { return $r('app.media.culture_bg_id_dark'); }
      if (t === 'hi') { return $r('app.media.culture_bg_hi_dark'); }
      if (t === 'nl') { return $r('app.media.culture_bg_nl_dark'); }
      if (t === 'pl') { return $r('app.media.culture_bg_pl_dark'); }
      return fallback;
    }
    if (t === 'zh') { return $r('app.media.culture_bg_zh'); }
    if (t === 'zh-Hant') { return $r('app.media.culture_bg_zhhant'); }
    if (t === 'en') { return $r('app.media.culture_bg_en'); }
    if (t === 'ja') { return $r('app.media.culture_bg_ja'); }
    if (t === 'ko') { return $r('app.media.culture_bg_ko'); }
    if (t === 'es') { return $r('app.media.culture_bg_es'); }
    if (t === 'fr') { return $r('app.media.culture_bg_fr'); }
    if (t === 'de') { return $r('app.media.culture_bg_de'); }
    if (t === 'pt') { return $r('app.media.culture_bg_pt'); }
    if (t === 'ru') { return $r('app.media.culture_bg_ru'); }
    if (t === 'it') { return $r('app.media.culture_bg_it'); }
    if (t === 'ar') { return $r('app.media.culture_bg_ar'); }
    if (t === 'tr') { return $r('app.media.culture_bg_tr'); }
    if (t === 'vi') { return $r('app.media.culture_bg_vi'); }
    if (t === 'id') { return $r('app.media.culture_bg_id'); }
    if (t === 'hi') { return $r('app.media.culture_bg_hi'); }
    if (t === 'nl') { return $r('app.media.culture_bg_nl'); }
    if (t === 'pl') { return $r('app.media.culture_bg_pl'); }
    return fallback;
  }
}
