/**
 * RC566: 把 RC557 原创全龄复古街坊茶餐厅「茶餐厅·伙记手记」diner 宇宙跨到第三款风格游戏 Bagh-Chal 虎羊棋（12→13套）：新题「茶餐厅·虎纹挞棋」；四只焦糖虎纹蛋挞守茶桌、瓷青云朵羊客来叹茶；29字段全18语自带；复用RC557 sbagh_diner.png；提示小图标🍮；只换展示层，不改四虎规则/AI/计分/提示次数/why数值/BAGH日志。
 * RC564: tide「潮汐手记·灯塔守夜」原创宇宙跨到第三款风格游戏 Bagh-Chal 虎羊棋（11→12套），新题「潮汐手记·藤桥灯语」；四虎琥珀虎灯守潮雾藤桥、云朵羊客来访；29字段全18语自带；复用RC562 sbagh_tide.png；只换展示层，不改四虎规则/AI/计分/日志。
 * RC562: 共享风格包名新增 tide「潮汐手记·灯塔守夜」（Memory第19套原创海边灯塔守夜手记风；packName已供风格picker使用）。
 * #438 虎羊棋 Bagh-Chal —— 展示层「风格包」文案表（RC538 竖切片）。
 *
 * 只作用于展示层：标题/副标语/胶囊/状态/消息/提示与理由/按钮的语气 + 排版 + 配色 + 徽章。
 * 判定、AI、计分、日志（BAGH_*）完全不读取本文件，保持规范可复算。
 * 每个模板都是一条 GameI18n.DICT 键：18 语自带（zh 原文、zh-Hant 繁体、其余 16 语显式列），
 * 不使用中英兜底。新增字段须同步 18 语并过 I18NPH/卫生审计。
 * RC561: 雨林手记（jungle）「雨林手记·藤桥虎踪」——承接RC559 Memory/RC560 Whac原创全年龄雨林观察手记宇宙，跨游戏到第三款BaghChal，10→11套；全18语自带；只换展示层（四虎=玩家，AI羊群，温和说跃过羊访客请回家，不血腥）；真实走法/AI/五羊获胜/困毙/两和/计分/日志BAGH_*不变。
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

// 中二·羁绊解放：热血中二独白，原创意象（不影射既有 IP）；纯演出
const CHUUNI: Record<string, string> = {
  'title': '虎羊棋·羁绊解放',
  'tagline': '四虎觉醒，五羊之约——以羁绊之名，打破宿命的棋盘！',
  'pill_cap': '已吞噬的宿敌 {0}/{1}',
  'pill_score': '羁绊共鸣 {0}',
  'pill_goat': '待觉醒之羊 {0}',
  'hint_left': '命运启示 {0} / {1}',
  'status_over': '封印已定，此局落幕',
  'status_ai': '羊群结阵，黑暗正在低语…',
  'status_your': '轮到你了，解放者',
  'msg_start': '以吾之右臂起誓——点选猛虎，再点高亮落点，斩开命运吧！',
  'msg_your_turn': '宿命的回合已至：点选猛虎，再点高亮落点，解放你的力量！',
  'msg_win_stuck': '羊群的阵式已崩，猛虎踏破宿命，此乃既定的胜利！',
  'msg_win5': '五只宿敌已归位，虎之羁绊完全解放——胜利属于我们！',
  'msg_draw_nocap': '千年鏖战无血，命运之轮停转……此局，和！',
  'msg_draw_rep': '宿命回廊三度重演，时空闭环已成——和棋！',
  'msg_lose': '吾之猛虎被黑暗围困……但羁绊尚未断绝，下次定会归来！',
  'msg_selected': '已锁定猛虎：蓝框是宿命的一步，绿框是撕裂黑暗的跳吃！',
  'msg_pick_first': '先唤醒一只猛虎吧，解放者！',
  'msg_bad_move': '这道门径被命运封锁了，换一只猛虎，重开前路！',
  'msg_jump': '猛虎跃破虚空，一口吞下宿敌！',
  'msg_step': '猛虎踏出宿命的一步。',
  'msg_no_hints': '启示之力已耗尽……剩下的路，就用你的羁绊去开辟吧！',
  'msg_hint_jump': '启示：从闪蓝格跃向绿格，吞噬红框中的宿敌！',
  'msg_hint_step': '启示：将闪蓝格中的猛虎，引导至绿格。',
  'why_jump': '因果揭示：此跃之后，盘上余 {0} 只宿敌，猛虎仍有 {1} 处可行落点。',
  'why_step': '因果揭示：此步之后，猛虎拥有 {0} 处合法落点，命运最稳。',
  'btn_hint': '启示',
  'btn_restart': '重开封印',
};

// 古风江湖：虎啸山林、羊阵列前，落子如过招
const JIANGHU: Record<string, string> = {
  'title': '虎羊棋·江湖对弈',
  'tagline': '四虎啸山林，五羊列阵来。落子如过招，江湖在此盘。',
  'pill_cap': '已擒 {0}/{1}',
  'pill_score': '江湖声望 {0}',
  'pill_goat': '待布羊阵 {0}',
  'hint_left': '锦囊 {0} / {1}',
  'status_over': '棋局已终，江湖再会',
  'status_ai': '羊群结阵中…',
  'status_your': '轮到侠士出手',
  'msg_start': '请少侠点选猛虎，再点高亮落点，落子过招。',
  'msg_your_turn': '轮到少侠：先点猛虎，再点高亮落子。',
  'msg_win_stuck': '羊阵已困，无路可走——猛虎胜！',
  'msg_win5': '五羊既擒，虎啸山林——此局猛虎胜！',
  'msg_draw_nocap': '双方久未交锋，难分高下——此局和棋。',
  'msg_draw_rep': '同一局三度重现，江湖规矩判和。',
  'msg_lose': '猛虎为羊阵所困，此局羊群胜。',
  'msg_selected': '猛虎已出：蓝框可行一步，绿框可腾跃擒羊。',
  'msg_pick_first': '请先点选一只猛虎。',
  'msg_bad_move': '此路不通，少侠不妨换一只猛虎再行。',
  'msg_jump': '猛虎纵身一跃，叼走一羊！',
  'msg_step': '猛虎踏前一步，稳中求胜。',
  'msg_no_hints': '锦囊已尽，余下棋路且凭少侠自身修为。',
  'msg_hint_jump': '锦囊：由闪蓝格跃至绿格，擒下红框之羊！',
  'msg_hint_step': '锦囊：将闪蓝格之猛虎移向绿格。',
  'why_jump': '缘由：此跃之后盘上余羊 {0} 只，猛虎尚可落 {1} 处。',
  'why_step': '缘由：此步之后猛虎有 {0} 处合法落点，阵脚最稳。',
  'btn_hint': '锦囊',
  'btn_restart': '重开一局',
};

// 赛博·霓虹协议：冷峻终端/神经接驳/协议指令；原创科技意象
const CYBER: Record<string, string> = {
  'title': '虎羊棋·霓虹协议',
  'tagline': '神经接驳完成——四虎执行猎杀协议，羊群编译包围网。',
  'pill_cap': '已清除异常 {0}/{1}',
  'pill_score': '同步率积分 {0}',
  'pill_goat': '待部署单元 {0}',
  'hint_left': '解码提示 {0} / {1}',
  'status_over': '协议终止，连接断开',
  'status_ai': '羊群节点正在联机…',
  'status_your': '等待你的指令，操作员',
  'msg_start': '指令确认：点选猛虎，再点高亮落点，执行协议。',
  'msg_your_turn': '轮到你了，操作员：点选猛虎，再点高亮落点。',
  'msg_win_stuck': '羊群节点全部离线——猎杀协议执行成功。',
  'msg_win5': '五枚目标已清除，虎群协议满额完成——胜利！',
  'msg_draw_nocap': '长时间无数据包交换，系统判定平局。',
  'msg_draw_rep': '同一数据帧三度重传，协议判和。',
  'msg_lose': '虎群节点被羊群防火墙隔离——本局连接失败。',
  'msg_selected': '猛虎已上线：蓝框是合法跃迁点，绿框是猎杀跳吃目标。',
  'msg_pick_first': '请先选择一个猛虎节点。',
  'msg_bad_move': '无效指令：该节点无法跃迁，请切换猛虎。',
  'msg_jump': '猛虎跃迁成功，目标数据已被吞噬！',
  'msg_step': '猛虎完成一次稳定跃迁。',
  'msg_no_hints': '解码次数已耗尽——请手动执行余下协议。',
  'msg_hint_jump': '解码：从闪蓝格跃迁至绿格，清除红框目标！',
  'msg_hint_step': '解码：将闪蓝格的猛虎移动至绿格。',
  'why_jump': '数据回传：此跃迁后敌方剩余 {0} 节点，猛虎仍有 {1} 个可用落点。',
  'why_step': '数据回传：此步后猛虎拥有 {0} 个合法落点，连接最稳定。',
  'btn_hint': '解码',
  'btn_restart': '重启协议',
};

// 猫娘女仆·茶歇对弈：明确成年虚构猫娘女仆；仅 PG-13 礼貌治愈的端茶陪玩语气
const MAID: Record<string, string> = {
  'title': '虎羊棋·女仆茶歇',
  'tagline': '主人，猫娘女仆为您备好了红茶与棋盘，请慢慢享用喵～',
  'pill_cap': '已请走的羊羊 {0}/{1}',
  'pill_score': '服务评分 {0}',
  'pill_goat': '待入座的羊羊 {0}',
  'hint_left': '贴心提醒 {0} / {1}',
  'status_over': '茶歇结束，欢迎主人再来喵',
  'status_ai': '羊羊们正在排排坐…',
  'status_your': '主人，请落子喵～',
  'msg_start': '主人，请先点选一只猛虎，再点高亮的位置，猫娘会乖乖看着的喵～',
  'msg_your_turn': '轮到主人啦：先点猛虎，再点高亮位置喵～',
  'msg_win_stuck': '羊羊们已经无路可走啦，主人好厉害喵！',
  'msg_win5': '五只羊羊都乖乖回栏啦，主人赢啦喵～',
  'msg_draw_nocap': '谁也没有请走羊羊呢……这一局就当作平手茶歇吧喵。',
  'msg_draw_rep': '同样的棋局出现了三次，按规则判和喵。',
  'msg_lose': '猛虎被羊羊们围住啦……主人别灰心，猫娘给您续杯红茶喵。',
  'msg_selected': '猛虎选好啦：蓝框是普通移动，绿框是跳吃羊羊的位置喵。',
  'msg_pick_first': '主人，请先点选一只猛虎喵。',
  'msg_bad_move': '这里走不通哦，换一只猛虎试试吧喵。',
  'msg_jump': '猛虎轻轻一跃，请走了一只羊羊喵～',
  'msg_step': '猛虎稳稳地走了一步喵。',
  'msg_no_hints': '提醒次数用完啦，主人亲自出马吧喵～',
  'msg_hint_jump': '贴心提醒：从闪蓝格跳到绿格，请走红框里的羊羊喵。',
  'msg_hint_step': '贴心提醒：把闪蓝格的猛虎移到绿格喵。',
  'why_jump': '原因是这样喵：跳完后还剩 {0} 只羊羊，猛虎还有 {1} 个落点。',
  'why_step': '原因是这样喵：走完后猛虎有 {0} 个合法落点，最稳妥啦。',
  'btn_hint': '提醒',
  'btn_restart': '重新备茶',
};

// 互联网黑话·对齐颗粒度：职场黑话戏仿（纯属玩梗）
const BUZZ: Record<string, string> = {
  'title': '虎羊棋·对齐颗粒度',
  'tagline': '拉通棋盘，找到虎羊抓手，形成落子闭环，赋能最终胜利！',
  'pill_cap': '已闭环的羊只 {0}/{1}',
  'pill_score': '赋能得分 {0}',
  'pill_goat': '待拉通的羊只 {0}',
  'hint_left': '对齐提示 {0} / {1}',
  'status_over': '本局复盘已闭环',
  'status_ai': '羊群正在对齐颗粒度…',
  'status_your': '请操盘手赋能落子',
  'msg_start': '请先选择猛虎，再对齐高亮落点，打通本次落子闭环。',
  'msg_your_turn': '轮到你了：点选猛虎，再点高亮落点，形成落子闭环。',
  'msg_win_stuck': '羊群已无抓手，猛虎成功破局——结果导向，赢麻了！',
  'msg_win5': '五羊指标全部达成，虎群颗粒度对齐完毕——闭环成功！',
  'msg_draw_nocap': '本轮双方没有产出，颗粒度暂未对齐……复盘判和。',
  'msg_draw_rep': '同一局面重复三次，按底层逻辑判定为和棋。',
  'msg_lose': '猛虎被羊群组合拳闭环了……别慌，下次复盘再赋能！',
  'msg_selected': '猛虎已就位：蓝框是基础动作，绿框是跳吃羊羊的抓手。',
  'msg_pick_first': '先选中一只猛虎，作为本回合的切入点。',
  'msg_bad_move': '这个动作不在对齐范围内，换个猛虎抓手试试。',
  'msg_jump': '猛虎打通跳吃链路，成功闭环一只羊羊！',
  'msg_step': '猛虎完成一次稳健落子，沉淀有效动作。',
  'msg_no_hints': '提示赋能额度已用完，接下来靠操盘手自己破局。',
  'msg_hint_jump': '对齐提示：从闪蓝格跳到绿格，闭环红框里的羊羊！',
  'msg_hint_step': '对齐提示：把闪蓝格的猛虎移动到绿格。',
  'why_jump': '复盘逻辑：跳完后场上还剩 {0} 只羊羊，猛虎还有 {1} 个落点抓手。',
  'why_step': '复盘逻辑：走完后猛虎有 {0} 个合法落点，颗粒度最对齐。',
  'btn_hint': '对齐提示',
  'btn_restart': '重启闭环',
};

// 滚木政府·红头通报（RC545 原创架空宇宙）：一本正经的架空公告腔，只指涉虚构的滚木政府，不碰真实机构
const BULLETIN: Record<string, string> = {
  'title': '滚木政府·虎羊棋赛况通报',
  'tagline': '滚木政府办公厅主办·一本正经播报：四虎战报，博君一笑！',
  'pill_cap': '已办结的羊只 {0}/{1}',
  'pill_score': '通报表扬积分 {0}',
  'pill_goat': '待交办的羊只 {0}',
  'hint_left': '划重点 {0} / {1}',
  'status_over': '本期滚木政府通报到此结束',
  'status_ai': '羊群正在报送材料…',
  'status_your': '请猛虎同志阅处',
  'msg_start': '现将落子事项通报如下：请先点选猛虎，再点高亮落点——滚木政府特此通报。',
  'msg_your_turn': '轮到猛虎同志阅处：请先点选猛虎，再点高亮落点。',
  'msg_win_stuck': '羊群已无可行事项，猛虎工作成效显著，滚木政府予以通报表扬，奖励小红花一朵～',
  'msg_win5': '五只羊羊已全部办结，虎群年度指标圆满完成——滚木政府特此通报表扬！',
  'msg_draw_nocap': '双方长期未产出战果，经复盘研究，本次办理作和棋处理。',
  'msg_draw_rep': '同一局面重复三次，依据游戏规则，认定本局和棋。',
  'msg_lose': '猛虎被羊群联合围困，本局工作暂告失利，请勿气馁、下局再战。',
  'msg_selected': '猛虎已到岗：蓝框为常规动作，绿框为跳吃羊羊的重点事项。',
  'msg_pick_first': '请先点选一只猛虎，启动本次办理流程。',
  'msg_bad_move': '该动作不在本次办理清单内，请更换猛虎重新选题。',
  'msg_jump': '猛虎跨区办理，成功将一只羊羊闭环归档！',
  'msg_step': '猛虎按程序完成一次落子。',
  'msg_no_hints': '划重点次数已用完，请自行研读棋局。',
  'msg_hint_jump': '划重点：从闪蓝格跳到绿格，办理红框中的羊羊！',
  'msg_hint_step': '划重点：把闪蓝格的猛虎移向绿格。',
  'why_jump': '情况说明：此跳后盘上余 {0} 只羊羊，猛虎仍有 {1} 个可行落点。',
  'why_step': '情况说明：此步后猛虎有 {0} 个合法落点，工作局面最稳。',
  'btn_hint': '划重点',
  'btn_restart': '重新办理',
};

// RC561: 雨林手记·藤桥虎踪（jungle）——原创全年龄热带雨林观察站／探险手记；与Memory/Whac jungle同宇宙、同徽章、同色系；只换展示层，不改四虎/AI羊群/走法/五羊/困毙/两和/计分/日志。
const JUNGLE: Record<string, string> = {
  "title": "雨林手记·藤桥虎踪",
  "tagline": "四虎守藤桥，等云朵羊群来过招",
  "pill_cap": "跃过 {0}/{1} 只",
  "pill_score": "手记分 {0}",
  "pill_goat": "待就位访客 {0}",
  "hint_left": "线索 {0}/{1}",
  "status_over": "观察结束，收手记",
  "status_ai": "羊群布阵中，窸窸窣窣",
  "status_your": "轮到你，猛虎出步",
  "msg_start": "点一只猛虎，再点高亮的落点——藤桥对弈开始啦",
  "msg_your_turn": "轮到你啦，先点一只猛虎，再点高亮格",
  "msg_win_stuck": "羊群挪不动啦，猛虎布好局稳稳困住——这局你赢",
  "msg_win5": "跃过五只羊访客！猛虎收好手记，轻轻咕噜一声庆祝",
  "msg_draw_nocap": "蹲守太久没跃过羊，双方握手，记作和棋",
  "msg_draw_rep": "同一局面来回三次，和棋，各回各家",
  "msg_lose": "猛虎被羊群围得没处落脚，羊群赢——温柔地赢了",
  "msg_selected": "选中啦：蓝框走一步；绿框跃过羊并请走访客",
  "msg_pick_first": "还没选虎呢，先点一只猛虎",
  "msg_bad_move": "这格走不通，换只猛虎再试试",
  "msg_jump": "嗖——跃过一只羊，请走一位访客，记一次",
  "msg_step": "猛虎稳稳走一步",
  "msg_no_hints": "线索用完了，接下来靠你的眼睛",
  "msg_hint_jump": "看这儿：从闪蓝格跳到绿格，跃过红框那只羊",
  "msg_hint_step": "提示：把闪蓝格的猛虎移到绿格",
  "why_jump": "理由：跳后余 {0} 只羊，猛虎可落 {1} 处",
  "why_step": "理由：走完这步，猛虎有 {0} 个合法落点，最稳",
  "btn_hint": "问向导",
  "btn_restart": "再摆一局",
  "desc": "原创雨林观察站：四虎守藤桥格点，与云朵羊群对弈，轻点走步或跃过；深绿橙奶黄，全年龄。",
};


// RC564: 潮汐手记·藤桥灯语（tide）——RC562原创全年龄海边灯塔守夜手记宇宙跨到第三款Bagh-Chal虎羊棋；四虎化作琥珀虎灯守潮雾藤桥，与云朵羊客对弈；全29字段模板含desc，全18语自带；只换展示层，不改四虎规则/AI/五跃胜/困毙/两和/线索/why/BAGH日志。
const TIDE: Record<string, string> = {
  "title": "潮汐手记·藤桥灯语",
  "tagline": "四虎琥珀灯守潮雾藤桥，云朵羊客来对弈",
  "pill_cap": "已请 {0}/{1} 位羊客歇脚",
  "pill_score": "守夜灯下得分 {0}",
  "pill_goat": "还有 {0} 位羊客候场",
  "hint_left": "灯芯还剩 {0}/{1} 次",
  "status_over": "局终，守夜手记收笔",
  "status_ai": "咩咩，羊群在潮雾里布阵",
  "status_your": "轮到你了，虎灯亮起来",
  "msg_start": "先点一只猛虎，再点高亮落点，藤桥守夜开始",
  "msg_your_turn": "轮到你了，先点一只猛虎，再点高亮落点",
  "msg_win_stuck": "羊群没有步可走，猛虎稳守藤桥，守夜成功",
  "msg_win5": "跃过五位羊访客，请他们回灯屋歇脚，虎灯齐亮，获胜",
  "msg_draw_nocap": "很久没跃过羊，按规矩双方和棋，灯还亮着呢",
  "msg_draw_rep": "同一局面重复三次，和棋，灯影随潮水轻轻晃",
  "msg_lose": "猛虎被羊群围住，无步可走，这局羊群赢了，歇口气再守一夜",
  "msg_selected": "选中虎灯啦：蓝框走一步，绿框跃过羊客请他歇脚，红框是被跃过的羊",
  "msg_pick_first": "还没选虎呢，先点一只猛虎，再看高亮落点",
  "msg_bad_move": "这格走不通，换一只猛虎再试试，灯还亮着",
  "msg_jump": "叮——跃过一只羊客，请他回灯屋歇脚，记一次",
  "msg_step": "猛虎稳稳走了一步，灯影在水面轻轻晃了一下",
  "msg_no_hints": "提示已经用光啦，接下来就靠你自己的眼睛",
  "msg_hint_jump": "提示：从闪蓝格跳到绿格，跃过红框那只羊",
  "msg_hint_step": "提示：把闪蓝格里的猛虎，轻轻移到绿格",
  "why_jump": "理由：跃过后余{0}只羊，猛虎有{1}处合法落点",
  "why_step": "理由：走完这步，猛虎有{0}个合法落点，局面最稳",
  "btn_hint": "提灯问路",
  "btn_restart": "再守一夜",
  "desc": "原创海边灯塔守夜手记：四虎化作琥珀虎灯守藤桥，与云朵羊客对弈；轻点走步或跃过，海盐青、蜜金与珊瑚，全年龄。",
};


// RC566: 茶餐厅·虎纹挞棋（diner）——RC557原创全年龄复古街坊茶餐厅「茶餐厅·伙记手记」跨到第三款Bagh-Chal虎羊棋；四只焦糖虎纹蛋挞守茶桌、瓷青云朵羊客来叹茶；29字段全18语；淡奶黄/烘烤棕/焦糖/番茄红/瓷青；只换展示层，不改四虎规则/AI/计分/提示次数/why数值/日志。
const DINER: Record<string, string> = {
  "title": "茶餐厅·虎纹挞棋",
  "tagline": "四只虎纹蛋挞镇茶桌，云朵羊客来叹茶对弈",
  "pill_cap": "已请羊客叹茶 {0}/{1} 位",
  "pill_score": "茶桌伙记记分 {0}",
  "pill_goat": "候座羊客还有 {0} 位",
  "hint_left": "茶牌提示剩 {0}/{1} 次",
  "status_over": "局终，伙记收棋",
  "status_ai": "羊群咩咩摆阵，啜口奶茶",
  "status_your": "虎纹挞出炉，轮到你走",
  "msg_start": "点猛虎再点高亮落点，茶餐厅虎纹挞棋开局",
  "msg_your_turn": "轮到你了，先叹口茶再点猛虎，然后点高亮格",
  "msg_win_stuck": "羊群无步可走，猛虎稳守茶桌，这局获胜",
  "msg_win5": "跃过五位羊客，请它们去卡座叹茶，虎纹挞齐亮相，获胜",
  "msg_draw_nocap": "叹茶太久没跃过羊，这局按规矩握手和棋",
  "msg_draw_rep": "同一局面重复三次，和棋，杯底茶渍也认了",
  "msg_lose": "猛虎被羊客围住没处落脚，羊群赢，先饮杯茶",
  "msg_selected": "选中猛虎：蓝框走一步，绿框跃过羊客请它去叹茶，红框标出被跃的羊",
  "msg_pick_first": "还没选虎就点别处，记得先点一只猛虎哦",
  "msg_bad_move": "这格走不通，换只猛虎再试，慢慢来就好",
  "msg_jump": "叮一声跃过羊客，请它去叹茶领点心券，记一次",
  "msg_step": "猛虎稳稳走一步，茶杯轻晃，奶茶香也荡开",
  "msg_no_hints": "提示用完了，这局靠自己慢慢叹茶就好啦",
  "msg_hint_jump": "伙记茶牌提示：从闪蓝格跳到绿格，跃过红框那只羊",
  "msg_hint_step": "伙记茶牌提示：把闪蓝格的猛虎移到绿格",
  "why_jump": "理由：跃过后棋盘还剩 {0} 只羊，猛虎有 {1} 个合法落点",
  "why_step": "理由：走完这步，猛虎有 {0} 个合法落点，茶桌局面最稳",
  "btn_hint": "问伙记",
  "btn_restart": "再开一桌",
  "desc": "原创复古街坊茶餐厅：四虎化作焦糖虎纹蛋挞守茶桌，与云朵羊客对弈；轻点走步或跃过，淡奶黄、烘烤棕、番茄红、瓷青，全年龄。",
};

// RC593: 折纸风铃·虎羊折阵（origami，既有全局原创全年龄虚构纸艺手作风）扩至Bagh-Chal虎羊棋第十三非标包/第十四选择（第五风格宿主）；四只朱红纸虎/靛蓝纸羊/暖米和纸盘/紫青琥珀深靛圈；29字段全18语自带（授权DeepSeek草稿，拾海精校EN/DE），复用原创sbagh_origami.png；纯展示不改规则/AI搜索/提示落点/围困/和棋/计分/BAGH日志。虚构手作不对应真实品牌设计师商品展览第三方，无真实认证课程商业安全/现实承诺/IP赌博。
const ORIGAMI: Record<string, string> = {
  "title": "折纸风铃·虎羊折阵",
  "tagline": "四只红纸虎守和纸盘，靛蓝纸羊轻折来闯阵。",
  "pill_cap": "已轻跃纸羊 {0}/{1} 只",
  "pill_score": "手帖折痕分 {0}",
  "pill_goat": "待折纸羊还有 {0} 只",
  "hint_left": "风铃提示剩 {0}/{1} 次",
  "status_over": "局终，纸阵收帖",
  "status_ai": "纸羊轻轻折阵，风铃伴你想一想",
  "status_your": "轮到红纸虎，沿折痕走一步",
  "msg_start": "点一只红纸虎，再点高亮落点，和纸折阵开局",
  "msg_your_turn": "轮到你啦，先点红纸虎，再点高亮纸角落子",
  "msg_win_stuck": "纸羊被折得无路可走，红纸虎守稳纸阵，这局获胜",
  "msg_win5": "轻跃折住五只纸羊，把它们请到纸角歇息，手帖成阵，获胜",
  "msg_draw_nocap": "折来折去一直没跃到纸羊，按规矩握手和棋",
  "msg_draw_rep": "同一纸阵重复三次，和棋，风铃也认得这枚折痕",
  "msg_lose": "红纸虎被纸羊围得没处落脚，纸羊赢，抚平纸角再来",
  "msg_selected": "选好红纸虎：紫圈可走一步，青绿圈可轻跃，琥珀圈标出要轻跃的纸羊",
  "msg_pick_first": "还没选红纸虎就点纸角，记得先点一只红纸虎哦",
  "msg_bad_move": "这道折痕走不通，换只红纸虎再试，慢慢来就好",
  "msg_jump": "风铃一响，红纸虎轻跃过纸羊，把它折到纸角歇息，记一只",
  "msg_step": "红纸虎沿折痕稳稳走一步，纸角服帖，风铃轻响",
  "msg_no_hints": "风铃提示用完了，这局靠自己顺着折痕慢慢想",
  "msg_hint_jump": "风铃提示：从紫圈红纸虎跃到青绿圈，轻跃琥珀圈那只纸羊",
  "msg_hint_step": "风铃提示：把紫圈里的红纸虎移到青绿圈纸角",
  "why_jump": "理由：轻跃后阵里还剩 {0} 只纸羊，红纸虎有 {1} 个合法落点",
  "why_step": "理由：走好这步，红纸虎有 {0} 个合法落点，纸阵更稳",
  "btn_hint": "问风铃",
  "btn_restart": "重铺纸阵",
};

// RC593: 全18语desc为DICT键；Bagh历史统一schema不冗余desc于表，origami新表独立保存，由packDesc本地化读取。
const ORIGAMI_DESC: string = "原创全年龄虚构纸艺风铃策略小品：红纸鹤、靛蓝玻璃风铃与金铃组成既有原创徽章，是卡通手作玩趣，不对应任何真实纸艺品牌、设计师、商品、展览或第三方角色。暖米和纸铺成五路纸阵，四只朱红纸虎守阵，靛蓝纸羊轻折入场；紫圈表示可沿折痕走一步，青绿圈表示可轻跃，琥珀圈标出被轻跃后去纸角歇息的纸羊，深靛圈选中红纸虎。风铃提示、手帖计分与带理由的温柔建议都只换展示，不替玩家落子、不改变猛虎走步/跃过/围困/和棋与AI判断。纯策略益智娱乐，不提供真实手工艺认证、教学课程、商业或安全承诺，不作现实政治、医疗、法律、财务或胜负预测承诺；无第三方IP、真钱投注抽奖或赌博。规则、AI、提示、计分与日志保持标准。";

export class BaghStyle {
  static readonly STD: string = 'standard';
  static readonly BRAT: string = 'brat';
  static readonly NONSENSE: string = 'nonsense';
  static readonly CHIBI: string = 'chibi';
  static readonly CHUUNI: string = 'chuuni';
  static readonly JIANGHU: string = 'jianghu';
  static readonly CYBER: string = 'cyber';
  static readonly MAID: string = 'maid';
  static readonly BUZZ: string = 'buzz';
  static readonly BULLETIN: string = 'bulletin';
  static readonly JUNGLE: string = 'jungle';
  static readonly TIDE: string = 'tide';
  static readonly DINER: string = 'diner';
  static readonly ORIGAMI: string = 'origami';
  static readonly IDS: string[] = ['standard', 'brat', 'nonsense', 'chibi', 'chuuni', 'jianghu', 'cyber', 'maid', 'buzz', 'bulletin', 'jungle', 'tide', 'diner', 'origami'];

  private static table(pack: string): Record<string, string> {
    if (pack === 'brat') { return BRAT; }
    if (pack === 'nonsense') { return NONSENSE; }
    if (pack === 'chibi') { return CHIBI; }
    if (pack === 'chuuni') { return CHUUNI; }
    if (pack === 'jianghu') { return JIANGHU; }
    if (pack === 'cyber') { return CYBER; }
    if (pack === 'maid') { return MAID; }
    if (pack === 'buzz') { return BUZZ; }
    if (pack === 'bulletin') { return BULLETIN; }
    if (pack === 'jungle') { return JUNGLE; }
    if (pack === 'tide') { return TIDE; }
    if (pack === 'diner') { return DINER; }
    if (pack === 'origami') { return ORIGAMI; }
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
    if (pack === 'chuuni') { return '✦'; }
    if (pack === 'jianghu') { return '🍃'; }
    if (pack === 'cyber') { return '⚡'; }
    if (pack === 'maid') { return '🍵'; }
    if (pack === 'buzz') { return '📊'; }
    if (pack === 'bulletin') { return '📣'; }
    if (pack === 'jungle') { return '🔍'; }
    if (pack === 'tide') { return '🏮'; }
    if (pack === 'diner') { return '🍮'; }
    if (pack === 'origami') { return '🔔'; }
    return '💡';
  }

  static packName(pack: string): string {
    if (pack === 'brat') { return TG('雌小鬼·杂鱼挑逗（成年版）'); }
    if (pack === 'nonsense') { return TG('废话文学'); }
    if (pack === 'chibi') { return TG('Q版软萌治愈'); }
    if (pack === 'chuuni') { return TG('中二·羁绊解放'); }
    if (pack === 'jianghu') { return TG('古风江湖'); }
    if (pack === 'cyber') { return TG('赛博·霓虹协议'); }
    if (pack === 'maid') { return TG('猫娘女仆·茶歇对弈'); }
    if (pack === 'buzz') { return TG('互联网黑话·对齐颗粒度'); }
    if (pack === 'bulletin') { return TG('滚木政府·红头通报'); }
    if (pack === 'steel') { return TG('实干工业·滚木钢铁厂'); }
    if (pack === 'anime') { return TG('心跳学园·翻牌物语'); }
    if (pack === 'pixel') { return TG('霓虹像素街机'); }
    if (pack === 'abyss') { return TG('中二病·羁绊解放'); }
    if (pack === 'detective') { return TG('雾港侦探社·翻牌疑案'); }
    if (pack === 'bauhaus') { return TG('包豪斯极简·翻牌构成'); }
    if (pack === 'starship') { return TG('晨星号·翻牌航行日志'); }
    if (pack === 'fairytale') { return TG('星月手账·童话翻牌'); }
    if (pack === 'steampunk') { return TG('发条云雀·对齿手记'); }
    if (pack === 'origami') { return TG('折纸风铃·四季手帖'); }
    if (pack === 'inkwash') { return TG('水墨留白·翻牌小帖'); }
    if (pack === 'diner') { return TG('茶餐厅·伙记手记'); }
    if (pack === 'jungle') { return TG('雨林手记·绿野寻踪'); }
    if (pack === 'tide') { return TG('潮汐手记·灯塔守夜'); }
    return TG('标准');
  }

  static packDesc(pack: string): string {
    if (pack === 'brat') { return TG('成年角色｜俏皮嘴硬的轻度挑逗，仅 PG-13 的轻松斗嘴'); }
    if (pack === 'nonsense') { return TG('一本正经地绕圈子，听君一席话，如听一席话'); }
    if (pack === 'chibi') { return TG('全年龄｜小老虎和小羊的温柔陪伴，软乎乎地慢慢下棋'); }
    if (pack === 'chuuni') { return TG('以宿命与羁绊之名，解放被封印的力量！（纯中二演出）'); }
    if (pack === 'jianghu') { return TG('虎啸山林、羊阵列前，落子如过招的武侠意境'); }
    if (pack === 'cyber') { return TG('神经接驳、数据流与霓虹故障——冷峻的赛博终端语气'); }
    if (pack === 'maid') { return TG('成年女仆｜温柔猫娘端上红茶与棋盘，礼貌治愈的陪玩语气'); }
    if (pack === 'buzz') { return TG('拉通对齐、赋能闭环——一本正经说黑话的职场玩梗语气'); }
    if (pack === 'bulletin') { return TG('滚木政府·红头通报：一本正经播报虎羊棋赛况，连落子都要走流程'); }
    if (pack === "jungle") { return TG("原创雨林观察站：四虎守藤桥格点，与云朵羊群对弈，轻点走步或跃过；深绿橙奶黄，全年龄。"); }
    if (pack === "tide") { return TG("原创海边灯塔守夜手记：四虎化作琥珀虎灯守藤桥，与云朵羊客对弈；轻点走步或跃过，海盐青、蜜金与珊瑚，全年龄。"); }
    if (pack === "diner") { return TG("原创复古街坊茶餐厅：四虎化作焦糖虎纹蛋挞守茶桌，与云朵羊客对弈；轻点走步或跃过，淡奶黄、烘烤棕、番茄红、瓷青，全年龄。"); }
    if (pack === 'origami') { return TG(ORIGAMI_DESC); }
    return TG('原始经典风格，默认使用');
  }

  // RC593: origami第五风格宿主接入，hintIcon与packDesc本表读取。
  static pickerTitle(): string { return TG('风格包'); }
  static pickerDesc(): string { return TG('只换语气、排版、配色与徽章；玩法、规则、AI、计分和日志都不变。'); }
}
