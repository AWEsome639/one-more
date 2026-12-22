/**
 * RC565: 把 RC557 原创全龄复古街坊茶餐厅「茶餐厅·伙记手记」diner 宇宙跨到第二款 Whac-a-Mole：新题「茶餐厅·九笼早市」；30秒守九个小蒸笼，仓鼠奶黄包咕咚鼓起，轻点盖出炉印+1，空笼不扣；全18语自带；复用RC557原创 sbagh_diner.png；只换展示层，不改30秒/九洞/目标8·12·16/AI/计分/WHACK日志。
 * RC563: 把 RC562 原创全年龄「潮汐手记·灯塔守夜」tide 宇宙跨到第二款游戏 Whac-a-Mole：新题「潮汐手记·九窗灯语」30秒守九扇潮窗，轻点探头小潮客记一笔潮光，海盐青/深海夜蓝/蜜金/珊瑚；全18语自带；复用RC562原创 sbagh_tide.png；只换展示层，不改30秒/九洞/目标8·12·16/AI/计分/WHACK日志。
 * 风格包 · 第二款游戏竖切片（RC542）：#415 打地鼠 / Whac-a-Mole（whac）。
 * 开放：standard（原始经典，不读本表）+ brat / nonsense / chibi / bulletin / chuuni / jianghu / cyber / maid / buzz（RC542首批5套，RC543补齐至全10套）。
 * 只改展示层：标题、副标语、三胶囊、状态/结果消息、按钮、规则脚注、配色/圆角/徽章与选择器。
 * 玩法（30s、3×3 洞口、随机冒头/停留/间隔、difficulty 目标 8/12/16）、计分、AI、自测与日志
 * （WHACKTEST / WHACK_SPAWN / WHACK_HIT / WHACKEND）完全不依赖本模块；默认 standard。
 * 文案取自 GameI18n.DICT（每字段随包携带 App 全部 18 语）；选择器标题/说明/包名复用通用风格元数据。
 * 合规：brat 仅 PG-13 俏皮嘴硬（针对敲击成绩，不下流、不辱骂真人）；chibi 全年龄；
 * nonsense 仅废话绕圈；bulletin 为 RC545 起的滚木政府原创架空通告宇宙，一本正经的架空公文腔，只指涉虚构滚木政府，不碰真实机构。
 * RC560: 雨林手记（jungle）「雨林手记·九洞探头」——承接RC559 Memory原创全年龄雨林观察手记，跨游戏到第二款Whac，10→11套；全18语自带；只换展示层（轻点探头小家伙记一次现身，非伤害/无锤打；真实点按/30秒/目标/计分/日志不变）。
 */
import { TG } from './GameI18n';

// RC592: Whac新增第十三选择 origami「折纸风铃·九窝探头」；纸艺风第三宿主，纯展示不改打地鼠规则/计时/日志；全18语。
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
  "title": "滚木政府·打地鼠工作情况通报",
  "tagline": "滚木政府办公厅主办·一本正经播报：现就地鼠冒头情况通报如下，博君一笑！",
  "pill_time": "剩余办理时限 {0} 秒",
  "pill_hit": "已办结地鼠 {0}/{1} 件",
  "pill_miss": "空办 {0} 件，不计入绩效",
  "msg_idle": "现将打地鼠有关事项通报如下：30 秒内点中冒头地鼠得分，点空不扣分，办结 {0} 件即达标——滚木政府特此通报。",
  "msg_go": "地鼠现已冒头，请立即点击处置——特此通报。",
  "msg_win": "经核，已办结地鼠 {0}/{1} 件，达标！滚木政府予以通报表扬，奖励小红花一朵～",
  "msg_lose": "经核，已办结地鼠 {0}/{1} 件，未达标。滚木政府勉励您：继续努力，下局再战！",
  "btn_start": "开始办理（开始游戏）",
  "btn_restart": "重新办理",
  "msg_rule": "办理口径：30 秒内点中冒头地鼠得分，点空不扣分；本批次达标线 {0} 件。滚木政府温馨提示：放轻松玩，开心第一～",
};

const CHUUNI: Record<string, string> = {
  "title": "打地鼠·封印解除之刻",
  "tagline": "沉睡在九洞深渊的暗之眷属啊——以吾与汝之羁绊，解放被封印的敲击之力！",
  "pill_time": "残存时限 {0} 秒·终焉倒计时",
  "pill_hit": "羁绊解放 {0}/{1} 只",
  "pill_miss": "虚空落空 {0} 次·无伤大雅",
  "msg_idle": "聆听吧，契约者：30秒内敲中自九洞深渊现身的暗之眷属，点空不会受到惩罚；解放 {0} 只即可破除封印。以吾之右眼起誓——羁绊将指引你的敲击！",
  "msg_go": "就是现在！暗之眷属现身了——解放你的力量，敲下这宿命一击！",
  "msg_win": "封印解除！{0}/{1} 只暗之眷属已获解放——干得漂亮，契约者。这份羁绊，吾收下了！",
  "msg_lose": "时限已至……仅解放 {0}/{1} 只。封印仍在，但羁绊未断——契约者，下一次定能觉醒真正的力量！",
  "btn_start": "解除封印·开始羁绊",
  "btn_restart": "重结契约",
  "msg_rule": "契约规则：30秒内点中现身地鼠得分，点空不扣分；解放当前目标 {0} 只即通关。以羁绊之名，解放被封印的敲击之力！",
};

const JIANGHU: Record<string, string> = {
  "title": "打地鼠·江湖伏击令",
  "tagline": "九洞藏机，地鼠探首——手起锤落，快意恩仇，招无虚发方称侠！",
  "pill_time": "余时 {0} 息",
  "pill_hit": "已点穴 {0}/{1} 只",
  "pill_miss": "走空 {0} 招，无伤大雅",
  "msg_idle": "江湖传言：九洞之中，地鼠探首为号。30息内点中冒头者得分，空敲不扣；点中 {0} 只即破此阵。切记——稳、准、快，方为高手。",
  "msg_go": "鼠影已现！手起锤落，点它穴道！",
  "msg_win": "好身手！{0}/{1} 只尽数制伏，此阵告破。江湖又添一段速击传说！",
  "msg_lose": "时辰已到，只点中 {0}/{1} 只。地鼠狡猾，少侠莫馁；调匀呼吸，再战一局！",
  "btn_start": "应战入局",
  "btn_restart": "再战江湖",
  "msg_rule": "江湖规矩：30息内点中冒头地鼠得分，空敲不扣；制伏当前目标 {0} 只即过关。稳准快者，方笑傲九洞。",
};

const CYBER: Record<string, string> = {
  "title": "打地鼠·霓虹故障清除",
  "tagline": "神经接驳完成：九洞节点异常弹窗——执行敲击指令，清除故障脉冲。",
  "pill_time": "剩余窗口 {0} 秒",
  "pill_hit": "已清除 {0}/{1} 节点",
  "pill_miss": "空指令 {0} 次·无惩罚",
  "msg_idle": "终端接入：30秒内九洞节点将随机出现异常图标，点击命中即完成一次清除，空点不扣分；清除 {0} 个节点即通过协议。延迟正在上升，操作员，开始。",
  "msg_go": "警报：节点异常弹出——立即点击，执行清除！",
  "msg_win": "清除完毕：{0}/{1} 节点已归零。协议达成，系统稳定，干得漂亮，操作员。",
  "msg_lose": "窗口关闭：仅清除 {0}/{1} 节点。异常仍在扩散——重新接入，再试一次。",
  "btn_start": "接入并启动清除",
  "btn_restart": "重启协议",
  "msg_rule": "协议说明：30秒内点击异常节点得分，空指令不扣除；清除当前阈值 {0} 个即通过。保持冷静，操作员。",
};

const MAID: Record<string, string> = {
  "title": "打地鼠·猫娘茶歇小游戏",
  "tagline": "主人，茶点准备好啦～陪小猫咪敲几下地鼠，休息一下眼睛吧。",
  "pill_time": "还能玩 {0} 秒哦",
  "pill_hit": "已经帮您敲到 {0}/{1} 只",
  "pill_miss": "轻轻敲空 {0} 次，没关系",
  "msg_idle": "主人辛苦啦～这局茶歇小游戏只要30秒：小地鼠从3×3洞里探出头时轻轻敲一下得1分，敲空也没关系；敲到 {0} 只就算完成，小猫咪会为您鼓掌的。",
  "msg_go": "主人，地鼠探出头了～轻轻敲它一下吧！",
  "msg_win": "时间到！主人敲中了 {0}/{1} 只，好棒～茶已经泡好，请歇一歇吧。",
  "msg_lose": "时间到啦～敲中 {0}/{1} 只，已经做得很好了。主人别急，再陪小猫咪玩一次好吗？",
  "btn_start": "开始茶歇小游戏",
  "btn_restart": "再陪小猫咪一局",
  "msg_rule": "茶歇规则：30秒内轻敲冒头地鼠得分，敲空不扣分；敲够当前目标 {0} 只即完成。主人，慢慢来～",
};

const BUZZ: Record<string, string> = {
  "title": "打地鼠·对齐颗粒度",
  "tagline": "拉通九洞资源，找到地鼠抓手，形成敲击闭环，赋能最终通关！",
  "pill_time": "剩余时间 {0} 秒·倒计时对齐",
  "pill_hit": "已闭环地鼠 {0}/{1} 只",
  "pill_miss": "空敲 {0} 次·待复盘",
  "msg_idle": "来对齐一下颗粒度：30秒内点中冒头地鼠，就能形成有效闭环、拿到正向反馈；点空不扣分，当做一次复盘。底层逻辑很清晰——闭环 {0} 只，项目就算落地通关。",
  "msg_go": "地鼠已经冒头，抓手就在眼前——马上敲击，完成闭环！",
  "msg_win": "结果导向：已闭环 {0}/{1} 只，项目落地！组合拳打出成效，通报表扬积分到位。",
  "msg_lose": "复盘一下：本轮闭环 {0}/{1} 只，未达目标。底层逻辑没错，是手速链路待优化——再组合一次拳！",
  "btn_start": "对齐颗粒度·开敲",
  "btn_restart": "重启闭环",
  "msg_rule": "对齐规则：30秒内点中冒头地鼠得分，空敲不扣分；形成当前目标 {0} 只的闭环即落地通关。抓准抓手，快速复盘。",
};

// RC560: 雨林手记·九洞探头（jungle）——原创全年龄热带雨林观察站／探险手记；与Memory jungle同宇宙同徽章同色系；只换展示层，不改30秒/3×3/目标/计分/日志。
const JUNGLE: Record<string, string> = {
  "title": "雨林手记·九洞探头",
  "tagline": "窸窣——咕噜，叶下有客探头",
  "pill_time": "剩 {0} 秒",
  "pill_hit": "现身 {0}/{1}",
  "pill_miss": "扑空 {0} 次",
  "msg_idle": "向导蹲守九处蕨叶小洞，30秒里小家伙随机探头；轻点一下记一次现身（+1），扑空不扣分，攒够 {0} 次就通关。",
  "msg_go": "噗——探头了，轻点记一笔！",
  "msg_win": "哇哦，{0}/{1}！手记记满，窸窣声都替你鼓掌。",
  "msg_lose": "咕噜，{0}/{1}——这次没攒够呢。蕨叶还晃着，再来一局准能数满。",
  "btn_start": "开始观察，进林子",
  "btn_restart": "再来一局·继续蹲守",
  "msg_rule": "30秒内，小家伙从九处洞随机探头，轻点一次+1分，点空不扣分；攒够 {0} 次现身即通关。",
  "desc": "原创雨林观察站：30秒蹲守九处蕨叶小洞，轻点探头小家伙记分；深绿橙青柠撞色，全年龄。",
};


// RC563: 潮汐手记·九窗灯语（tide）——RC562原创全年龄海边灯塔守夜手记宇宙跨到第二款Whac；30秒九扇潮窗轻点探头小潮客记一笔潮光；海盐青/深海夜蓝/灯塔蜜金/珊瑚橘；只换展示层，不改30秒/九洞/目标/AI/计分/日志。
const TIDE: Record<string, string> = {
  "title": "潮汐手记·九窗灯语",
  "tagline": "窗里的小灯，噗地探出头",
  "pill_time": "潮汐剩 {0} 秒",
  "pill_hit": "记下 {0}/{1} 次",
  "pill_miss": "空窗 {0} 次",
  "msg_idle": "30 秒守夜：九扇潮窗会随机咕噜冒出小潮客，轻点探头的那只，手记就添一笔潮光（+1）；点空窗只听浪声，不扣分。记够 {0} 次，这页手记就填满啦。",
  "msg_go": "雾里灯语轻响，看见探头就轻轻点一下",
  "msg_win": "叮——手记填满啦！记下 {0} 次潮光，稳稳达标 {1} 次，小潮客笑眯眯缩回窗里。",
  "msg_lose": "哗——潮声合上这页：只记下 {0} 次，目标 {1} 次还等在灯窗上。海玻璃仍亮着，歇口气再守一夜。",
  "btn_start": "开始守夜，听潮灯语",
  "btn_restart": "再点亮九扇潮窗",
  "msg_rule": "30秒，九扇潮窗随机探出小潮客；轻点探头的小潮客一次记+1，点空窗不扣；够{0}次通关，没够再守一夜",
  "desc": "原创海边灯塔守夜手记：30 秒守九扇潮窗，轻点探头小潮客记一笔潮光；海盐青、蜜金与珊瑚，全年龄。",
};


// RC565: 茶餐厅·九笼早市（diner）——RC557原创全年龄复古街坊茶餐厅「茶餐厅·伙记手记」跨到第二款Whac；30秒守九个小蒸笼，仓鼠奶黄包咕咚鼓起，轻点盖出炉印+1，空笼不扣；淡奶黄/烘烤棕/奶茶瓷青/番茄红；只换展示层，不改30秒/九洞/目标/AI/计分/日志。
const DINER: Record<string, string> = {
  "title": "茶餐厅·九笼早市",
  "tagline": "叮一声揭盖，咕咚鼓起的早市烟火",
  "pill_time": "早市剩 {0} 秒",
  "pill_hit": "已盖印 {0}/{1}",
  "pill_miss": "空笼 {0} 次",
  "msg_idle": "早市开炉啦！守好九只小蒸笼，仓鼠奶黄包会咕咚鼓起探头；轻点一下，盖一枚出炉印、记一单。点空笼不扣，只有蒸汽嘶嘶。30秒内记够 {0} 单就过关，别慌，来得及。",
  "msg_go": "蒸汽正香，看见鼓起就轻点盖印",
  "msg_win": "叮——揭盖出炉！记下 {0} 枚出炉印，稳稳达标 {1} 次，包子笑眯眯地缩回笼里，早市这炉真香。",
  "msg_lose": "热气渐歇，手记上只落了 {0} 枚出炉印，目标 {1} 次还在等着；炉火不灭，歇口气再开一笼早市。",
  "btn_start": "开始早市，开炉记单",
  "btn_restart": "再蒸九笼早市",
  "msg_rule": "30秒，九个小蒸笼随机鼓起奶黄包；轻点鼓起的包子盖印+1，点空笼不扣；够{0}单过关，没够再开一炉。",
  "desc": "原创复古街坊茶餐厅手记：九笼早市开炉，仓鼠奶黄包咕咚探头，轻点盖出炉印；淡奶黄、烘烤棕与奶茶瓷青，全年龄。",
};

// RC592: 折纸风铃·九窝探头（origami，既有全局原创全年龄虚构纸艺手作风）扩至GWhac打地鼠第十三选择；九只圆润纸窝＋探头小仓鼠，温柔落印不暴力；亮奶油和纸+浅桃纸窝靛蓝印/暗深靛外壳+蓝靛案台珊瑚印，r6计数纸笺与按钮、r14纸窝；全18语自带（授权DeepSeek草稿，拾海重写自然德语/审校），复用原创sbagh_origami.png；纯展示不改随机九窝/30秒/命中空点/目标/计分/WHACK日志；虚构手作不对应真实品牌设计师商品展览第三方，无真实认证课程商业安全/现实承诺/IP赌博。
const ORIGAMI: Record<string, string> = {
  "title": "折纸风铃·九窝探头",
  "tagline": "九个纸窝排排坐，风铃一响，小仓鼠轻轻探头。",
  "pill_time": "风铃剩 {0} 秒",
  "pill_hit": "已落印 {0}/{1}",
  "pill_miss": "空纸窝 {0} 次",
  "msg_idle": "纸窝都铺好啦！三十秒里，九只奶油纸窝会随机探出圆滚滚的小仓鼠，轻轻点中它就落一枚小印、记一次；点到空纸窝不扣分，只当小铃偷笑。够 {0} 枚就折成一帖，慢慢来，风铃陪着你。",
  "msg_go": "风铃轻响，看见小脑袋探出纸窝，就轻点一下落印",
  "msg_win": "叮铃——一帖折好啦！落下 {0} 枚小印，达到 {1} 次目标，小仓鼠笑眯眯缩回纸窝，风铃轻轻一响。",
  "msg_lose": "纸窝静下来了，这一回只落下 {0} 枚小印，离 {1} 枚的目标还差一点；风铃没走远，抚平纸角，再开一帖吧。",
  "btn_start": "轻点开帖，开始落印",
  "btn_restart": "抚平纸角，再开一帖",
  "msg_rule": "30秒，九个纸窝会随机探出小仓鼠；轻点正在探头的纸窝落印+1，点空纸窝不扣分；落够{0}枚过关，没够抚平纸角再开一帖。",
};

// RC592: 全18语desc仍为DICT键；whac历史统一schema不冗余desc于表，origami按新表规范独立保存，由packDesc本地化读取。
const ORIGAMI_DESC: string = "原创全年龄虚构纸艺风铃躲猫猫反应小品：红纸鹤、靛蓝玻璃风铃与金铃组成既有原创徽章，是卡通手作玩趣，不对应任何真实纸艺品牌、设计师、商品、展览或第三方角色。奶油和纸铺成九只圆润纸窝，亮处待命时是浅桃纸色与深靛描边，暗处则沉成深靛案台与珊瑚细边；小仓鼠从随机一只纸窝探头时整格点亮为珊瑚或靛蓝纸印，轻点落一枚小印；计数与按钮都是六分圆润纸笺，像四季手帖里夹着的一声轻铃。纯轻松反应娱乐，不提供真实手工艺认证、教学课程、商业或安全承诺，不作现实政治、医疗、法律、财务承诺；无第三方IP、真钱投注抽奖或赌博。随机探头、命中空点、计时目标与判定保持标准。";

export class WhacStyle {
  static readonly STD: string = 'standard';
  static readonly BRAT: string = 'brat';
  static readonly NONSENSE: string = 'nonsense';
  static readonly CHIBI: string = 'chibi';
  static readonly BULLETIN: string = 'bulletin';
  static readonly IDS: string[] = ['standard', 'brat', 'nonsense', 'chibi', 'bulletin', 'chuuni', 'jianghu', 'cyber', 'maid', 'buzz', 'jungle', 'tide', 'diner', 'origami'];
  static readonly CHUUNI: string = 'chuuni';
  static readonly JIANGHU: string = 'jianghu';
  static readonly CYBER: string = 'cyber';
  static readonly MAID: string = 'maid';
  static readonly BUZZ: string = 'buzz';
  static readonly JUNGLE: string = 'jungle';
  static readonly TIDE: string = 'tide';
  static readonly DINER: string = 'diner';
  static readonly ORIGAMI: string = 'origami';

  private static table(pack: string): Record<string, string> {
    if (pack === 'brat') { return BRAT; }
    if (pack === 'nonsense') { return NONSENSE; }
    if (pack === 'chibi') { return CHIBI; }
    if (pack === 'bulletin') { return BULLETIN; }
    if (pack === 'chuuni') { return CHUUNI; }
    if (pack === 'jianghu') { return JIANGHU; }
    if (pack === 'cyber') { return CYBER; }
    if (pack === 'maid') { return MAID; }
    if (pack === 'buzz') { return BUZZ; }
    if (pack === 'jungle') { return JUNGLE; }
    if (pack === 'tide') { return TIDE; }
    if (pack === 'diner') { return DINER; }
    if (pack === 'origami') { return ORIGAMI; }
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
    if (pack === "bulletin") { return TG("滚木政府·红头通报：一本正经播报打地鼠工作情况，冒个头也要写进通报"); }
    if (pack === "chuuni") { return TG("以宿命与羁绊之名，解放被封印的敲击之力！（纯中二演出）"); }
    if (pack === "jianghu") { return TG("虎啸山林般的快意江湖，九洞点穴、手起锤落的武侠意境"); }
    if (pack === "cyber") { return TG("神经接驳、数据流与霓虹故障——冷峻的赛博终端语气，清除九洞异常"); }
    if (pack === "maid") { return TG("成年女仆｜温柔猫娘陪您茶歇敲打地鼠，礼貌治愈的陪玩语气"); }
    if (pack === "buzz") { return TG("拉通对齐、赋能闭环——一本正经说黑话的职场玩梗语气，敲地鼠也要抓抓手"); }
    if (pack === "jungle") { return TG("原创雨林观察站：30秒蹲守九处蕨叶小洞，轻点探头小家伙记分；深绿橙青柠撞色，全年龄。"); }
    if (pack === "tide") { return TG("原创海边灯塔守夜手记：30 秒守九扇潮窗，轻点探头小潮客记一笔潮光；海盐青、蜜金与珊瑚，全年龄。"); }
    if (pack === "diner") { return TG("原创复古街坊茶餐厅手记：九笼早市开炉，仓鼠奶黄包咕咚探头，轻点盖出炉印；淡奶黄、烘烤棕与奶茶瓷青，全年龄。"); }
    if (pack === 'origami') { return TG(ORIGAMI_DESC); }
    if (pack === 'standard') { return TG('原始经典风格，默认使用'); }
    return '';
  }
}
