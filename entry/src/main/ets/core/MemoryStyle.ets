/**
 * RC562: 新增第19套（第18个非标准包）tide「潮汐手记·灯塔守夜」——原创全年龄原创海边灯塔守夜手记风，全18语自带、独立sbagh_tide.png原创徽章；海盐青/深海夜蓝/灯塔蜜金/珊瑚橘；只换展示层，不改翻牌/700毫秒翻回/AI/计分/日志。
 * 风格包 · 第三款游戏竖切片（RC544）：记忆翻牌 / Memory Match（memory）。
 * 首批开放：standard（原始经典，不读本表）+ brat 雌小鬼·杂鱼挑逗 / nonsense 废话文学 / chibi Q版软萌治愈 / bulletin 红头通报（滚木政府架空通报宇宙）共5套；RC695 去除展示名年龄后缀与说明的年龄前缀；RC546 新增 steel「实干工业·滚木钢铁厂」原创工业劳动竞赛风（全18语，自绘齿轮钢锭徽章）。
 * 只改展示层：标题、副标语、三胶囊（翻牌次数/已配对/剩余对数）、状态消息（待机/已翻第一张/不匹配/继续/胜利）、重启按钮、规则脚注、配色/圆角/徽章与选择器。
 * 玩法（4列翻牌、每次两张、相同保留、不同700ms翻回、难度4/6/8对、全配对通关、tries计数与score）、AI代打（仅凭记忆aiKnown）、演示、提示、日志完全不依赖本模块；默认 standard。
 * 文案取自 GameI18n.DICT（每字段随包携带 App 全部 18 语）；选择器标题/说明/包名复用通用风格元数据。
 * 合规：brat 仅 PG-13 俏皮嘴硬（针对记性/翻牌成绩，不下流、不辱骂真人）；chibi 全年龄温柔；
 * nonsense 仅废话绕圈；bulletin 为 RC545 起的滚木政府原创架空通告宇宙，一本正经的架空公文腔，只指涉虚构滚木政府，不碰真实机构。
 * steel 为 RC546 原创虚构「滚木钢铁厂」劳动竞赛/车间生产报表风：实而不华、砖红钢灰旧纸、粗黑大字硬方角，不指涉任何真实国家/人物/机构或真实徽记。
 * anime 为 RC547 原创二次元「心跳学园·翻牌物语」青春轻小说校园日常风：天蓝/樱粉/柠檬黄、明亮微甜内心独白（文案与徽章创意先由豆包CLI起草，经人工校订/重绘）；不引用任何真实动漫IP角色或作品。
 * pixel 为 RC548 原创 8-bit像素街机风「霓虹像素街机」：深紫黑底+霓虹紫/荧光绿/柠檬黄、硬方角像素徽章（豆包CLI起草文案/像素草案，人工审校重绘）；不引用真实街机游戏公司/作品/角色。
 * abyss 为 RC549 原创喜剧式中二病暗黑幻想风「中二病·羁绊解放」：星渊契约咏唱、鎏金/深紫黑封印卡、绯红配对；豆包CLI起草中文文案并直出原创纹章徽章，经拾海审校核验采用；不引用真实动漫/游戏IP角色或招式。注意：内部id用 abyss，避免与虎羊棋/打地鼠既有 chuuni 风格冲突。
 * detective 为 RC550 原创全年龄复古侦探档案/轻松悬疑喜剧风「雾港侦探社·翻牌疑案」：墨绿皮面+黄铜+酒红火漆、马尼拉案卷纸、放大镜；原创雾港侦探社，不引用真实侦探作品角色/机构。豆包CLI起草中文文案并直出成品徽章，经拾海审校核验采用。
 * bauhaus 为 RC551 原创包豪斯极简/现代主义几何设计风「包豪斯极简·翻牌构成」：红黄蓝三原色、黑线、奶油白留白、直角网格；全年龄格言式设计师口吻；不引用真实设计师/作品/机构。豆包CLI起草中文文案并直出成品几何徽章，经拾海审校核验采用。
 * starship 为 RC552 原创深空航行日志/舰桥HUD科幻风「晨星号·翻牌航行日志」：深空靛蓝、冰青遥测轨道、暖橙信号；原创星舰晨星号，不引用真实航天机构/任务或科幻IP。豆包CLI起草中文文案并直出成品星舰轨道徽章，经拾海审校核验采用。
 * fairytale 为 RC553 原创全年龄星月童话手账/睡前绘本风「星月手账·童话翻牌」：薰衣草紫、奶油白、蜂蜜金、蜜桃粉，圆润水彩蜡笔与星月贴纸；不引用真实童话角色/作家/影视IP。豆包CLI起草中文文案并直出成品手账新月徽章，经拾海审校核验采用。
 * steampunk 为 RC554 原创全年龄复古发条飞行工坊/机械师手记风「发条云雀·对齿手记」：铜橙黄铜齿轮、孔雀绿铜锈、暖琥珀灯、羊皮纸蓝图；原创发条云雀工坊，不引用真实发明家/公司或蒸汽朋克IP。豆包CLI起草中文文案并直出成品铜齿轮风镜徽章，经拾海审校核验采用。
 * origami 为 RC555 原创全年龄和纸折纸手帖/玻璃风铃治愈手作风「折纸风铃·四季手帖」：和纸米白、朱红、藏青、若草、藤紫、蜜柑；千纸鹤、玻璃风铃短册、樱瓣星芒；不引用真实神社寺庙/宗教仪轨/和风IP。豆包CLI起草中文文案并直出成品朱红纸鹤风铃徽章，经拾海审校核验采用。
 * inkwash 为 RC556 原创全年龄水墨小品/宣纸留白朱砂印风格「水墨留白·翻牌小帖」：墨黑、米白宣纸、一点朱砂印，墨鱼/山影/半月等留白墨趣；不引用真实画家书法家/名作/宗教场所或IP。豆包CLI起草中文文案并直出成品圆形宣纸墨鱼朱砂印徽章，经拾海审校核验采用。
 * diner 为 RC557 原创全年龄复古街坊茶餐厅/伙记快嘴热心烟火气风「茶餐厅·伙记手记」：淡奶黄、烘烤奶茶棕、怀旧瓷砖青绿、茄汁红，热奶茶/菠萝油/蛋挞等；不引用真实茶餐厅餐饮品牌/商标/人物或IP，不涉赌博烟酒黑帮。豆包CLI起草中文文案（拾海适度通用化口语）并直出/重绘满幅成品热奶茶菠萝油珐琅招牌徽章，经拾海审校核验采用。
 * jungle 为 RC559 原创全年龄热带雨林自然观察/探险手记风「雨林手记·绿野寻踪」：深雨林绿、万寿菊橙、香蕉叶青柠、奶黄、扶桑莓红；巨嘴鸟/红眼树蛙/大蓝闪蝶/龟背竹/指南针等；不引用真实族群/保护区/探险家/品牌/影视IP，不涉盗猎或刻板描绘。豆包CLI起草精简中文（拾海审校明确不匹配/统一括号等）并直出满幅成品巨嘴鸟雨林珐琅徽章，经拾海审校核验采用。
 */
import { TG } from './GameI18n';

const BRAT: Record<string, string> = {
  "title": "记忆翻牌·杂鱼的记性考验",
  "tagline": "哼，就这么几对牌都记不住？杂鱼～翻开两张就露馅了吧！",
  "pill_try": "翻了 {0} 次，还磨蹭呢",
  "pill_pair": "已配对 {0}/{1} 对·算你勉强",
  "pill_left": "还剩 {0} 对没找到，杂鱼～",
  "msg_idle": "听好啦，杂鱼：一共 {0} 对牌，每次翻两张。翻到一样的就留下，不一样的700毫秒后翻回去。全部配对才准通关——别让我看笑话哦～",
  "msg_first": "第一张看清了吗？别眨眼，再翻一张给它配对呀，杂鱼～",
  "msg_mismatch": "噗，不一样吧？这下记住了没～700毫秒后它们可要翻回去了，杂鱼就这点记性？",
  "msg_go": "喂，继续翻呀～刚才的位置可别忘咯，杂鱼～",
  "msg_win": "咦？居然 {0} 次就把 {1} 对全配对上了……哼，这次算你厉害，不过只是运气好罢了！",
  "btn_restart": "不服？再陪我玩一局",
  "msg_rule": "规则：每次翻两张牌，图案相同就留下，不同约700毫秒后翻回；不限时，全部 {0} 对配对即通关。翻牌次数越少越厉害，杂鱼～",
};

const NONSENSE: Record<string, string> = {
  "title": "记忆翻牌，或者说：把两张牌翻开来看看是不是一样的这件事",
  "tagline": "翻牌的时候，牌被翻开了；而配对这件事，要在翻开的牌里寻找相同的牌。",
  "pill_try": "翻牌的次数是 {0} 次，每一次都算一次",
  "pill_pair": "配成对的数量是 {0} 对，而需要配成对的总数是 {1} 对",
  "pill_left": "还没配成对的，恰好还有 {0} 对",
  "msg_idle": "记忆翻牌这件事，说到底就是翻两张牌：第一张是翻的，第二张也是翻的。一样的会留下，不一样的会翻回去，而全部配对，就是全部都配对了。这一局共有 {0} 对，听君一席话，如听一席话。",
  "msg_first": "现在翻开的这一张已经翻开了，而还没翻开的另一张，还等着被翻开。",
  "msg_mismatch": "它们并不一样，所以它们会翻回去；翻回去之后，它们就回到了没翻开时的样子。",
  "msg_go": "牌还在那里，而要翻的牌，也还在那里。翻与不翻之间，差的就是翻那一下。",
  "msg_win": "当最后一张该翻的牌被翻开并配对时，全部牌就都配对了。翻牌 {0} 次，配对 {1} 对，通关就是通关了。",
  "btn_restart": "重新开始，也就是再来一次",
  "msg_rule": "规则：每次翻两张，图案相同的便留下，不同的约700毫秒后翻回，不限时；全部 {0} 对都配对，就通关了。所谓通关，就是全都配上了。",
};

const CHIBI: Record<string, string> = {
  "title": "记忆翻牌·小牌牌找朋友",
  "tagline": "小牌牌们躲在背面探头探脑，翻开两张，帮好朋友手拉手～",
  "pill_try": "已经翻了 {0} 次牌啦",
  "pill_pair": "配成 {0}/{1} 对朋友啦",
  "pill_left": "还剩 {0} 对好朋友没找到～",
  "msg_idle": "慢慢来哦～这里一共 {0} 对可爱的小牌牌，每次翻开两张：图案一样就是好朋友，会留在一起；不一样也没关系，数到700毫秒它们会先躲回去，下次就记住啦。全部配对就通关～",
  "msg_first": "第一张小牌牌翻开来啦～记住它的样子，再轻轻翻开一张找找它的好朋友吧！",
  "msg_mismatch": "哎呀，不是一对呀～没关系没关系，记住它们在哪里，等会儿翻回去也不怕，下一次一定找得到！",
  "msg_go": "不着急，一次记两张，慢慢就都记住啦～再翻一张试试看吧！",
  "msg_win": "太棒啦！只翻了 {0} 次就把 {1} 对好朋友全找到了～你的记性越来越厉害了，给自己鼓鼓掌吧！",
  "btn_restart": "再玩一次找朋友",
  "msg_rule": "小规则：每次翻两张，一样的留下，不一样的约700毫秒后悄悄翻回去；不限时，把全部 {0} 对都配好就通关啦。慢慢来，没关系的～",
};

const BULLETIN: Record<string, string> = {
  "title": "滚木政府·翻牌配对情况通报",
  "tagline": "滚木政府办公厅主办·一本正经播报：现就翻牌配对工作情况通报如下，博君一笑！",
  "pill_try": "累计翻牌 {0} 次·办理留痕",
  "pill_pair": "已办结对子 {0}/{1} 对",
  "pill_left": "待办结对子 {0} 对，限期不限时",
  "msg_idle": "现将记忆翻牌有关事项通报如下：每次翻两张牌，图案一致者予以保留配对，不一致者约700毫秒后退回背面。本批次共需办结 {0} 对，全部配对即完成通关——滚木政府特此通报。",
  "msg_first": "经核实，第一张牌已翻开，现责成记忆部门再接再厉，翻出第二张匹配牌办理结对。",
  "msg_mismatch": "经比对，两张牌图案不一致，现予退回背面，约700毫秒后生效。请有关记忆部门做好台账，举一反三，下不为例。",
  "msg_go": "目前翻牌工作仍在有序推进，请继续翻牌，抓紧抓实配对工作，确保件件落地、对对齐整。",
  "msg_win": "经最终核验，本批次 {1} 对牌全部配对办结，累计翻牌 {0} 次，工作闭环、成效显著。滚木政府通报表扬，奖励小红花一朵～",
  "btn_restart": "重新办理",
  "msg_rule": "办理口径：每次翻两张，一致的保留、不一致的约700毫秒后退回，不限时；全部 {0} 对配对即通关。滚木政府温馨提示：放轻松玩，开心第一～",
};

const STEEL: Record<string, string> = {
  "title": "滚木钢铁厂·翻牌车间战报",
  "tagline": "同志们！翻牌车间正式开工：眼要准、手要快、记性要牢，把每一对牌都拿下！",
  "pill_try": "累计翻牌工时 {0} 次",
  "pill_pair": "已达标产量 {0}/{1} 组",
  "pill_left": "待完成产量 {0} 组",
  "msg_idle": "班前动员：本班次共有 {0} 组配对指标。每次翻两张，图案一致即为合格品，留在台面；不一致的约700毫秒后原料退回。全部配对达标，生产任务胜利完成！",
  "msg_first": "第一张原料已上台检验！记住它的图样，再翻一张来对规格，争取一次达标。",
  "msg_mismatch": "规格不符，两张退回料架！约700毫秒后生效。记牢位置、复盘原因，下次争取免检通过。",
  "msg_go": "生产继续！刚才翻过的牌位都记在台账上，稳扎稳打，一张不落，把产量冲上去！",
  "msg_win": "捷报！本班次 {1} 组配对指标全部完成，累计翻牌 {0} 次，质量全优、零废品！滚木钢铁厂授予你“劳动模范”流动红旗，超额完成生产任务！",
  "btn_restart": "再开一班（再来一局）",
  "msg_rule": "车间守则：每次翻两张，图案一致即合格留台，不一致约700毫秒后退回；不限时，全部 {0} 组配对即完成生产任务。翻牌次数越少，工时越省，越能评先进！",
};

const ANIME: Record<string, string> = {
  "title": "翻牌吧！心跳只保质七百毫秒",
  "tagline": "翻错也没关系，反正心跳会先替我认输。",
  "pill_try": "已经翻开 {0} 次啦",
  "pill_pair": "对上眼啦 {0}/{1} 对",
  "pill_left": "还有 {0} 对在躲猫猫",
  "msg_idle": "课桌上藏着 {0} 对卡片……每次翻两张：一样就留下，不一样的约七百毫秒后翻回去。全部配对即通关！——喂，别发呆啦，要开始了喔。",
  "msg_first": "第一张……翻开了。指尖有点凉，心跳却先一步漏了拍。",
  "msg_mismatch": "诶？这两张不匹配呢……约七百毫秒后它们会自己翻回去，趁现在记住位置吧！",
  "msg_go": "继续吧，勇气这种东西，翻着翻着就有了。",
  "msg_win": "全都配对成功！你翻了 {0} 次，牵起了 {1} 对心跳——这局，心动满贯！",
  "btn_restart": "再来一局（心跳重开）",
  "msg_rule": "翻牌守则：共 {0} 对卡片。每次翻两张，不一样的约七百毫秒后自动翻回；不限时，全部配对即通关，翻牌次数越少评价越高。",
};

const PIXEL: Record<string, string> = {
  "title": "READY? 玩家一号！",
  "tagline": "投币即开局，翻牌就是闯关，配对齐了，纪录榜上见真章。",
  "pill_try": "翻牌次数 {0} 次",
  "pill_pair": "配对 {0}/{1} 对",
  "pill_left": "剩余 {0} 对",
  "msg_idle": "哔哔！叮！共 {0} 对卡等你翻开。每次翻两张，图案相同就留在场上发光；不同约 700 毫秒后翻回。全部配对即通关，READY？",
  "msg_first": "叮！第一张已经翻开，记住它的位置，再翻一张凑成对！",
  "msg_mismatch": "哔——不匹配！两张卡约 700 毫秒后自动翻回，把位置记牢。",
  "msg_go": "哔哔！叮！继续翻，下一对就藏在剩下的卡里！",
  "msg_win": "STAGE CLEAR! 你翻牌 {0} 次，配成 {1} 对，全场清空！把你的名字写上纪录榜。",
  "btn_restart": "再来一局（投币）",
  "msg_rule": "共 {0} 对卡：每次翻两张，图案相同留场，不同约 700 毫秒翻回；不限时，全部配对即通关，翻牌次数越少评价越高。",
};

const ABYSS: Record<string, string> = {
  "title": "翻牌·星渊契约解放咏唱！",
  "tagline": "星渊已选中你——翻开两张，便是与星辰缔结羁绊的仪式。",
  "pill_try": "羁绊仪式已咏唱 {0} 次",
  "pill_pair": "{0}/{1} 对·封印崩解",
  "pill_left": "残存 {0} 对封印待解",
  "msg_idle": "星渊降下 {0} 对古老封印。每次翻开两张卡便是咏唱：图案相同者留在阵中结成羁绊，不同者约 700 毫秒后翻回，全部配对即通关！",
  "msg_first": "第一道封印已解，星辉正在回应你——再翻一张，缔结羁绊吧。",
  "msg_mismatch": "星辰错位，羁绊未成——这两张牌约 700 毫秒后翻回，再咏唱一次！",
  "msg_go": "别停，星渊的锁链正在松动，继续翻牌！",
  "msg_win": "封印全解！你以 {0} 次翻牌缔结 {1} 对星辰羁绊，星渊记住了你的名字。",
  "btn_restart": "再来一局（重订契约）",
  "msg_rule": "契约者须知：本局 {0} 对封印，每次翻两张，相同即留阵中，不同约 700 毫秒后翻回；不限时，全部配对即通关，翻牌越少评价越高。",
};

const DETECTIVE: Record<string, string> = {
  "title": "旧案卷·翻牌见真章",
  "tagline": "每一次翻面，都是证物开口；配对成功，迷雾便退一寸。",
  "pill_try": "已翻证物 {0} 张",
  "pill_pair": "{0}/{1} 对已归档",
  "pill_left": "还差 {0} 对结案",
  "msg_idle": "雾港案卷共 {0} 对证物：每次翻两张，图案相同就留下，不同约 700 毫秒后翻回，全部配对即通关。",
  "msg_first": "第一张证物入档——它在暗示什么？",
  "msg_mismatch": "对不上号：两张证物不匹配，约 700 毫秒后翻回原处。",
  "msg_go": "接着翻，线索总藏在下一张背面。",
  "msg_win": "结案！你翻了 {0} 次证物，{1} 对全部归档，雾港的雾薄了一寸。",
  "btn_restart": "重新开案（再查一遍）",
  "msg_rule": "规则：共 {0} 对证物，每次翻两张，相同留场，不同约 700 毫秒后翻回；不限时，全部配对通关，翻牌越少评价越高。",
};

const BAUHAUS: Record<string, string> = {
  "title": "先留白，再翻牌，最后构成",
  "tagline": "红黄蓝三色够用，其余都删掉。四列网格，成对图形，一次干净的构成练习。",
  "pill_try": "已翻牌 {0} 次",
  "pill_pair": "已配对 {0}/{1} 对",
  "pill_left": "还差 {0} 对",
  "msg_idle": "本局共 {0} 对图形。每次翻两张：图案相同就留下，不同则约 700 毫秒后翻回。全部配对即通关。",
  "msg_first": "第一张已就位，等它的同类。",
  "msg_mismatch": "不匹配：两张不合，约 700 毫秒后各自翻回。",
  "msg_go": "继续翻。构成需要耐心，也需要次数。",
  "msg_win": "共翻 {0} 次，配齐 {1} 对。构成完成，动作越少越干净。",
  "btn_restart": "重新构成（再来一局）",
  "msg_rule": "共 {0} 对图形：每次翻两张，相同留场，不同约 700 毫秒后翻回；不限时，全部配对即通关，翻牌次数越少评价越高。",
};

const STARSHIP: Record<string, string> = {
  "title": "翻牌校准·星路日志",
  "tagline": "深空靛蓝里的一次校准，翻牌都记进航行日志。",
  "pill_try": "翻牌读数 {0} 次",
  "pill_pair": "星标 {0}/{1} 对",
  "pill_left": "待校准 {0} 对",
  "msg_idle": "本局共 {0} 对星标：每次翻两张，图案相同留在场，不同约 700 毫秒后翻回，全部配对即通关。",
  "msg_first": "第一张信号已记录，请翻开与它配对的那一张。",
  "msg_mismatch": "两组信号不匹配，约 700 毫秒后自动翻回。",
  "msg_go": "继续翻牌，星图正在一点点成形。",
  "msg_win": "航线校验完成：{0} 次翻牌，{1} 对星标全部点亮。",
  "btn_restart": "再来一局（重绘航线）",
  "msg_rule": "本局 {0} 对星标：每次翻两张，相同留场，不同约 700 毫秒翻回；不限时，全部配对通关，翻牌越少评价越高。",
};

const FAIRYTALE: Record<string, string> = {
  "title": "翻开手账，星星便成双",
  "tagline": "一页一颗星，配对就有一小段梦",
  "pill_try": "手账翻过 {0} 次",
  "pill_pair": "已配成 {0}/{1} 对",
  "pill_left": "还差 {0} 对贴纸",
  "msg_idle": "这本手账里有 {0} 对插图。每次翻开两张，图案相同就留在页上，不同的话大约 700 毫秒后轻轻翻回，全部配对就通关。",
  "msg_first": "第一张翻开啦，页角透出一点光。",
  "msg_mismatch": "这两张还不是一对，约 700 毫秒后悄悄翻回，再找找它们的另一半。",
  "msg_go": "再翻一张，让故事自己接下去。",
  "msg_win": "手账合上啦：一共翻了 {0} 次，{1} 对插图都找到了各自的那一半。",
  "btn_restart": "再来一局（重翻手账）",
  "msg_rule": "共 {0} 对插图：每次翻两张，相同留场，不同约 700 毫秒后翻回；不限时，全部配对即通关，翻牌越少评价越高。",
};

const STEAMPUNK: Record<string, string> = {
  "title": "一对齿，翻两张，嗡嗡响",
  "tagline": "翻两张牌，替云雀对好每一颗齿",
  "pill_try": "翻牌 {0} 次·齿轮还热",
  "pill_pair": "咬合 {0}/{1}·齿已归位",
  "pill_left": "还剩 {0} 对齿待咬合",
  "msg_idle": "工坊今晚有 {0} 对齿等着咬合：每次翻两张，图案相同就留在台上，不同约 700 毫秒后自动翻回，全部配对即通关。",
  "msg_first": "第一张已咬住，再翻一张让它对上。",
  "msg_mismatch": "这两张齿型不匹配，约 700 毫秒后自动翻回，记住位置就好。",
  "msg_go": "手稳一点，接着翻，云雀等着起飞。",
  "msg_win": "咔哒——{0} 次翻牌，{1} 对齿轮全部咬合，云雀嗡嗡起飞！",
  "btn_restart": "再来一局（上发条）",
  "msg_rule": "规则：{0} 对齿待咬合。每次翻两张，相同留场，不同约 700 毫秒翻回；不限时，全部配对通关，翻牌越少评价越高。",
};

const ORIGAMI: Record<string, string> = {
  "title": "翻一张纸，风铃就叮铃一声",
  "tagline": "把四季折成纸物，叮铃配成双",
  "pill_try": "已翻 {0} 张纸",
  "pill_pair": "成对 {0}/{1}",
  "pill_left": "还差 {0} 对未成双",
  "msg_idle": "这一帖有 {0} 对纸物：每次翻两张，图案相同就留下，不同约 700 毫秒后轻轻翻回；全部配对通关，风铃就叮铃。",
  "msg_first": "第一张纸展开啦，找找它的另一半。",
  "msg_mismatch": "这两张不匹配，约 700 毫秒后轻轻翻回，再折一次。",
  "msg_go": "再翻一张，风铃等着响呢。",
  "msg_win": "翻牌 {0} 次，配成 {1} 对，风铃叮铃一整串，收帖啦。",
  "btn_restart": "再来一局（再折一帖）",
  "msg_rule": "这一帖共 {0} 对：每次翻两张，相同留场，不同约 700 毫秒翻回，不限时，全部配对通关，翻牌越少评价越高。",
};

const INKWASH: Record<string, string> = {
  "title": "点墨成双·翻牌记",
  "tagline": "落一笔，看它成不成双",
  "pill_try": "落笔 {0} 次",
  "pill_pair": "成双 {0}/{1}",
  "pill_left": "尚余 {0} 对",
  "msg_idle": "宣纸已铺好，{0} 对墨趣藏在纸背。每次翻两张，图案相同便留下，不同则约 700 毫秒后翻回，全部配对即通关。",
  "msg_first": "这一笔落下了，再点一张会友。",
  "msg_mismatch": "两笔墨不相投，不匹配——约 700 毫秒后各自翻回。",
  "msg_go": "纸上还空着，接着落笔吧。",
  "msg_win": "全数成双，{0} 次落笔换来 {1} 对墨影，纸面干净了。",
  "btn_restart": "再来一局（重铺纸）",
  "msg_rule": "{0} 对墨趣藏在纸背：每次翻两张，相同留场，不同约 700 毫秒后翻回；不限时，全部配对通关，翻牌越少评价越高。",
};

const DINER: Record<string, string> = {
  "title": "叮！翻牌点单，两份齐上桌",
  "tagline": "叮！两份上桌，老友慢慢食",
  "pill_try": "翻牌 {0} 次，伙记记下",
  "pill_pair": "已配对 {0}/{1} 份",
  "pill_left": "还有 {0} 份未上桌",
  "msg_idle": "伙记开工！这桌 {0} 份手记，每次翻两张：图案相同就留在桌上，不同就约 700 毫秒后翻回，全部配对就通关。",
  "msg_first": "叮！第一张到手，再翻一张找它的搭档。",
  "msg_mismatch": "哗！这两份不匹配，约 700 毫秒后翻回，再翻一张试试。",
  "msg_go": "来，继续翻，好菜陆续上桌！",
  "msg_win": "咔嚓！{1} 份菜全部上齐，你总共翻了 {0} 次，手势真快！",
  "btn_restart": "再来一局（伙记开炉）",
  "msg_rule": "本桌共 {0} 份菜：每次翻两张，图案相同留场上桌，不同约 700 毫秒后翻回；不限时，全部配对通关，翻牌越少评价越高。",
};

const JUNGLE: Record<string, string> = {
  "title": "蕨叶一掀，冒出新朋友",
  "tagline": "窸窣——叶底有客到！",
  "pill_try": "已翻 {0} 次",
  "pill_pair": "已成对 {0}/{1}",
  "pill_left": "还剩 {0} 对",
  "msg_idle": "雨林里有 {0} 对伪装大师。每次翻两张：图案一样就留下，不同约 700 毫秒后缩回叶底；全部配对即通关。",
  "msg_first": "第一位伪装大师，记下了！",
  "msg_mismatch": "噗，这两张不匹配——约 700 毫秒后缩回叶底。",
  "msg_go": "继续拨蕨叶，下一位！",
  "msg_win": "哇哦！{1} 对全认出来了，只用 {0} 次翻牌，手记记满啦！",
  "btn_restart": "再来一局（进林子）",
  "msg_rule": "本手记藏 {0} 对伪装大师：每次翻两张，相同留场，不同约 700 毫秒翻回；不限时，全配对通关，翻牌越少评价越高。",
};


// RC562: 潮汐手记·灯塔守夜（tide）——原创全年龄海边灯塔守夜手记风；海盐青/深海夜蓝/灯塔蜜金/珊瑚橘；只换展示层，不改翻牌/700ms翻回/AI/计分/日志。
const TIDE: Record<string, string> = {
  "title": "灯格里，海正一对对亮起",
  "tagline": "浪把光磨圆了，等你成双",
  "pill_try": "已翻 {0} 回",
  "pill_pair": "灯亮 {0}/{1} 对",
  "pill_left": "还暗着 {0} 对",
  "msg_idle": "{0} 对海玻璃：每次翻两张，相同就留下，不同约 700 毫秒翻回；全配好灯亮。",
  "msg_first": "第一张，潮水替你留了个记号。",
  "msg_mismatch": "不一样呀，约 700 毫秒后它们各自翻回去。",
  "msg_go": "灯还亮着，慢慢翻，潮水不催。",
  "msg_win": "{1} 对海玻璃都成了灯，{0} 次翻找，汐灯角的夜被一盏盏点亮。",
  "btn_restart": "再守一夜灯",
  "msg_rule": "{0} 对海玻璃：每次翻两张，相同的都留下，不同约 700 毫秒翻回；不限时，全配好就通关，少翻评价更高。",
};

export class MemoryStyle {
  static readonly STD: string = 'standard';
  static readonly BRAT: string = 'brat';
  static readonly NONSENSE: string = 'nonsense';
  static readonly CHIBI: string = 'chibi';
  static readonly BULLETIN: string = 'bulletin';
  static readonly STEEL: string = 'steel';
  static readonly ANIME: string = 'anime';
  static readonly PIXEL: string = 'pixel';
  static readonly ABYSS: string = 'abyss';
  static readonly DETECTIVE: string = 'detective';
  static readonly BAUHAUS: string = 'bauhaus';
  static readonly STARSHIP: string = 'starship';
  static readonly FAIRYTALE: string = 'fairytale';
  static readonly STEAMPUNK: string = 'steampunk';
  static readonly ORIGAMI: string = 'origami';
  static readonly INKWASH: string = 'inkwash';
  static readonly DINER: string = 'diner';
  static readonly JUNGLE: string = 'jungle';
  static readonly TIDE: string = 'tide';
  static readonly IDS: string[] = ['standard', 'brat', 'nonsense', 'chibi', 'bulletin', 'steel', 'anime', 'pixel', 'abyss', 'detective', 'bauhaus', 'starship', 'fairytale', 'steampunk', 'origami', 'inkwash', 'diner', 'jungle', 'tide'];

  private static table(pack: string): Record<string, string> {
    if (pack === 'brat') { return BRAT; }
    if (pack === 'nonsense') { return NONSENSE; }
    if (pack === 'chibi') { return CHIBI; }
    if (pack === 'bulletin') { return BULLETIN; }
    if (pack === 'steel') { return STEEL; }
    if (pack === 'anime') { return ANIME; }
    if (pack === 'pixel') { return PIXEL; }
    if (pack === 'abyss') { return ABYSS; }
    if (pack === 'detective') { return DETECTIVE; }
    if (pack === 'bauhaus') { return BAUHAUS; }
    if (pack === 'starship') { return STARSHIP; }
    if (pack === 'fairytale') { return FAIRYTALE; }
    if (pack === 'steampunk') { return STEAMPUNK; }
    if (pack === 'origami') { return ORIGAMI; }
    if (pack === 'inkwash') { return INKWASH; }
    if (pack === 'diner') { return DINER; }
    if (pack === 'jungle') { return JUNGLE; }
    if (pack === 'tide') { return TIDE; }
    return {};
  }

  /** 返回当前语言下的中文模板译文；standard 或未知 key 返回空串（调用方对 standard 走原版 TG）。 */
  static tpl(pack: string, key: string): string {
    const m: Record<string, string> = MemoryStyle.table(pack);
    const v: string | undefined = m[key];
    if (typeof v !== 'string' || v.length === 0) { return ''; }
    return TG(v);
  }

  /** 填充 {0}/{1} 占位符（未提供则保留原样）。 */
  static line(pack: string, key: string, p0?: number | string, p1?: number | string): string {
    let s: string = MemoryStyle.tpl(pack, key);
    if (p0 !== undefined) { s = s.split('{0}').join(String(p0)); }
    if (p1 !== undefined) { s = s.split('{1}').join(String(p1)); }
    return s;
  }

  /** 记忆翻牌专属的风格包说明（不含虎羊棋/打地鼠措辞）；standard 用通用的默认包说明。 */
  static packDesc(pack: string): string {
    if (pack === "brat") { return TG("翻开两张牌也要嘴硬挑逗，轻度俏皮斗嘴，仅PG-13；记性差会被叫杂鱼哦"); }
    if (pack === "nonsense") { return TG("一本正经地绕圈子讲翻牌配对和记性，听君一席话，如听一席话"); }
    if (pack === "chibi") { return TG("全年龄｜软乎乎的小牌牌找朋友，温柔鼓励的治愈系翻牌记忆"); }
    if (pack === "bulletin") { return TG("滚木政府·红头通报：一本正经用通报腔播报翻牌配对，翻张牌都得留个痕"); }
    if (pack === "steel") { return TG("实而不华｜滚木钢铁厂劳动竞赛风：灰钢、砖红与旧报表纸，粗黑大字、硬朗方角、大指标，把翻牌当生产任务，超额完成！"); }
    if (pack === "anime") { return TG("天蓝、樱粉与柠檬黄的校园轻小说风：翻开卡片，把每一次小鹿乱撞的心动都配对起来。"); }
    if (pack === "pixel") { return TG("8-bit像素街机风：霓虹紫绿黄点亮黑底街机厅，玩家一号翻牌配对，用最少翻牌次数刷新纪录。"); }
    if (pack === "abyss") { return TG("中二病·星渊契约的暗黑幻想喜剧风：自称契约者的少年少女把翻牌当作解除封印的仪式，浮夸热血又轻松搞笑。"); }
    if (pack === "detective") { return TG("复古侦探档案风：泛黄案卷纸、墨绿黄铜与酒红火漆。原创架空雾港侦探社的轻松悬疑喜剧，全年龄。"); }
    if (pack === "bauhaus") { return TG("红黄蓝三原色、墨黑直线、奶油白留白，少即是多的几何构成；翻牌即一次构成练习，全年龄皆宜。"); }
    if (pack === "starship") { return TG("深空航行日志风的记忆翻牌：在原创星舰晨星号的星图上校准信号、配对星标，全年龄原创科幻小品。"); }
    if (pack === "fairytale") { return TG("薰衣草紫与蜂蜜金的柔和童话手账，圆润厚涂配蜡笔描边，翻开成对插图，全年龄原创治愈睡前时光。"); }
    if (pack === "steampunk") { return TG("孔雀绿铜锈配黄铜齿轮与暖琥珀灯的复古发条飞行工坊，全年龄原创手记。"); }
    if (pack === "origami") { return TG("和纸米白工作台上的折纸手帖：朱红藏青若草藤紫蜜柑折出千纸鹤与风铃，全年龄原创治愈小物。"); }
    if (pack === "inkwash") { return TG("原创全年龄水墨小品：宣纸留白为底，墨色浓淡与一点朱砂印相映，落笔点墨即成双。"); }
    if (pack === "diner") { return TG("复古街坊茶餐厅手记：奶茶、菠萝油、蛋挞满桌，淡奶黄配烘烤奶茶棕，全年龄原创的温暖烟火气。"); }
    if (pack === "jungle") { return TG("翻开雨林手记，拨蕨叶寻巨嘴鸟与树蛙；深绿橙青柠撞色，全年龄原创。"); }
    if (pack === "tide") { return TG("原创海边灯塔手记：潮退拾起磨圆的海玻璃，成对摆进灯格便亮起暖灯；海盐青、蜜金与珊瑚，全年龄。"); }
    if (pack === 'standard') { return TG('原始经典风格，默认使用'); }
    return '';
  }
}
