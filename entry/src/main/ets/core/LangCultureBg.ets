/**
 * RC749：语言文化背景（竖切片）—— 背景化机制的语言扩展。
 *
 * 奥森 2026-12-26 晚方向「语言文化背景」：按当前 App 语言（I18n.current()，与 AppStorage 'lang' 同源）
 * 为游戏背景层返回该语言/文化的专属淡色背景图；本轮竖切片先收录 zh / ja / en / ar / ru 五语，
 * 其余 13 语暂回退到各游戏原有背景插画（fallback）。纯展示层：不参与玩法、判定、计分、日志。
 */
import { I18n } from './I18n';

export class LangCultureBg {
  /** 已收录专属文化背景的语言代码（本轮竖切片 5 语；与 I18n.LANGS 的 code 一致） */
  static readonly SLICE: string[] = ['zh', 'ja', 'en', 'ar', 'ru'];

  /** 当前语言命中的文化背景标识：'zh' | 'ja' | 'en' | 'ar' | 'ru' | 'default'（日志/自检可复算） */
  static tag(): string {
    const cur: string = I18n.current();
    if (cur === 'zh') { return 'zh'; }
    if (cur === 'ja') { return 'ja'; }
    if (cur === 'en') { return 'en'; }
    if (cur === 'ar') { return 'ar'; }
    if (cur === 'ru') { return 'ru'; }
    return 'default';
  }

  /** 背景层图片源：命中的语言 → 专属文化背景；未收录语言（或 default 分支）→ fallback（各游戏原有插画） */
  static art(fallback: Resource): Resource {
    const t: string = LangCultureBg.tag();
    if (t === 'zh') { return $r('app.media.culture_bg_zh'); }
    if (t === 'ja') { return $r('app.media.culture_bg_ja'); }
    if (t === 'en') { return $r('app.media.culture_bg_en'); }
    if (t === 'ar') { return $r('app.media.culture_bg_ar'); }
    if (t === 'ru') { return $r('app.media.culture_bg_ru'); }
    return fallback;
  }
}
