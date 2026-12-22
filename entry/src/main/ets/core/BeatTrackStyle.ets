/**
 * RC571: GBeatTrack第五包 cyber（既有全局赛博·霓虹协议），节奏专属新题「霓虹协议·四轨脉冲」；standard+tide+diner+chuuni+cyber；全18语，复用sbagh_cyber.png；仅展示不改判定/计分/缓存护盾/BEAT日志。
 * RC570: GBeatTrack新增第四包 chuuni（既有全局「中二·羁绊解放」，专属节奏题「星海四重奏」）；standard+tide+diner+chuuni；全18语；复用sbagh_chuuni.png，仅展示不改判定/计分/生命/BEAT日志。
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

// RC570: 中二·羁绊解放（chuuni，既有全局原创风格）扩展到GBeatTrack；节奏专属新题「星海四重奏」：四星辉化光之音符沿星轨坠落，觉醒的星海指挥以羁绊为拍叩响绯红/苍蓝/翡翠/紫晶四色星键；三枚星之护盾、失败不灭羁绊；全18语；复用原创sbagh_chuuni.png；纯展示层。
const CHUUNI: Record<string, string> = {
  "title": "星海四重奏",
  "tagline": "四道星辉坠落，以羁绊为拍，唤醒沉睡的星海！",
  "score_text": "星海共鸣 {0}",
  "lives_text": "星之护盾 {0} 枚",
  "msg_ready": "星海沉眠，命运的节拍正在苏醒…",
  "msg_go": "四重星辉降临！以羁绊为拍，叩响命运的四道弦！",
  "msg_perfect": "完美共鸣！星海为之震颤 · {0} 连奏",
  "msg_good": "节拍接续！羁绊之光未灭 · {0} 连奏",
  "msg_win": "四重星辉尽归于此！余下的星之护盾化作羁绊的祝福！",
  "msg_lose": "星之护盾碎裂……但羁绊未断，约好在下一轮星海再战！",
  "rule": "当光之音符坠入星辉判定线，以羁绊之名轻触同色星键！漏接会碎一枚星之护盾；三枚星盾尽碎，试炼暂歇。接住整段星海四重奏，便能解放沉睡的星辉！",
  "desc": "原创全龄中二幻想节奏演出：四重星辉化作光之音符沿星轨坠落，星海指挥以羁绊为拍叩响四色星键。绯红星焰、苍蓝星辉、翡翠星芒与紫晶星轨，热血又纯真，全年龄。",
};

// RC571: 赛博·霓虹协议（cyber，既有全局原创赛博终端风格）扩到GBeatTrack第五包；节奏专属新题「霓虹协议·四轨脉冲」：四霓虹数据流沿冷光通道坠落，操作员在青蓝扫描线亮起时敲同色端口握手；三层缓存护盾；全18语（豆包草稿+拾海精简）；复用原创sbagh_cyber.png；纯展示层。
const CYBER: Record<string, string> = {
  "title": "霓虹协议·四轨脉冲",
  "tagline": "四条数据流坠落，锁定扫描线，敲下同频端口",
  "score_text": "链路同步率 {0}",
  "lives_text": "缓存护盾 {0} 层",
  "msg_ready": "终端待机，扫描线正在校准…",
  "msg_go": "数据流接入！锁定扫描线，敲下同频端口",
  "msg_perfect": "校验通过 · 零误差 · {0} 连续链路",
  "msg_good": "封包稳定 · 脉冲同步 · {0} 连续链路",
  "msg_win": "协议完成！剩余缓存转为超频奖励",
  "msg_lose": "缓存护盾耗尽，协议暂时挂起",
  "rule": "当霓虹数据包落到扫描线时，轻触同色端口完成握手；漏接会耗尽一层缓存护盾，三层尽失协议挂起；接完全部数据包即可完成传输。",
  "desc": "原创全龄赛博终端节奏小品：四条霓虹数据流沿冷光通道坠落，操作员在扫描线亮起时敲下四色端口完成握手。青蓝扫描线，荧光粉、酸性绿、琥珀黄与电光紫四种端口，冷静、迅捷、全年龄。",
};

// RC574: 雨林手记·四叶雨鼓（jungle，既有全局原创全龄热带雨林观察手记）扩至GBeatTrack第六选择；四色雨珠沿露水藤轨滑向金色判音线，跟林间节拍敲四叶雨鼓接雨音；三盏萤火为生命；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_jungle.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
const JUNGLE: Record<string, string> = {
  "title": "雨林手记·四叶雨鼓",
  "tagline": "四滴雨珠落下，跟着林间节拍敲响四叶雨鼓",
  "score_text": "雨律得分 {0}",
  "lives_text": "萤火 {0} 盏",
  "msg_ready": "雨云低垂，四叶雨鼓静静等雨…",
  "msg_go": "雨滴落下来啦！跟着节拍敲响同色叶鼓",
  "msg_perfect": "雨音清亮 · {0} 连拍",
  "msg_good": "露珠接稳 · {0} 连拍",
  "msg_win": "雨林亮起来啦！余下的萤火化作晨光加赏",
  "msg_lose": "萤火暗下去了，雨林先歇一歇",
  "rule": "雨滴落到金色判音线时，轻点同色叶鼓接住它；漏接会暗一盏萤火，三盏全暗就停下歇息；接完全部雨滴便通关。",
  "desc": "原创全龄雨林观察手记：四色雨珠沿露水藤轨滑落，小小守林人跟着林间节拍轻敲四叶雨鼓接住雨音；深苔绿、奶黄晨光、橙红、青柠与木瓜橙，热闹又温柔，全年龄。",
};

// RC577: 古风江湖·四音落墨（jianghu，既有全局原创全龄古风江湖）扩至GBeatTrack第七选项；松烟琴亭、四色灵墨沿玉弦落向描金判音线，轻叩朱砂/青玉/石青/紫藤玉磬接音；三盏心灯生命；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_jianghu.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
const JIANGHU: Record<string, string> = {
  "title": "古风江湖·四音落墨",
  "tagline": "四色灵墨落弦，随松风轻叩同色玉磬",
  "score_text": "清音 {0}",
  "lives_text": "心灯 {0} 盏",
  "msg_ready": "松烟静落，四枚玉磬候在弦边…",
  "msg_go": "墨滴落下来啦！跟着松风轻叩同色玉磬",
  "msg_perfect": "墨音清越 · {0} 连拍",
  "msg_good": "玉磬接稳 · {0} 连拍",
  "msg_win": "四弦墨韵全收！余下的心灯化作松间晨光",
  "msg_lose": "心灯渐暗，山亭且歇一场松风",
  "rule": "四色墨滴落到描金判音线时，轻点同色玉磬接住它；漏接会暗一盏心灯，三盏全暗就暂歇；接完全部墨滴便通关。",
  "desc": "原创全龄古风江湖琴亭小札：松烟墨夜，四色灵墨沿青玉丝弦落下，小乐师循松风轻叩朱砂、青玉、石青、紫藤四枚玉磬接音；杏纸暖光、金线描格、朱红与青釉，清雅灵动，全年龄。",
};

// RC579: 猫娘女仆·四拍茶铃（maid，既有全局原创全龄猫娘女仆风）扩至GBeatTrack第八选项；全龄午茶会四色糖露沿糖丝落向香草奶油判线，轻点草莓/抹茶/弹珠汽水/薰衣草奶铃杯接甜拍；三枚猫爪糖生命；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_maid.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
const MAID: Record<string, string> = {
  "title": "猫娘女仆·四拍茶铃",
  "tagline": "四色糖露落弦，跟着茶铃轻敲奶泡节拍",
  "score_text": "甜拍 {0}",
  "lives_text": "猫爪 {0} 枚",
  "msg_ready": "午茶摆好啦，四只奶铃杯轻轻等着…",
  "msg_go": "糖露滴下来啦！跟着茶铃叮当敲同色杯",
  "msg_perfect": "奶铃清脆 · {0} 连拍",
  "msg_good": "茶露接稳 · {0} 连拍",
  "msg_win": "午茶会圆满啦！余下猫爪糖化作奶油奖赏",
  "msg_lose": "茶铃停下来啦，先给奶铃杯续点茶",
  "rule": "四色糖露落到香草判线时，轻点同色奶铃杯接住它；漏接会少一枚猫爪糖，三枚都不见就歇一歇；接完全部糖露便通关。",
  "desc": "原创全龄猫娘女仆午茶会手记：莓果可可夜，四色糖露沿亮晶晶的糖丝落下，猫耳女仆轻摇四只奶铃杯，接住草莓、抹茶、弹珠汽水与薰衣草色的甜拍；粉奶霜、抹茶青柠、香草奶油与糖果柔光，软萌温暖，全年龄。",
};

// RC580: 废话文学·四拍如约而至（nonsense，既有全局原创全龄无厘头废话文学风）扩至GBeatTrack第九选项；轻松自嘲同义反复，规则正文仍清晰；冷调靛蓝稿纸/暗夜校、四色低饱和粉彩音符；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_nonsense.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
const NONSENSE: Record<string, string> = {
  "title": "废话文学·四拍如约而至",
  "tagline": "每一下敲击，都是即将响起的那一下",
  "score_text": "废话得分 {0}",
  "lives_text": "机会 {0}",
  "msg_ready": "音乐还没响的时候，它确实还没响…",
  "msg_go": "音符正在落下，该敲的时候就要敲",
  "msg_perfect": "接住一拍，就是接住一拍 · {0} 连拍",
  "msg_good": "接得不错，也就是接得不错 · {0} 连拍",
  "msg_win": "四拍全响啦，剩下的机会也就成了加分机会",
  "msg_lose": "没接住的拍子，就是没有接住的拍子",
  "rule": "四色音符落到判音线时，轻点同色按键接住它；漏接会少一次机会，三次用完就暂歇；接完全部音符便通关。",
  "desc": "原创全龄废话文学小札：把每一次落拍说成“如约而至”，把每一次接住说成“确实接住”，只是轻松自嘲的文字游戏。靛蓝夜校稿纸、雾紫灰印刷、珊瑚粉、蜂蜜黄、薄荷绿与长春花蓝四色音符，安静诙谐，全年龄。",
};

// RC584: 雌小鬼·杂鱼节拍（brat，既有全局原创PG-13成年轻松斗嘴风）扩至GBeatTrack第十选项；黑樱桃苏打/草莓牛奶、树莓玫瑰与四色霓虹糖果轨；只做节奏技能傲娇嘴硬，无性化下流/真人辱骂，规则正文保持规范；全18语（授权DeepSeek草稿，拾海控长审校）；复用原创sbagh_brat.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
const BRAT: Record<string, string> = {
  "title": "雌小鬼·杂鱼节拍",
  "tagline": "就这点拍子？跟得上本小姐再说吧～",
  "score_text": "嘴硬得分 {0}",
  "lives_text": "耐心 {0}",
  "msg_ready": "哼哼，谱面摆好了，杂鱼敢跟吗？",
  "msg_go": "糖果音符落啦，杂鱼快跟上呀～",
  "msg_perfect": "哼，算你勉强跟上了 · {0} 连拍",
  "msg_good": "还行嘛，勉强给个及格 · {0} 连拍",
  "msg_win": "欸？真全接住了…哼，这次算你厉害！",
  "msg_lose": "哼，本小姐玩腻啦！歇会儿再来挑战～",
  "rule": "四色糖果音符落到奶油判音线时，轻点同色按键接住它；漏接会少一点耐心，三点耐心用尽就暂歇；接完全部音符便通关。",
  "desc": "原创PG-13轻松斗嘴节奏手记：一位成年、虚构、只爱逞强的小恶魔陪练，把四色糖果音符当作挑战书；她嘴上嫌你慢，手却把每一拍摆得清清楚楚。黑樱桃苏打夜、草莓牛奶纸、树莓玫瑰与霓虹糖果四轨；俏皮利落，只玩节拍斗嘴，不含露骨、性化或低俗内容，适合全年龄向轻松娱乐。",
};

// RC585: 整活通报·四拍到齐（bulletin，既有全局原创虚构戏仿油印通报风）扩至GBeatTrack第十一选项；明确「纯属整活·虚构公告」，不复刻真实机关公文；旧稿纸米黄/朱墨、四色档案印泥；全18语自带戏仿/虚构声明（授权DeepSeek草稿，拾海控长与合规审校）；复用原创sbagh_bulletin.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
const BULLETIN: Record<string, string> = {
  "title": "整活通报·四拍到齐",
  "tagline": "【纯属整活·虚构公告】四拍到线表扬通报",
  "score_text": "表扬分 {0}",
  "lives_text": "印章 {0}",
  "msg_ready": "【整活】通报稿已备，请就位！",
  "msg_go": "四色情况陆续上报，请及时盖章！",
  "msg_perfect": "情况属实，予以表扬 · {0} 连拍",
  "msg_good": "基本达标，准予备案 · {0} 连拍",
  "msg_win": "四拍到齐，通报表扬！剩余印章转嘉奖～",
  "msg_lose": "本次整活通报到此为止，整理好再来～",
  "rule": "四色音符落到判音线时，轻点同色按键盖章接住它；漏接会少一枚印章，三枚用完就结束本轮；接完全部音符即通关。",
  "desc": "原创虚构戏仿整活，纯属娱乐，不冒充任何真实机关、公文、人物或事件。用旧式油印小报的俏皮口吻播报四轨节奏进度：四色音符像四份按时送达的小报告，敲对按键就是盖上一枚认可章；朱红抬头、米黄稿纸、蓝黑油墨与四色档案印泥。所有“通报、表扬、盖章”均为游戏内的虚构玩梗，无真实机构或公文效力；规则与判定保持标准。",
};

// RC586: 像素街机·四键通关（pixel，既有全局原创全年龄霓虹像素街机）扩至GBeatTrack第十二选项；夜街机靛/薰衣草紫、电光紫与荧绿高光、方正r0键/r2屏/边2.0、四色像素光点；原创sbagh_pixel.png紫色像素小怪兽；全18语自带（授权DeepSeek草稿，拾海逐语审校并精练EN/DE）；虚拟游戏币仅三次游戏内机会，无真钱/抽奖/赌博/兑换/第三方IP；纯展示不改谱面/判定/计分/生命/BEAT日志。
const PIXEL: Record<string, string> = {
  "title": "像素街机·四键通关",
  "tagline": "投币开拍！四色像素，四键通关～",
  "score_text": "像素得分 {0}",
  "lives_text": "币数 {0}",
  "msg_ready": "READY? 投币开拍，四键就位！",
  "msg_go": "哔哔！光点落下，四键跟上！",
  "msg_perfect": "PERFECT! 完美合拍 · {0} 连拍",
  "msg_good": "GREAT! 节奏在线 · {0} 连拍",
  "msg_win": "STAGE CLEAR! 四键通关，漂亮！",
  "msg_lose": "GAME OVER…先歇口气，重新开机！",
  "rule": "四色像素音符落到判音线时，轻点同色按键接住它；漏接会少一枚游戏币，三枚用完本轮结束；接完全部音符即通关。",
  "desc": "原创全年龄复古像素街机屋主题：紫色像素小怪兽守着霓虹机台，四轨光点像街机谱面逐拍落下。电光紫与夜机厅靛黑、荧绿高光，方正糖键、四色像素光点；只借鉴复古街机与像素游戏的一般氛围，不使用任何真实游戏厅品牌、游艺机厂商、第三方游戏角色、标志、音效或画面。投币、币数、得分、通关都是机内虚构玩法，不涉及真钱购买、投币抽奖、赌博或兑换；只考节奏接拍，规则与判定标准。",
};

// RC587: 滚木钢铁厂·四拍开工（steel，既有全局原创全年龄虚构工业卡通风）扩至GBeatTrack第十三选项；深钢蓝/旧工单米色/警示橙与四色火花；原创sbagh_steel.png齿轮徽章；全18语自带（授权DeepSeek草稿，拾海逐语审校精练EN/DE）；产量/螺丝/开工/检修仅游戏内虚拟比喻，不指代真实钢厂企业工会品牌认证或安全标准，无真实作业指令危险示范安全承诺/真钱赌博/第三方IP；纯展示不改谱面判定计分生命日志。
const STEEL: Record<string, string> = {
  "title": "滚木钢铁厂·四拍开工",
  "tagline": "安全帽戴正，听钢轨打拍子！",
  "score_text": "产量 {0}",
  "lives_text": "螺丝 {0}",
  "msg_ready": "早班点名：四轨就位，开工！",
  "msg_go": "哐当！火花落下，跟准节奏！",
  "msg_perfect": "铛！严丝合缝 · {0} 连拍",
  "msg_good": "稳当！合格入仓 · {0} 连拍",
  "msg_win": "收工铃响！四轨全合格，漂亮！",
  "msg_lose": "停机检修…拧紧螺丝，再开一班！",
  "rule": "四色火花落到判音线时，轻点同色按键接住它；漏接会松掉一颗螺丝，三颗松完本轮暂停；接完全部音符即完成本班产量。",
  "desc": "原创全年龄虚构车间节奏小游戏：滚木钢铁厂是单纯的卡通玩梗设定，不对应也不代表任何真实钢厂、企业、工会、品牌、认证或安全生产标准。旧工单米色、深钢蓝面板、警示橙与四色火花（铁水橙、安全黄、淬火蓝、搪瓷紫），齿轮徽章配铆钉感方块。四轨接拍只是轻松音乐玩法，产量、螺丝、开工、检修都是机台里的虚拟比喻；不提供真实作业指令、危险示范、职业或安全承诺，也不含真钱投币、赌博或第三方IP。只考节奏时机，规则与判定标准。",
};

// RC588: 包豪斯·四拍构成（bauhaus，既有全局原创几何现代极简包）扩至GBeatTrack第十四选项；炭黑/钴蓝/明黄与象牙红print、固定暖米印刷纸屏＋象牙栏＋炭黑判线＋朱红赭橙钴蓝孔雀青四油墨块；原创sbagh_bauhaus.png几何徽章；全18语自带（授权DeepSeek草稿；拾海审校并精练EN/DE；desc完整披露一般视觉灵感、虚构不代表真实院校品牌艺术家具体作品、无真实世界承诺赌博第三方IP；纯展示不改谱面判定计分生命日志）。
const BAUHAUS: Record<string, string> = {
  "title": "包豪斯·四拍构成",
  "tagline": "删掉多余线条，四拍就是全部。",
  "score_text": "构成分 {0}",
  "lives_text": "色块 {0}",
  "msg_ready": "预备：点、线、面，就位。",
  "msg_go": "四色落下，开始构成！",
  "msg_perfect": "正好！形式追随节拍 · {0} 连拍",
  "msg_good": "简洁成立，恰到好处 · {0} 连拍",
  "msg_win": "构成完成！少即是多，漂亮！",
  "msg_lose": "留白重来…下一次构成更干净。",
  "rule": "四色方块落到判音线时，轻点同色按键接住它；漏接会少一个色块，三个用完本轮结束；接完全部音符即完成构成。",
  "desc": "原创全年龄几何极简节奏小品：只从二十世纪早期几何抽象、印刷构成与包豪斯运动的一般视觉语言汲取灵感，是虚构的游戏风格，不代表也不冒犯任何真实设计院校、公司、品牌、展览、建筑师或艺术家的具体作品。炭黑底上，朱红圆、明黄点、钴蓝块与象牙矩形组成原创徽章；节奏屏固定暖米色印刷纸，以反差鲜明的暖白象牙栏、炭黑判线与四块饱和油墨色（朱红、赭橙、钴蓝、孔雀青）玩纯时机接拍。界面语言是俏皮的设计宣言腔，只讨论形式与节奏，不涉及真实人物事件、政治、医疗、法律或财务承诺；无第三方IP、无真钱投注抽奖或赌博。规则与判定保持标准。",
};

// RC589: 晨星号·四拍航行（starship，既有全局原创虚构星航日志包）扩至GBeatTrack第十五选项；夜蓝深空/冰蓝仪表/晨星橙与导航青、柔和星轨金玫青紫、宽字距1.6与圆润舱钟；原创sbagh_starship.png小星舰；全18语自带（授权DeepSeek草稿，拾海审校精练EN/DE）；虚构卡通船不对应真实航天器任务机构公司天文台科研，纯节奏娱乐无真实飞行导航科研指令/政治医疗法律财务承诺/赌博/第三方科幻IP；纯展示不改玩法日志。
const STARSHIP: Record<string, string> = {
  "title": "晨星号·四拍航行",
  "tagline": "星图已展开，跟着四道光校准节拍。",
  "score_text": "星航读数 {0}",
  "lives_text": "星标 {0}",
  "msg_ready": "导航员就位，星图展开。",
  "msg_go": "四簇星轨掠过，校准每一拍！",
  "msg_perfect": "航线吻合，星光正好 · {0} 连拍",
  "msg_good": "读数稳定，继续前行 · {0} 连拍",
  "msg_win": "四轨贯通！星图已点亮，漂亮！",
  "msg_lose": "信号偏航…调息片刻，再启航。",
  "rule": "四色星轨光点落到判音线时，轻点同色按键接住它；漏接会少一颗星标，三颗用完本轮结束；接完全部音符即完成星图校准。",
  "desc": "原创全年龄虚构星航日志节奏小品：晨星号是纯卡通原创飞船设定，不代表任何真实航天器、任务、机构、公司、天文台或科研项目。原创橙色小星舰与青色轨道星点徽章，深空靛蓝夜屏、冰蓝仪表纸，金、玫、青、紫四色星轨光落向星光判线；圆润舱钟式按键与细字距导航日志语气。只做轻松明快的节奏校准娱乐，不提供真实飞行、天文导航或科学操作指令，也不作任何现实世界政治、医疗、法律或财务承诺；无第三方科幻角色、影视游戏IP、真钱投注抽奖或赌博。规则与判定保持标准。",
};

// RC590: 折纸风铃·四拍折笺（origami，既有全局原创全年龄虚构纸艺手作风）扩至GBeatTrack第十六选项；和纸奶油/靛蓝/coral与四季折纸色、固定暖米和纸屏＋深靛判线、圆润r6纸笺/r8屏/边1.8/tracking0.8；原创sbagh_origami.png红鹤蓝风铃；全18语自带（授权DeepSeek草稿，拾海审校精练EN/DE）；虚构手作不对应真实品牌设计师商品展览，纯节奏无真实认证课程商业安全承诺/现实政治医疗法律财务承诺/赌博/第三方IP；纯展示不改玩法日志。
const ORIGAMI: Record<string, string> = {
  "title": "折纸风铃·四拍折笺",
  "tagline": "轻轻一折，四拍就有了形状。",
  "score_text": "折痕 {0}",
  "lives_text": "纸笺 {0}",
  "msg_ready": "纸已铺平，风铃等你落指。",
  "msg_go": "四色纸片落下，风铃轻轻作响。",
  "msg_perfect": "叮铃！折痕正好 · {0} 连拍",
  "msg_good": "纸角服帖，风铃轻响 · {0} 连拍",
  "msg_win": "风铃叮铃作响！四拍折成一帖，真美！",
  "msg_lose": "纸折歪了…抚平折痕，再试一帖。",
  "rule": "四色纸片落到判音线时，轻点同色按键接住它；漏接会少一张纸笺，三张用完本轮结束；接完全部音符即折成整帖。",
  "desc": "原创全年龄虚构纸艺风铃节奏小品：红纸鹤、靛蓝玻璃风铃与金铃组成既有原创徽章，是卡通手作玩趣，不对应任何真实纸艺品牌、设计师、商品、展览或第三方角色。以温柔奶油和纸为固定节奏屏，两条更亮的和纸栏、深靛判线，茜红、琥珀、若竹绿、藤紫四色折纸随拍落下；六分圆润的纸笺按钮像被指尖抚平的折角，细字距手帖语气只谈轻折、纸角与风铃轻响。纯节奏娱乐，不提供真实手工艺认证、教学课程、商业或安全承诺，不作现实政治、医疗、法律、财务承诺；无第三方IP、真钱投注抽奖或赌博。规则与判定保持标准。",
};

export class BeatTrackStyle {
  static readonly TIDE: string = 'tide';
  static readonly DINER: string = 'diner';
  static readonly CHUUNI: string = 'chuuni';
  static readonly CYBER: string = 'cyber';
  static readonly JUNGLE: string = 'jungle';
  static readonly JIANGHU: string = 'jianghu';
  static readonly MAID: string = 'maid';
  static readonly NONSENSE: string = 'nonsense';
  static readonly BRAT: string = 'brat';
  static readonly BULLETIN: string = 'bulletin';
  static readonly PIXEL: string = 'pixel';
  static readonly STEEL: string = 'steel';
  static readonly BAUHAUS: string = 'bauhaus';
  static readonly STARSHIP: string = 'starship';
  static readonly ORIGAMI: string = 'origami';
  static readonly IDS: string[] = ['standard', 'tide', 'diner', 'chuuni', 'cyber', 'jungle', 'jianghu', 'maid', 'nonsense', 'brat', 'bulletin', 'pixel', 'steel', 'bauhaus', 'starship', 'origami'];

  /** 风格包文案表入口：非标准tide返回TIDE；standard保持原版。 */
  static table(pack: string): Record<string, string> {
    if (pack === 'tide') { return TIDE; }
    if (pack === 'diner') { return DINER; }
    if (pack === 'chuuni') { return CHUUNI; }
    if (pack === 'cyber') { return CYBER; }
    if (pack === 'jungle') { return JUNGLE; }
    if (pack === 'jianghu') { return JIANGHU; }
    if (pack === 'maid') { return MAID; }
    if (pack === 'nonsense') { return NONSENSE; }
    if (pack === 'brat') { return BRAT; }
    if (pack === 'bulletin') { return BULLETIN; }
    if (pack === 'pixel') { return PIXEL; }
    if (pack === 'steel') { return STEEL; }
    if (pack === 'bauhaus') { return BAUHAUS; }
    if (pack === 'starship') { return STARSHIP; }
    if (pack === 'origami') { return ORIGAMI; }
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
    if (pack === 'chuuni') {
      const c: string = CHUUNI[field];
      if (c !== undefined && c.length > 0) { return TG(c); }
    }
    if (pack === 'cyber') {
      const y: string = CYBER[field];
      if (y !== undefined && y.length > 0) { return TG(y); }
    }
    if (pack === 'jungle') {
      const j: string = JUNGLE[field];
      if (j !== undefined && j.length > 0) { return TG(j); }
    }
    if (pack === 'jianghu') {
      const h: string = JIANGHU[field];
      if (h !== undefined && h.length > 0) { return TG(h); }
    }
    if (pack === 'maid') {
      const m: string = MAID[field];
      if (m !== undefined && m.length > 0) { return TG(m); }
    }
    if (pack === 'nonsense') {
      const n: string = NONSENSE[field];
      if (n !== undefined && n.length > 0) { return TG(n); }
    }
    if (pack === 'brat') {
      const b: string = BRAT[field];
      if (b !== undefined && b.length > 0) { return TG(b); }
    }
    if (pack === 'bulletin') {
      const b: string = BULLETIN[field];
      if (b !== undefined && b.length > 0) { return TG(b); }
    }
    if (pack === 'pixel') {
      const p: string = PIXEL[field];
      if (p !== undefined && p.length > 0) { return TG(p); }
    }
    if (pack === 'steel') {
      const s: string = STEEL[field];
      if (s !== undefined && s.length > 0) { return TG(s); }
    }
    if (pack === 'bauhaus') {
      const b: string = BAUHAUS[field];
      if (b !== undefined && b.length > 0) { return TG(b); }
    }
    if (pack === 'starship') {
      const s: string = STARSHIP[field];
      if (s !== undefined && s.length > 0) { return TG(s); }
    }
    if (pack === 'origami') {
      const o: string = ORIGAMI[field];
      if (o !== undefined && o.length > 0) { return TG(o); }
    }
    return '';
  }

  /** picker 风格说明：tide走本宿主专属浪谱desc；standard沿用共享标准说明。 */
  static packDesc(pack: string): string {
    if (pack === 'tide') { return TG(TIDE['desc']); }
    if (pack === 'diner') { return TG(DINER['desc']); }
    if (pack === 'chuuni') { return TG(CHUUNI['desc']); }
    if (pack === 'cyber') { return TG(CYBER['desc']); }
    if (pack === 'jungle') { return TG(JUNGLE['desc']); }
    if (pack === 'jianghu') { return TG(JIANGHU['desc']); }
    if (pack === 'maid') { return TG(MAID['desc']); }
    if (pack === 'nonsense') { return TG(NONSENSE['desc']); }
    if (pack === 'brat') { return TG(BRAT['desc']); }
    if (pack === 'bulletin') { return TG(BULLETIN['desc']); }
    if (pack === 'pixel') { return TG(PIXEL['desc']); }
    if (pack === 'steel') { return TG(STEEL['desc']); }
    if (pack === 'bauhaus') { return TG(BAUHAUS['desc']); }
    if (pack === 'starship') { return TG(STARSHIP['desc']); }
    if (pack === 'origami') { return TG(ORIGAMI['desc']); }
    return BaghStyle.packDesc(pack);
  }

  static pickerTitle(): string { return BaghStyle.pickerTitle(); }
  static pickerDesc(): string { return BaghStyle.pickerDesc(); }
  static packName(pack: string): string { return BaghStyle.packName(pack); }
}
