/**
 * RC591: OneLine新增第十一非标包 origami「折纸风铃·一笔折笺」，跨玩法从翻牌/节奏延到一笔画；仅展示不改Euler玩法与日志；全18语；复用sbagh_origami.png。
 * RC583: OneLine新增第十项 chibi「Q版软萌·一笔小团子」；全龄软糯糖果治愈，仅展示不改玩法。
 * RC582: OneLine新增第九项 jungle「雨林手记·萤光藤径」；全龄治愈夜雨萤火，仅展示不改玩法。
 * RC581: OneLine新增第八项 nonsense「废话文学·一笔就是一笔」；全龄自嘲文字游戏，仅展示不改玩法。
 * RC578: OneLine新增第七项 buzz（既有全局互联网黑话），闭环一笔新题「互联网黑话·闭环一笔」；standard+diner+cyber+tide+maid+jianghu+buzz七选一；全18语；复用sbagh_buzz.png，仅展示不改玩法。
 * RC576: OneLine新增第五非标包 jianghu（既有全局古风江湖），墨砚游丝新题「古风江湖·一笔游丝」；standard+diner+cyber+tide+maid+jianghu六选一；全18语；复用sbagh_jianghu.png，仅展示不改玩法。
 * RC575: OneLine新增第四非标包 maid（既有全局猫娘女仆），绒线手记新题「猫娘女仆·绒线一笔」；standard+diner+cyber+tide+maid五选一；全18语；复用sbagh_maid.png，仅展示不改玩法。
 * RC573: OneLine新增第三非标包 tide（既有全局潮汐手记），一笔画专属新题「潮汐手记·一线拾光」；standard+diner+cyber+tide；全18语；复用sbagh_tide.png，仅展示不改玩法。
 * RC572: OneLine新增第二非标包 cyber（既有全局赛博·霓虹协议），一笔画专属新题「霓虹线迹·一笔通路」；standard+diner+cyber；全18语；复用sbagh_cyber.png，仅展示不改玩法。
 * RC567: OneLine 一笔画（#? 欧拉路径小游戏）——第四款风格包宿主（standard + diner）。
 * 新题「茶餐厅·一笔拉花」：RC557原创全龄复古街坊茶餐厅「茶餐厅·伙记手记」把一笔画演绎成拉花手记——亮奶泡起点，一勺奶泡沿焦糖线一笔拉完，走错撤回一笔、换杯重来、再来一杯。
 * 只换展示层：标题/副标语/消息/计数/按钮/规则页/配色/圆角/徽章；Euler图生成、相邻未用边判定、撤销栈、通关、nextLevel、计分、ONELINE日志零改。
 * 14字段全18语自带（DICT：zh键+zh-Hant+16译）；复用共享diner packName与RC557原创sbagh_diner.png；默认standard不改原版界面。
 */
import { TG } from './GameI18n';
import { BaghStyle } from './BaghStyle';

// 每条模板即 GameI18n.DICT 键；desc 为picker风格说明（现代冗余desc字段，已由integrity白名单允许）。
const DINER: Record<string, string> = {
  "title": "茶餐厅·一笔拉花",
  "tagline": "一勺奶泡，一笔拉出茶餐厅的拉花",
  "msg_start": "从亮起的奶泡点出发，一笔连起所有焦糖线",
  "msg_good": "奶泡顺滑，继续拉花",
  "msg_bad_adj": "这里的奶泡线还接不上，换相邻的亮点试试",
  "msg_bad_used": "这条焦糖线已经拉过啦，换一条新线",
  "msg_undo": "往回带一笔，撤掉刚拉好的线",
  "msg_win": "一笔完成！热气腾腾的拉花出炉啦",
  "counter": "这杯已拉 {0}/{1} 笔",
  "btn_undo": "撤回一笔",
  "btn_new": "换杯重来",
  "btn_next": "再来一杯",
  "rule": "从亮起的奶泡点出发，只能沿着线一笔往前走，每条线只拉一次；连完所有线就完成一杯拉花，走错可撤回一笔或换杯重来。",
  "desc": "原创全龄复古街坊茶餐厅拉花手记：亮起奶泡起点，一笔连完焦糖线，拉出整杯热气腾腾的花纹；淡奶黄、焦糖棕、番茄红与瓷青，全年龄。",
};

// RC572: 赛博·霓虹协议（cyber，既有全局原创终端风格）扩至OneLine第四宿主第二非标包；新题「霓虹线迹·一笔通路」：从亮起信号起点一笔接通整张霓虹电路，未走暗线/已走青蓝脉冲/当前琥珀光标；纯一笔画无命数；全18语（豆包6组+desc草稿，拾海压缩HUD/desc）；复用原创sbagh_cyber.png；纯展示不改Euler图/判定/撤销/日志。
const CYBER: Record<string, string> = {
  "title": "霓虹线迹·一笔通路",
  "tagline": "从光缆起点出发，一笔接通所有霓虹线迹",
  "msg_start": "从高亮起点注入信号，一笔接通全部线缆",
  "msg_good": "通路接通，继续沿光缆前进",
  "msg_bad_adj": "此路未直连，请选择与当前节点相邻的亮线",
  "msg_bad_used": "该线缆已传输过信号，换一条未走通路",
  "msg_undo": "回退一步，撤销刚才的线缆接通",
  "msg_win": "全部节点接通！一笔完成光路握手",
  "counter": "已接通 {0}/{1} 条通道",
  "btn_undo": "回退一缆",
  "btn_new": "重载线路",
  "btn_next": "下一回路",
  "rule": "从高亮起点注入信号，只沿相邻未用线缆一笔前进，每条线缆仅接通一次；走完全部线缆即完成光路，误接可回退一步或重载线路。",
  "desc": "原创全龄赛博终端一笔画小品：从亮起的信号起点出发，一笔接通整张霓虹电路。未通线缆如冷光暗线，已通线缆点亮为青蓝脉冲，当前节点如终端光标；深海军蓝、霓虹青、脉冲粉与酸性绿，冷静益智，全年龄。",
};

// RC573: 潮汐手记（tide，既有全局原创全龄海岸守夜风格）扩至OneLine第四选项；新题「潮汐手记·一线拾光」：从珊瑚海玻璃起点一笔串完夜潮线，未走磨砂海蓝/已走薄荷海玻璃青/当前灯塔蜜金；全18语（DeepSeek授权API草稿，拾海控长审校）；复用原创sbagh_tide.png；纯展示不改Euler/判定/撤销/日志。
const TIDE: Record<string, string> = {
  "title": "潮汐手记·一线拾光",
  "tagline": "从亮起的海玻璃出发，一笔串起整夜潮光",
  "msg_start": "从亮起的潮珠起笔，沿潮线一笔串起海玻璃",
  "msg_good": "潮线顺畅，顺着微光继续往前",
  "msg_bad_adj": "这段潮线没有相连，换一颗相邻的亮点",
  "msg_bad_used": "这道潮痕已经走过啦，换一条还没走过的线",
  "msg_undo": "潮水轻轻退回，擦去刚才留下的潮痕",
  "msg_win": "整片潮滩都亮起来了！一笔拾回整夜潮光",
  "counter": "已串起 {0}/{1} 道潮痕",
  "btn_undo": "退潮一步",
  "btn_new": "重铺潮线",
  "btn_next": "下一潮汐",
  "rule": "从亮起的海玻璃起点起笔，只能沿相邻且未走过的潮线一笔前进，每条潮线只走一次；串完全部潮线就拾回整夜潮光，走错可退潮一步或重铺潮线。",
  "desc": "原创全龄潮汐守夜手记：从亮起的海玻璃起点起笔，一笔连遍汐灯角所有潮线，让暗下去的潮痕亮成薄荷潮光。深夜潮蓝、磨砂海玻璃青、灯塔蜜金与一点珊瑚橘，安静温柔，全年龄。",
};

// RC575: 猫娘女仆·绒线一笔（maid，既有全局原创全龄轻松咖啡馆猫娘女仆风）扩至OneLine第五选项；亮青柠绒球起点一笔绕完软绒花边，未走莓紫/已走草莓奶昔粉/当前奶油金；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_maid.png；纯展示不改Euler/判定/撤销/日志。
const MAID: Record<string, string> = {
  "title": "猫娘女仆·绒线一笔",
  "tagline": "从亮起的绒球起笔，一笔绕完全部花边",
  "msg_start": "从亮起的绒球起笔，沿毛线一笔绕完花边",
  "msg_good": "绒线顺滑，跟着铃铛声继续往前",
  "msg_bad_adj": "这根绒线没有相连，换一颗相邻的毛线团",
  "msg_bad_used": "这道花边已经绕过啦，换一根还没用的绒线",
  "msg_undo": "轻轻倒绕一圈，把刚绕好的绒线收回来",
  "msg_win": "所有花边都绕好啦！一笔织出软乎乎的猫窝",
  "counter": "已绕好 {0}/{1} 道花边",
  "btn_undo": "倒绕一圈",
  "btn_new": "换团新线",
  "btn_next": "再织一团",
  "rule": "从亮起的绒球起点起笔，只能沿相邻且还没绕过的绒线一笔前进，每根绒线只绕一次；绕完全部花边就完成一幅图案，绕错可倒绕一圈或换团新线。",
  "desc": "原创全龄猫娘女仆咖啡馆绒线手记：从亮起的绒球起点起笔，一笔绕过整张软绒花边，让暗下去的绒线亮成草莓奶昔粉。深莓可可、奶油白、抹茶青柠与蜜桃金，软萌温暖，全年龄。",
};

// RC576: 古风江湖·一笔游丝（jianghu，既有全局原创全龄古风江湖风）扩至OneLine第六选项；朱砂起笔，未走石青墨线点亮描金，灯金当前/青玉环；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_jianghu.png；纯展示不改Euler/判定/撤销/日志。
const JIANGHU: Record<string, string> = {
  "title": "古风江湖·一笔游丝",
  "tagline": "朱砂起笔，沿青玉墨线一笔走完回纹阵",
  "msg_start": "从朱砂起点运笔，沿墨线一笔走完回纹阵",
  "msg_good": "笔锋渐亮，沿着青玉铃声继续前行",
  "msg_bad_adj": "此处墨线未相通，请换一颗相邻的墨珠",
  "msg_bad_used": "这道回纹已描过，换一条未落的墨线",
  "msg_undo": "轻轻回锋半寸，把刚落下的墨线收回",
  "msg_win": "回纹全部描成啦！一笔点亮整幅游丝江湖图",
  "counter": "已描 {0}/{1} 道回纹",
  "btn_undo": "回锋一步",
  "btn_new": "换盏新墨",
  "btn_next": "再描一卷",
  "rule": "从朱砂墨珠起笔，只能沿相邻且尚未描过的墨线一笔前行，每条墨线只描一次；描完全部回纹即完成，若走岔可回锋一步或换盏新墨。",
  "desc": "原创全龄古风江湖墨砚小札：朱砂落笔，沿青玉墨线一笔描完全部回纹，暗下去的墨线渐次亮成描金暖光。松烟墨夜、旧宣米纸、青玉与琥珀金，清雅好玩，全年龄。",
};

// RC578: 互联网黑话·闭环一笔（buzz，既有全局原创全龄轻松互联网职场梗风）扩至OneLine第七选项；全龄虚构闹着玩，不冒真实公司/机构/人物；荧光青柠起点、暖阳黄当前、未通电光青链路、已通关电光青；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_buzz.png；纯展示不改Euler/判定/撤销/日志。
const BUZZ: Record<string, string> = {
  "title": "互联网黑话·闭环一笔",
  "tagline": "先对齐颗粒度，再一笔拉通所有节点",
  "msg_start": "从荧光起点切入，一笔拉通全部链路形成闭环",
  "msg_good": "链路已打通，颗粒度对齐，继续放大势能",
  "msg_bad_adj": "这条链路没接通，先找相邻的发光节点对齐",
  "msg_bad_used": "这条链路已经复用啦，换一条还没拉通的线",
  "msg_undo": "先回退一小步，把刚拉通的链路温柔回滚",
  "msg_win": "全链路拉通啦！完美闭环已沉淀，项目圆满收官",
  "counter": "已拉通 {0}/{1} 条链路",
  "btn_undo": "回滚一步",
  "btn_new": "重新对齐",
  "btn_next": "拉通下一盘",
  "rule": "从发光起点切入，只能沿相邻且尚未拉通的链路一笔前进，每条链路只拉通一次；全部拉通即形成闭环，走岔可回滚一步或重新对齐。",
  "desc": "原创全龄互联网黑话手记：把一笔画说成拉通链路、对齐颗粒度、沉淀闭环，纯属虚构轻松玩梗，不对应任何真实企业、产品、机构或人物。电光青已通链路、灰紫待办、荧光青柠起点、暖阳黄当前节点，配薰衣草白板与深夜茄紫看板，玩梗有度，全年龄。",
};

// RC581: 废话文学·一笔就是一笔（nonsense，既有全局原创全龄无厘头废话文学风）扩至OneLine第八选项；轻松自嘲同义反复，规则明确；靛蓝稿纸/夜校、灰靛待连丝点亮长春花蓝、蜜黄起点/桃珊瑚当前/薄荷环；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_nonsense.png；纯展示不改Euler/判定/撤销/日志。
const NONSENSE: Record<string, string> = {
  "title": "废话文学·一笔就是一笔",
  "tagline": "每一笔落下去，都是它落下去的那一笔",
  "msg_start": "从起点出发的时候，就是从起点出发",
  "msg_good": "这一笔连上了，也就是这一笔连上了",
  "msg_bad_adj": "这两点没连上，也就是它们还没有连线",
  "msg_bad_used": "这条线已经用过了，也就是它已经走过了",
  "msg_undo": "撤回这一步，也就是把这一步收回来",
  "msg_win": "所有线都走完了，这盘也就走完了",
  "counter": "走过 {0}/{1} 笔",
  "btn_undo": "撤回这句话",
  "btn_new": "重开一笔",
  "btn_next": "下一盘吧",
  "rule": "从发光起点出发，只能沿相邻且还没走过的线一笔前进，每条线只走一次；走完全部线即完成，走岔可撤回一步或重开一笔。",
  "desc": "原创全龄废话文学手记：把每一笔说成“落下去的那一笔”，把每次连接说成“也就是连上了”，只是轻松自嘲的文字游戏。靛蓝夜校稿纸、雾紫灰印刷，灰靛待连丝点亮为长春花蓝，蜜黄起点、桃珊瑚当前节点，安静诙谐，全年龄。",
};

// RC582: 雨林手记·萤光藤径（jungle，既有全局原创全龄治愈雨林观察手记风）扩至OneLine第九选项；夜雨林冠露珠点亮藤丝成金路，圆嫩芽起点，小萤火提灯逐空地走一次点亮全部藤灯；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_jungle.png；纯展示不改Euler玩法/判定/日志。
const JUNGLE: Record<string, string> = {
  "title": "雨林手记·萤光藤径",
  "tagline": "露珠沿着藤丝滚落，萤火把每一步轻轻点亮",
  "msg_start": "林冠醒来啦，从第一滴露珠出发吧",
  "msg_good": "藤丝亮了，萤火跟上这一步",
  "msg_bad_adj": "两处空地还没连上藤丝呢",
  "msg_bad_used": "这根藤丝已经亮过了，换一条吧",
  "msg_undo": "把刚走过的藤丝轻轻收回",
  "msg_win": "整座林冠的藤灯都亮啦！",
  "counter": "萤藤点亮 {0}/{1} 段",
  "btn_undo": "收回这一步",
  "btn_new": "重长新藤",
  "btn_next": "下一片林",
  "rule": "从发光嫩芽出发，沿藤丝一笔前进，只走相邻且还没点亮的藤丝，每段一次；藤灯全亮即完成，走岔可收回一步或重长新藤。",
  "desc": "原创全龄雨林治愈手记：夜雨停后的林冠，露珠把藤丝点亮成一条条金灿灿的小路，圆滚滚的嫩芽是起点，萤火提着小灯从一片空地飞到另一片；每段只走一次，把藤灯全照亮。深林夜绿、苔藓青与蜜光金，圆润厚边，安静又充满生机，全年龄。",
};

// RC583: Q版软萌·一笔小团子（chibi，既有全局原创全龄软萌治愈风）扩至OneLine第十选项；葡萄蓝莓夜盘、圆滚滚团子节点、薄荷领头牵手一笔，香草奶油已连/薰衣草环待命；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_chibi.png；纯展示不改Euler玩法/判定/日志。
const CHIBI: Record<string, string> = {
  "title": "Q版软萌·一笔小团子",
  "tagline": "小团子排好队，啵啵啵地一笔连起来",
  "msg_start": "奶糖铃响啦，从第一只小团子出发吧",
  "msg_good": "啵！两只小团子乖乖牵上手啦",
  "msg_bad_adj": "这两只小团子还没挨着，牵不到呢",
  "msg_bad_used": "这条路已经牵过手啦，换一条吧",
  "msg_undo": "把刚牵的小手轻轻松开",
  "msg_win": "所有小团子都手牵手啦，好棒！",
  "counter": "团子牵手 {0}/{1} 回",
  "btn_undo": "松开小手",
  "btn_new": "重新排队",
  "btn_next": "再排一队",
  "rule": "从发光的薄荷小团子出发，沿还没牵过手的相邻小团子一笔前进，每条连线只走一次；全部牵手即完成，走岔可松开小手或重新排队。",
  "desc": "原创全龄Q版软萌小团子手账：葡萄蓝莓夜空下，薄荷汽水、香草奶黄、草莓粉与薰衣草紫像刚做好的橡皮糖。圆滚滚的小团子乖乖排成四行，等一只薄荷色的小领头牵起第一笔；走过的小路会变成暖暖香草奶油，牵过手的地方亮起薰衣草小灯。胖乎乎的圆角盘与软糖色按钮，像把一整罐糖果轻轻倒进玻璃罐，甜软治愈，全年龄。",
};

// RC591: 折纸风铃·一笔折笺（origami，既有全局原创全年龄虚构纸艺手作风）扩至OneLine第十一选项；沿相邻未折折痕一笔成笺，原红鹤风铃原徽章；固定暖米奶油和纸舞台、未折烟靛灰/已折茜红加粗、若竹绿起点/琥珀当前/浅桃待命纸角与深靛烟蓝描边；r6圆润纸笺/r8纸屏边1.8；全18语自带（授权DeepSeek草稿，拾海审校并重写自然德语与精练EN/DE题名）；纯展示不改Euler图/相邻未用边判定/撤销/通关/计分/ONELINE日志。虚构手作不对应真实品牌设计师商品展览或第三方角色，纯益智无真实认证课程商业安全承诺/现实承诺/IP赌博。
const ORIGAMI: Record<string, string> = {
  "title": "折纸风铃·一笔折笺",
  "tagline": "笔尖沿着折痕走，风铃轻轻折成笺。",
  "msg_start": "从微亮的纸角落笔，沿折痕一笔折完整帖",
  "msg_good": "折痕服帖，笔尖顺着纸角继续走",
  "msg_bad_adj": "这两处纸角还没连着折痕，换相邻的一角试试",
  "msg_bad_used": "这道折痕已经折过啦，换一条还平展的",
  "msg_undo": "把刚折下的那一道轻轻展开，回到上一处纸角",
  "msg_win": "折痕全都落定！一笔折成一帖，听风铃轻响",
  "counter": "已折 {0}/{1} 道折痕",
  "btn_undo": "展开一折",
  "btn_new": "换张新纸",
  "btn_next": "再折一帖",
  "rule": "从微亮的纸角起笔，只能沿相邻且还没折过的折痕一笔前行，每道折痕只折一次；折完全部折痕即成整笺，走岔可展开一折或换张新纸。",
  "desc": "原创全年龄虚构纸艺风铃一笔画小品：红纸鹤、靛蓝玻璃风铃与金铃组成既有原创徽章，是卡通手作玩趣，不对应任何真实纸艺品牌、设计师、商品、展览或第三方角色。以温柔奶油和纸为固定舞台，淡靛灰细折痕等笔尖轻抚，走过的折痕折成更粗的茜红纸线；若竹绿起点、琥珀当前纸角、浅桃待命纸角，深靛与烟蓝描边像被指尖抚平的折角；圆润纸笺控件与轻响手帖，陪你把整张纸一笔折成笺。纯益智娱乐，不提供真实手工艺认证、教学课程、商业或安全承诺，不作现实政治、医疗、法律、财务承诺；无第三方IP、真钱投注抽奖或赌博。走线、撤销、通关与判定保持标准。",
};

export class OneLineStyle {
  static readonly DINER: string = 'diner';
  static readonly CYBER: string = 'cyber';
  static readonly TIDE: string = 'tide';
  static readonly MAID: string = 'maid';
  static readonly JIANGHU: string = 'jianghu';
  static readonly BUZZ: string = 'buzz';
  static readonly NONSENSE: string = 'nonsense';
  static readonly JUNGLE: string = 'jungle';
  static readonly CHIBI: string = 'chibi';
  static readonly ORIGAMI: string = 'origami';
  static readonly IDS: string[] = ['standard', 'diner', 'cyber', 'tide', 'maid', 'jianghu', 'buzz', 'nonsense', 'jungle', 'chibi', 'origami'];

  /** 风格包文案表入口：非标准diner返回DINER；standard不使用模板（原版界面）。 */
  static table(pack: string): Record<string, string> {
    if (pack === 'diner') { return DINER; }
    if (pack === 'cyber') { return CYBER; }
    if (pack === 'tide') { return TIDE; }
    if (pack === 'maid') { return MAID; }
    if (pack === 'jianghu') { return JIANGHU; }
    if (pack === 'buzz') { return BUZZ; }
    if (pack === 'nonsense') { return NONSENSE; }
    if (pack === 'jungle') { return JUNGLE; }
    if (pack === 'chibi') { return CHIBI; }
    if (pack === 'origami') { return ORIGAMI; }
    return {};
  }

  /** 当前风格下某展示字段的本地化模板（仅diner有专属表；调用方只在isDiner时取用）。 */
  static tpl(pack: string, field: string): string {
    if (pack === 'diner') {
      const v: string = DINER[field];
      if (v !== undefined && v.length > 0) { return TG(v); }
    }
    if (pack === 'cyber') {
      const c: string = CYBER[field];
      if (c !== undefined && c.length > 0) { return TG(c); }
    }
    if (pack === 'tide') {
      const t: string = TIDE[field];
      if (t !== undefined && t.length > 0) { return TG(t); }
    }
    if (pack === 'maid') {
      const m: string = MAID[field];
      if (m !== undefined && m.length > 0) { return TG(m); }
    }
    if (pack === 'jianghu') {
      const j: string = JIANGHU[field];
      if (j !== undefined && j.length > 0) { return TG(j); }
    }
    if (pack === 'buzz') {
      const z: string = BUZZ[field];
      if (z !== undefined && z.length > 0) { return TG(z); }
    }
    if (pack === 'nonsense') {
      const n: string = NONSENSE[field];
      if (n !== undefined && n.length > 0) { return TG(n); }
    }
    if (pack === 'jungle') {
      const j: string = JUNGLE[field];
      if (j !== undefined && j.length > 0) { return TG(j); }
    }
    if (pack === 'chibi') {
      const c: string = CHIBI[field];
      if (c !== undefined && c.length > 0) { return TG(c); }
    }
    if (pack === 'origami') {
      const o: string = ORIGAMI[field];
      if (o !== undefined && o.length > 0) { return TG(o); }
    }
    return '';
  }

  /** picker 风格说明：diner走本宿主专属拉花desc；standard沿用共享标准说明。 */
  static packDesc(pack: string): string {
    if (pack === 'diner') { return TG(DINER['desc']); }
    if (pack === 'cyber') { return TG(CYBER['desc']); }
    if (pack === 'tide') { return TG(TIDE['desc']); }
    if (pack === 'maid') { return TG(MAID['desc']); }
    if (pack === 'jianghu') { return TG(JIANGHU['desc']); }
    if (pack === 'buzz') { return TG(BUZZ['desc']); }
    if (pack === 'nonsense') { return TG(NONSENSE['desc']); }
    if (pack === 'jungle') { return TG(JUNGLE['desc']); }
    if (pack === 'chibi') { return TG(CHIBI['desc']); }
    if (pack === 'origami') { return TG(ORIGAMI['desc']); }
    return BaghStyle.packDesc(pack);
  }

  static pickerTitle(): string { return BaghStyle.pickerTitle(); }
  static pickerDesc(): string { return BaghStyle.pickerDesc(); }
  static packName(pack: string): string { return BaghStyle.packName(pack); }
}
