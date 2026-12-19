/**
 * #438 虎羊棋 Bagh-Chal —— 展示层「风格包」文案表（RC538 竖切片）。
 *
 * 只作用于展示层：标题/副标语/胶囊/状态/消息/提示与理由/按钮的语气 + 排版 + 配色 + 徽章。
 * 判定、AI、计分、日志（BAGH_*）完全不读取本文件，保持规范可复算。
 * 每个模板都是一条 GameI18n.DICT 键：18 语自带（zh 原文、zh-Hant 繁体、其余 16 语显式列），
 * 不使用中英兜底。新增字段须同步 18 语并过 I18NPH/卫生审计。
 */
import { TG, TG2 } from './GameI18n';

const STD: Record<string, string> = {
  'title': '虎羊棋',
  'tagline': '四虎跳吃五羊，群羊围困猛虎！',
  'pill_cap': '已吃 {0}/{1}',
  'pill_score': '得分 {0}',
  'pill_goat': '待布羊 {0}',
  'hint_left': '提示 {0} / {1}',
  'status_over': '本局结束',
  'status_ai': '羊群布阵中…',
  'status_your': '轮到你（虎）',
  'msg_start': '点选一只猛虎，再点高亮落点行动。',
  'msg_your_turn': '轮到你行动：点选猛虎，再点高亮落点。',
  'msg_win_stuck': '羊群无步可走，猛虎获胜！',
  'msg_win5': '五羊入腹，虎群获胜！',
  'msg_draw_nocap': '久战无吃子，和棋。',
  'msg_draw_rep': '三次重复局面，和棋。',
  'msg_lose': '猛虎被围困，羊群获胜。',
  'msg_selected': '已选中：蓝框可走一步，绿框可跳吃。',
  'msg_pick_first': '请先点选一只猛虎。',
  'msg_bad_move': '这一步走不通，换只猛虎试试。',
  'msg_jump': '猛虎跳起，叼走一只羊！',
  'msg_step': '猛虎向前一步。',
  'msg_no_hints': '提示次数用完了，靠你自己啦！',
  'msg_hint_jump': '提示：从闪蓝格跳到绿格，吃掉红框的羊！',
  'msg_hint_step': '提示：把闪蓝格的猛虎移到绿格。',
  'why_jump': '理由：这步跳吃后盘上还剩 {0} 只羊，猛虎有 {1} 个合法落点。',
  'why_step': '理由：走完后猛虎有 {0} 个合法落点，局面最稳。',
  'btn_hint': '提示',
  'btn_restart': '重开',
};

// 成年版·雌小鬼·杂鱼挑逗（PG-13，仅俏皮嘴硬；角色为成年虚构人格；不涉露骨、不辱真人、不碰真实机构）
const BRAT: Record<string, string> = {
  'title': '杂鱼♡虎羊棋',
  'tagline': '四只大猫也想抓本小姐的羊群？哼，杂鱼♡',
  'pill_cap': '叼走的杂鱼 {0}/{1}',
  'pill_score': '女王得分 {0}',
  'pill_goat': '未就位杂鱼 {0}',
  'hint_left': '偷瞄提示 {0} / {1}',
  'status_over': '本局收工，哼♡',
  'status_ai': '杂鱼羊群在磨蹭…',
  'status_your': '轮到本虎♡',
  'msg_start': '点一只猛虎，再点高亮格——别让本虎等太久哦♡',
  'msg_your_turn': '到你了啦：点一只猛虎，再点高亮格，快点嘛♡',
  'msg_win_stuck': '杂鱼羊群走不动了，本虎赢定了♡',
  'msg_win5': '五只杂鱼下肚，哼，本虎厉害吧？♡',
  'msg_draw_nocap': '拖这么久还没吃子…算和棋，哼。',
  'msg_draw_rep': '又是这个局面，和棋啦——才不是本虎心软。',
  'msg_lose': '呜…本虎被杂鱼围住了，这次算你赢。',
  'msg_selected': '选中啦：蓝框走一步，绿框跳吃，杂鱼看清楚♡',
  'msg_pick_first': '先点一只猛虎啦，杂鱼♡',
  'msg_bad_move': '走不通喔，换只猛虎试试，别逞强啦♡',
  'msg_jump': '猛虎扑过去，叼走一只杂鱼♡',
  'msg_step': '本虎轻轻迈一步，哼♡',
  'msg_no_hints': '提示被本虎用光啦，剩下的自己想办法，杂鱼♡',
  'msg_hint_jump': '提示：从闪蓝格跳到绿格，叼走红框里的杂鱼♡',
  'msg_hint_step': '提示：把闪蓝格的大猫挪到绿格，快点♡',
  'why_jump': '理由：这步跳吃后还剩 {0} 只杂鱼，本虎有 {1} 个合法落点，稳赢♡',
  'why_step': '理由：走完后本虎有 {0} 个合法落点，最稳啦♡',
  'btn_hint': '提示♡',
  'btn_restart': '重开♡',
};

// 废话文学：一本正经绕圈子，事实与指令不变
const NONSENSE: Record<string, string> = {
  'title': '虎羊棋，或者也可以说：老虎和羊一起下的一盘棋',
  'tagline': '虎是四只虎，羊是二十只羊，棋就是这一盘棋。',
  'pill_cap': '截至目前为止已经被吃掉的羊为 {0} 只，而满额是 {1} 只',
  'pill_score': '此时此刻的得分，不多不少，正好是 {0} 分',
  'pill_goat': '尚未布置到棋盘之上的羊，经清点共有 {0} 只',
  'hint_left': '还能使用的提示数量为 {0} 次，上限是 {1} 次',
  'status_over': '这一局棋到此也就结束了，换言之，它不再继续了',
  'status_ai': '羊群正在布阵，也就是说羊还没有布完',
  'status_your': '现在轮到猛虎这边行动了',
  'msg_start': '要做的动作说起来很简单：先点一只猛虎，再点一个高亮的落点，便完成了这一步。',
  'msg_your_turn': '轮到你了；所谓轮到你，就是先点猛虎，再点高亮的落点。',
  'msg_win_stuck': '羊已经没有能走的地方，而羊不能走，也就意味着猛虎赢了。',
  'msg_win5': '五只羊都被吃了，吃满五只即为获胜，所以猛虎赢了。',
  'msg_draw_nocap': '已经很久没有吃到羊了，没有吃子，因此判定为和棋。',
  'msg_draw_rep': '同一个局面出现了三次，三次出现即重复，重复便判和棋。',
  'msg_lose': '猛虎已无处可走，换句话说，被围困的结果就是羊赢了。',
  'msg_selected': '已经被选中的猛虎，蓝框表示可以走一步，绿框表示可以跳吃。',
  'msg_pick_first': '在走棋之前，首先要做的事情是先点选一只猛虎。',
  'msg_bad_move': '这个落点无法到达，也就是说走不通，不妨换一只猛虎再试。',
  'msg_jump': '猛虎跳起来了；它跳起来的结果，就是叼走了一只羊。',
  'msg_step': '猛虎向前移动了一步，这一步的意义就是向前一步。',
  'msg_no_hints': '提示的次数已经用完了；用完了，也就是没有提示可用了。',
  'msg_hint_jump': '提示：从闪蓝格跳到绿格；跳到绿格之后，吃掉红框里的那只羊。',
  'msg_hint_step': '提示：把闪蓝格里的猛虎移到绿格，所谓移到，就是让它去那里。',
  'why_jump': '理由如下：这样跳吃以后，盘上余下的羊有 {0} 只，猛虎可走的合法落点有 {1} 个。',
  'why_step': '理由如下：这样走完以后，猛虎拥有的合法落点数量是 {0} 个，也就是最稳的数量。',
  'btn_hint': '提示呀',
  'btn_restart': '重开吧',
};

// Q版软萌治愈：全年龄向，软萌陪伴；严格不涉情色/暧昧/幼态性化
const CHIBI: Record<string, string> = {
  'title': '软乎乎虎羊棋',
  'tagline': '小老虎和小羊羊的温柔追逐，一起慢慢下棋吧～',
  'pill_cap': '被逗走的小羊 {0}/{1}',
  'pill_score': '亮晶晶的得分 {0}',
  'pill_goat': '还没出门的羊 {0}',
  'hint_left': '小提示 {0} / {1}',
  'status_over': '这一局结束啦，辛苦啰～',
  'status_ai': '小羊们排好队，慢慢来～',
  'status_your': '轮到你和小老虎啦～',
  'msg_start': '轻轻点一只小老虎，再点发亮的格子，就可以出发啦～',
  'msg_your_turn': '轮到你啦！轻轻点一只小老虎，再点发亮的格子吧～',
  'msg_win_stuck': '小羊们走不动啦，小老虎这一局赢啰～',
  'msg_win5': '小羊们被逗走了五只，小老虎赢啦～',
  'msg_draw_nocap': '好久没有吃子啦，就温柔地握手言和吧～',
  'msg_draw_rep': '同样的局面出现三次啦，这一局和棋～',
  'msg_lose': '小老虎被小羊们围住啦，羊群赢啰～',
  'msg_selected': '选中啦：蓝框是一步，绿框是跳吃，慢慢看～',
  'msg_pick_first': '先轻轻点一只小老虎吧～',
  'msg_bad_move': '这里走不通喔，换一只小老虎试试看～',
  'msg_jump': '小老虎跳起来，轻轻叼走一只小羊～',
  'msg_step': '小老虎往前迈了一小步～',
  'msg_no_hints': '提示用完啦，接下来靠你自己慢慢想喔～',
  'msg_hint_jump': '提示：从闪蓝格跳到绿格，轻轻带走红框里的小羊～',
  'msg_hint_step': '提示：把闪蓝格的小老虎移到绿格吧～',
  'why_jump': '理由：这样跳吃以后还剩 {0} 只小羊，小老虎有 {1} 个合法落点喔～',
  'why_step': '理由：这样走完以后，小老虎有 {0} 个合法落点，稳稳的～',
  'btn_hint': '小提示',
  'btn_restart': '再来一次',
};

export class BaghStyle {
  static readonly STD: string = 'standard';
  static readonly BRAT: string = 'brat';
  static readonly NONSENSE: string = 'nonsense';
  static readonly CHIBI: string = 'chibi';
  static readonly IDS: string[] = ['standard', 'brat', 'nonsense', 'chibi'];

  private static table(pack: string): Record<string, string> {
    if (pack === 'brat') { return BRAT; }
    if (pack === 'nonsense') { return NONSENSE; }
    if (pack === 'chibi') { return CHIBI; }
    return STD;
  }

  /** 取当前语言下的模板（已本地化；占位符保留由 TG2 负责） */
  static tpl(pack: string, key: string): string {
    const m: Record<string, string> = BaghStyle.table(pack);
    const v: string = m[key];
    if (v !== undefined) { return TG(v); }
    const s: string = STD[key];
    return s !== undefined ? TG(s) : '';
  }

  /** 带占位符文案：p0/p1 省略时等价 TG(tpl) */
  static line(pack: string, key: string, p0?: number | string, p1?: number | string): string {
    const raw: string = BaghStyle.raw(pack, key);
    if (p0 === undefined) { return TG(raw); }
    return TG2(raw, p0, p1);
  }

  /** 中文模板原始串（仅用于 TG2 查表） */
  static raw(pack: string, key: string): string {
    const m: Record<string, string> = BaghStyle.table(pack);
    const v: string = m[key];
    if (v !== undefined) { return v; }
    const s: string = STD[key];
    return s !== undefined ? s : '';
  }

  static hintIcon(pack: string): string {
    if (pack === 'brat') { return '♡'; }
    if (pack === 'nonsense') { return '✎'; }
    if (pack === 'chibi') { return '🌼'; }
    return '💡';
  }

  static packName(pack: string): string {
    if (pack === 'brat') { return TG('雌小鬼·杂鱼挑逗（成年版）'); }
    if (pack === 'nonsense') { return TG('废话文学'); }
    if (pack === 'chibi') { return TG('Q版软萌治愈'); }
    return TG('标准');
  }

  static packDesc(pack: string): string {
    if (pack === 'brat') { return TG('成年角色｜俏皮嘴硬的轻度挑逗，仅 PG-13 的轻松斗嘴'); }
    if (pack === 'nonsense') { return TG('一本正经地绕圈子，听君一席话，如听一席话'); }
    if (pack === 'chibi') { return TG('全年龄｜小老虎和小羊的温柔陪伴，软乎乎地慢慢下棋'); }
    return TG('原始经典风格，默认使用');
  }

  static pickerTitle(): string { return TG('风格包'); }
  static pickerDesc(): string { return TG('只换语气、排版、配色与徽章；玩法、规则、AI、计分和日志都不变。'); }
}
