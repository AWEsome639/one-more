/**
 * 风格包 · 第二款游戏竖切片（RC542）：#415 打地鼠 / Whac-a-Mole（whac）。
 * 首批开放：standard（原始经典，不读本表）+ brat / nonsense / chibi / bulletin。
 * 只改展示层：标题、副标语、三胶囊、状态/结果消息、按钮、规则脚注、配色/圆角/徽章与选择器。
 * 玩法（30s、3×3 洞口、随机冒头/停留/间隔、difficulty 目标 8/12/16）、计分、AI、自测与日志
 * （WHACKTEST / WHACK_SPAWN / WHACK_HIT / WHACKEND）完全不依赖本模块；默认 standard。
 * 文案取自 GameI18n.DICT（每字段随包携带 App 全部 18 语）；选择器标题/说明/包名复用通用风格元数据。
 * 合规：brat 仅 PG-13 俏皮嘴硬（针对敲击成绩，不下流、不辱骂真人）；chibi 全年龄；
 * nonsense 仅废话绕圈；bulletin 明确整活/非官方/不代表任何机构、不伪装真实公文或机构。
 */
import { TG } from './GameI18n';

const BRAT: Record<string, string> = {
  "title": "打地鼠·杂鱼别躲啦",
  "tagline": "哼，30 秒内连冒头的地鼠都敲不到？杂鱼～手速这么慢可不行哦？",
  "pill_time": "还剩 {0} 秒，杂鱼抓紧哦",
  "pill_hit": "已敲中 {0}/{1} 只",
  "pill_miss": "敲空 {0} 次，真笨拙呢",
  "msg_idle": "听好了：30 秒内敲中冒头的地鼠得分，点空不扣分；敲够 {0} 只才算达标。别让我一直看笑话呀，杂鱼～",
  "msg_go": "发什么呆？地鼠冒头了，快点敲下去呀，杂鱼～",
  "msg_win": "时间到！敲中 {0}/{1} 只，勉强过关。哼，才没有夸你，别得意啦！",
  "msg_lose": "时间到！只敲中 {0}/{1} 只——连慢吞吞的地鼠都追不上，真是拿你没办法呢，杂鱼～",
  "btn_start": "开始挑战吧，杂鱼～",
  "btn_restart": "重来一局，别认输哦",
  "msg_rule": "规则：30 秒内点中冒头的地鼠得分，点空不扣分；当前达标线 {0} 只。做不到的话，我可要笑你咯，杂鱼～",
};

const NONSENSE: Record<string, string> = {
  "title": "打地鼠，或者说：把冒头的地鼠敲一下这件事",
  "tagline": "时间在走的时候，时间也在流逝；地鼠冒头的那一刻，它也就冒头了。",
  "pill_time": "剩下的时间还有 {0} 秒，也就是 {0} 秒",
  "pill_hit": "敲中的地鼠是 {0} 只，而目标恰好是 {1} 只",
  "pill_miss": "敲空的次数是 {0} 次，每一次都算一次",
  "msg_idle": "打地鼠这件事，说到底就是在 30 秒内点中冒头的地鼠；点空不扣分，而敲够 {0} 只的时候，你也就达标了。",
  "msg_go": "地鼠冒头了。此时你要做的事，就是点击那只已经冒头的地鼠。",
  "msg_win": "时间到了。你敲中了 {0} 只，目标是 {1} 只——当你达标的时候，你就已经达标了。",
  "msg_lose": "时间到了。你敲中了 {0} 只，目标是 {1} 只。未达标这件事，也已经发生了。",
  "btn_start": "开始，就是现在开始",
  "btn_restart": "重新来过，也就是再来一次",
  "msg_rule": "规则：30 秒内点中冒头地鼠得分，点空不扣分；达到当前目标 {0} 只即通关。达标就是达标。",
};

const CHIBI: Record<string, string> = {
  "title": "打地鼠·轻轻敲一下",
  "tagline": "小地鼠探头啦～拿起小锤子，轻轻敲一下，今天也慢慢变厉害！",
  "pill_time": "还有 {0} 秒，慢慢来哦",
  "pill_hit": "已经敲到 {0}/{1} 只啦",
  "pill_miss": "敲空 {0} 次，也没关系呀",
  "msg_idle": "30 秒内，小地鼠会从 3×3 洞里探出头来，敲中它就加 1 分，敲空不扣分哦。敲到 {0} 只就通关啦，慢慢来～",
  "msg_go": "小地鼠探头啦～轻轻敲一下它吧！",
  "msg_win": "时间到！敲中了 {0}/{1} 只，太棒啦！小地鼠们都在为你鼓掌～",
  "msg_lose": "时间到啦～敲中 {0}/{1} 只，差一点点也没关系，下次一定可以哒！",
  "btn_start": "开始敲敲～",
  "btn_restart": "再玩一次～",
  "msg_rule": "规则：30 秒内敲中冒头的小地鼠得分，敲空不扣分；敲够 {0} 只就通关啦，别着急哦～",
};

const BULLETIN: Record<string, string> = {
  "title": "打地鼠·整活通报（非官方）",
  "tagline": "纯属整活·非官方通报：现就地鼠冒头情况通报如下，博君一笑，不代表任何机构！",
  "pill_time": "剩余办理时限 {0} 秒",
  "pill_hit": "已办结地鼠 {0}/{1} 件",
  "pill_miss": "空办 {0} 件，不计入绩效",
  "msg_idle": "现将打地鼠有关事项通报如下：30 秒内点中冒头地鼠得分，点空不扣分，办结 {0} 件即达标——特此整活。",
  "msg_go": "地鼠现已冒头，请立即点击处置——特此通报。",
  "msg_win": "经核，已办结地鼠 {0}/{1} 件，达标！工作成效显著，予以通报表扬（整活）。",
  "msg_lose": "经核，已办结地鼠 {0}/{1} 件，未达标。请继续整活、再接再厉（非官方戏仿）。",
  "btn_start": "启动整活（开始游戏）",
  "btn_restart": "重新整活",
  "msg_rule": "办理口径：30 秒内点中冒头地鼠得分，点空不扣分；本批次达标线 {0} 件。纯属整活、非官方，不代表任何机构。",
};

export class WhacStyle {
  static readonly STD: string = 'standard';
  static readonly BRAT: string = 'brat';
  static readonly NONSENSE: string = 'nonsense';
  static readonly CHIBI: string = 'chibi';
  static readonly BULLETIN: string = 'bulletin';
  static readonly IDS: string[] = ['standard', 'brat', 'nonsense', 'chibi', 'bulletin'];

  private static table(pack: string): Record<string, string> {
    if (pack === 'brat') { return BRAT; }
    if (pack === 'nonsense') { return NONSENSE; }
    if (pack === 'chibi') { return CHIBI; }
    if (pack === 'bulletin') { return BULLETIN; }
    return {};
  }

  /** 返回当前语言下的中文模板译文；standard 或未知 key 返回空串（调用方对 standard 走原版 TG）。 */
  static tpl(pack: string, key: string): string {
    const m: Record<string, string> = WhacStyle.table(pack);
    const v: string | undefined = m[key];
    if (typeof v !== 'string' || v.length === 0) { return ''; }
    return TG(v);
  }

  /** 填充 {0}/{1} 占位符（未提供则保留原样）。 */
  static line(pack: string, key: string, p0?: number | string, p1?: number | string): string {
    let s: string = WhacStyle.tpl(pack, key);
    if (p0 !== undefined) { s = s.split('{0}').join(String(p0)); }
    if (p1 !== undefined) { s = s.split('{1}').join(String(p1)); }
    return s;
  }

  /** 打地鼠专属的风格包说明（不含虎羊棋/棋局措辞）；standard 用通用的默认包说明。 */
  static packDesc(pack: string): string {
    if (pack === "brat") { return TG("成年角色｜打地鼠也要嘴硬逞强，轻度挑逗、仅 PG-13 的俏皮斗嘴"); }
    if (pack === "nonsense") { return TG("一本正经地绕圈子数地鼠，听君一席话，如听一席话"); }
    if (pack === "chibi") { return TG("全年龄｜软乎乎的小地鼠和温柔鼓励，敲敲打打也被治愈"); }
    if (pack === "bulletin") { return TG("纯属整活｜一本正经的通报腔播报打地鼠，明确非官方、不代表任何机构"); }
    if (pack === 'standard') { return TG('原始经典风格，默认使用'); }
    return '';
  }
}
