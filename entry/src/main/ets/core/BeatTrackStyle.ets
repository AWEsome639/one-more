/**
 * RC569: 增加 diner 第二非标准包「茶餐厅·四轨出餐铃」（standard+tide+diner）；全18语自带，复用sbagh_diner.png，仅展示层不改节奏规则/AI-free判定/计分/生命/BEAT日志。
 * RC568: GBeatTrack 节奏轨道（#399 音乐节奏）——第五款风格包宿主（standard + tide）。
 * 新题「潮汐手记·四线浪谱」：RC562原创全龄「潮汐手记·灯塔守夜」宇宙把四轨下落节奏演绎成海边守夜——四道海光沿夜浪轨道落下，守夜人跟着潮拍轻敲同色海玻璃浪鼓接光；蜜金判定线、三盏灯芯、漏接熄灯、接完潮谱通关。
 * 仅展示层：标题/副标语/HUD标签/状态/胜负/规则脚注/配色/圆角/徽章；四轨谱面确定性、下落/判定(±30/±60)、计分/连击/生命、通关/加赏、BEAT*日志均零改。
 * 12字段全18语自带（zh键+zh-Hant+16译）；共享tide packName与RC562原创sbagh_tide.png；默认standard保持原版界面。
 */
import { TG } from './GameI18n';
import { BaghStyle } from './BaghStyle';

// 每条模板即 GameI18n.DICT 键；desc 为picker风格说明（现代冗余desc字段，已由integrity白名单允许）。
const TIDE: Record<string, string> = {
  "title": "潮汐手记·四线浪谱",
  "tagline": "四道海光落下，守夜人跟着潮拍接住",
  "score_text": "潮光得分 {0}",
  "lives_text": "灯芯 {0} 盏",
  "msg_ready": "潮声将起，守夜人凝神…",
  "msg_go": "浪起来了，跟着节拍接住海光",
  "msg_perfect": "潮音清亮 · {0} 连拍",
  "msg_good": "浪拍接稳 · {0} 连拍",
  "msg_win": "通关！余下的灯芯化作蜜金加赏",
  "msg_lose": "灯芯熄了，海潮先歇一歇",
  "rule": "海光落到蜜金判定线时，轻点同色浪鼓接住它；漏接会熄一盏灯芯，接满整段潮谱便通关。",
  "desc": "原创全龄潮汐守夜手记：四道海光沿夜浪轨道落下，守夜人跟着潮拍敲响四色浪鼓接光；深海夜蓝、海盐青、灯塔蜜金与珊瑚，全年龄。",
};

// RC569: 茶餐厅·四轨出餐铃（diner）——RC557原创全龄复古街坊茶餐厅「茶餐厅·伙记手记」到第五宿主GBeatTrack节奏轨道；四色餐单光牌下滑，伙记跟拍按响四盏出餐铃；暖烘焙色/奶油黄/番茄红/海盐青/蜜糖金；纯展示层。
const DINER: Record<string, string> = {
  "title": "茶餐厅·四轨出餐铃",
  "tagline": "四色餐单滑下，伙记跟着拍子按铃出餐",
  "score_text": "出餐得分 {0}",
  "lives_text": "奶茶 {0} 杯",
  "msg_ready": "出餐铃预热中，伙记系好围裙…",
  "msg_go": "叮咚！跟着拍子，看见餐单到线就按铃",
  "msg_perfect": "叮咚清脆 · {0} 连单",
  "msg_good": "稳稳接单 · {0} 连单",
  "msg_win": "全部上齐！剩下的奶茶化作蜜糖小费",
  "msg_lose": "奶茶见底啦，伙记先喘口气",
  "rule": "餐单光牌滑到金边出餐线时，轻点同色出餐铃接单；漏按会少一杯奶茶，三杯都没了就收工；接完所有餐单便过关。",
  "desc": "原创全龄复古街坊茶餐厅出餐手记：四色餐单光牌沿出餐轨滑下，伙记跟拍按响四盏出餐铃；奶油黄、番茄红、海盐青与蜜糖金，热气腾腾又提神，全年龄。",
};

export class BeatTrackStyle {
  static readonly TIDE: string = 'tide';
  static readonly DINER: string = 'diner';
  static readonly IDS: string[] = ['standard', 'tide', 'diner'];

  /** 风格包文案表入口：非标准tide返回TIDE；standard保持原版。 */
  static table(pack: string): Record<string, string> {
    if (pack === 'tide') { return TIDE; }
    if (pack === 'diner') { return DINER; }
    return {};
  }

  /** 当前风格下某展示字段的本地化模板（仅tide有专属表；调用方只在isTide时取用）。 */
  static tpl(pack: string, field: string): string {
    if (pack === 'tide') {
      const v: string = TIDE[field];
      if (v !== undefined && v.length > 0) { return TG(v); }
    }
    if (pack === 'diner') {
      const d: string = DINER[field];
      if (d !== undefined && d.length > 0) { return TG(d); }
    }
    return '';
  }

  /** picker 风格说明：tide走本宿主专属浪谱desc；standard沿用共享标准说明。 */
  static packDesc(pack: string): string {
    if (pack === 'tide') { return TG(TIDE['desc']); }
    if (pack === 'diner') { return TG(DINER['desc']); }
    return BaghStyle.packDesc(pack);
  }

  static pickerTitle(): string { return BaghStyle.pickerTitle(); }
  static pickerDesc(): string { return BaghStyle.pickerDesc(); }
  static packName(pack: string): string { return BaghStyle.packName(pack); }
}
