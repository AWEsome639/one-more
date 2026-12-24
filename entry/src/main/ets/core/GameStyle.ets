/**
 * 风格包（展示层语气/排版/配色/徽章）选择与本地持久化 —— 通用入口（RC538 起）。
 *
 * 设计边界（奥森 2026-12-19 方向）：
 *   · 风格包只改展示层；玩法规则 / AI / 计分 / 日志一律不读本模块，默认永远 standard。
 *   · 与皮肤（skin）、深浅色（theme）、难度（diff）、语言（lang）正交，互不覆盖。
 *   · 选择写入 AppStorage['style_<gameId>']（界面即时响应）并经 ProgressStore.preferences 落盘；
 *     ProgressStore.init 启动时按同一 key 恢复。坏值/未知包一律归一为 standard。
 *   · #438 虎羊棋 11 套：standard / brat / nonsense / chibi / chuuni / jianghu / cyber / maid / buzz / bulletin（RC538–RC541）+ **jungle「雨林手记·藤桥虎踪」**（RC561 把 RC559原创雨林手记宇宙跨游戏带到第三款BaghChal：四雨林虎 vs AI云朵羊访客，温和说跃过羊访客请回家；全18语自带；徽章复用RC559 sbagh_jungle.png；真实走法/AI/五羊/困毙/两和/计分/日志零改；BaghStyle.ets + ids白名单同步）。
 *   · #415 打地鼠（whac）11 套：standard / brat / nonsense / chibi / bulletin（RC542首批5套）+ chuuni / jianghu / cyber / maid / buzz（RC543补齐）+ **jungle「雨林手记·九洞探头」**（RC560 把 RC559 原创雨林观察手记宇宙跨游戏带到第二款Whac，全18语自带，徽章复用RC559 sbagh_jungle.png；玩法/30秒/目标/计分/日志不变，WhacStyle.ets + ids白名单同步）。
 *   · 第三款 RC544：记忆翻牌（memory）首批 5 套：standard / brat / nonsense / chibi / bulletin（MemoryStyle.ets）；RC546 新增第 6 套 steel「实干工业·滚木钢铁厂」原创工业劳动竞赛风（全18语）。
 *   · RC547 新增第 7 套 anime「心跳学园·翻牌物语」原创二次元青春轻小说风（全18语，文案/徽章创意经豆包CLI起草后人工审校重绘）。
 *   · RC548 新增第 8 套 pixel「霓虹像素街机」原创 8-bit 像素街机风（全18语；豆包CLI起草文案/像素徽章草案，人工审校+像素级重绘）。
 *   · RC549 新增第 9 套 abyss「中二病·羁绊解放」原创中二病·星渊契约暗黑幻想喜剧风（全18语；内部id用 abyss，避开虎羊棋/打地鼠既有 chuuni；豆包CLI起草中文文案并直出原创纹章徽章，经拾海审校/核验采用）。
 *   · RC550 新增第 10 套 detective「雾港侦探社·翻牌疑案」原创全年龄复古侦探档案/轻松悬疑喜剧风（全18语；内部id detective，经grep确认未占用；豆包CLI起草中文文案并直出原创蜡封放大镜徽章，经拾海审校/核验采用）。
 *   · RC551 新增第 11 套 bauhaus「包豪斯极简·翻牌构成」原创现代主义极简几何设计风格（全18语；内部id bauhaus，经grep确认未占用；豆包CLI起草中文文案并直出原创三原色几何徽章，经拾海审校/核验采用）。
 *   · RC552 新增第 12 套 starship「晨星号·翻牌航行日志」原创深空航行日志/舰桥HUD科幻风格（全18语；内部id starship，经grep确认未占用；豆包CLI起草中文文案并直出原创星舰轨道徽章，经拾海审校/核验采用）。
 *   · RC553 新增第 13 套 fairytale「星月手账·童话翻牌」原创全年龄星月童话睡前手账/绘本风（全18语；内部id fairytale，经grep确认未占用；豆包CLI起草中文文案并直出原创薰衣草手账新月徽章，经拾海审校/核验采用）。
 *   · RC554 新增第 14 套 steampunk「发条云雀·对齿手记」原创全年龄复古发条飞行工坊/机械师手记风（全18语；内部id steampunk，经grep确认未占用；豆包CLI起草中文文案并直出原创铜齿轮风镜徽章，经拾海审校/核验采用）。
 *   · RC555 新增第 15 套 origami「折纸风铃·四季手帖」原创全年龄和纸折纸手帖/玻璃风铃治愈手作风（全18语；内部id origami，经grep确认未占用；豆包CLI起草中文文案并直出原创朱红纸鹤藏青风铃徽章，经拾海审校/核验采用）。
 *   · RC556 新增第 16 套 inkwash「水墨留白·翻牌小帖」原创全年龄水墨小品/宣纸留白朱砂印风格（全18语；内部id inkwash，经grep确认未占用；豆包CLI起草中文文案并直出原创圆形宣纸墨鱼朱砂印徽章，经拾海审校/核验采用）。
 *   · RC557 新增第 17 套 diner「茶餐厅·伙记手记」原创全年龄复古街坊茶餐厅/伙记快嘴热心烟火气风（全18语；内部id diner，经grep确认未占用；豆包CLI起草中文文案并直出/重绘满幅原创热奶茶波罗油珐琅招牌徽章，经拾海审校/核验采用）。
 *   · RC559 新增第 18 套 jungle「雨林手记·绿野寻踪」原创全年龄热带雨林博物观察/探险手记风（全18语；内部id jungle，经grep确认未占用；豆包CLI起草精简中文文案并直出满幅原创巨嘴鸟雨林珐琅徽章，经拾海审校/核验采用；RC558已完成三方picker desc自适应修复）。
 *   · 其余游戏 ids() 仍仅返回 ['standard']。
 *   · 其他游戏 ids() 仍仅返回 ['standard']（默认标准，不受影响）。
 *   · RC562 新增 Memory 第 19 套 tide「潮汐手记·灯塔守夜」原创全年龄海边灯塔守夜手记风（虚构汐灯角守夜人；海盐青/深海夜蓝/灯塔蜜金/珊瑚橘；全18语自带、独立原创徽章 sbagh_tide.png；MemoryStyle.ets+ids修改仅展示层，不改翻牌/AI/计分/日志）。
 *   · RC563 把 RC562 的 tide「潮汐手记·灯塔守夜」原创宇宙跨到第二款 Whac-a-Mole：新题「潮汐手记·九窗灯语」30秒守九扇潮窗轻点探头小潮客；WhacStyle.ets+ids('whac')白名单加tide（11→12套）；全18语自带、复用RC562 sbagh_tide.png、不改玩法/AI/计分/日志。
 *   · RC564 把 RC562 的 tide「潮汐手记·灯塔守夜」原创宇宙跨到第三款风格游戏 Bagh-Chal 虎羊棋：新题「潮汐手记·藤桥灯语」，四虎化作琥珀虎灯守藤桥、云朵羊客来对弈；BaghStyle.ets新增TIDE 29字段/IDS11→12/packDesc/hintIcon🏮+ids('bagh_chal')白名单加tide；全18语自带、复用RC562 sbagh_tide.png、不改玩法/AI/计分/日志。
 *   · RC565 把 RC557 的 diner「茶餐厅·伙记手记」原创全龄茶餐厅宇宙跨到第二款 Whac-a-Mole：新题「茶餐厅·九笼早市」30秒守九小蒸笼，仓鼠奶黄包咕咚鼓起轻点盖出炉印；WhacStyle.ets新增DINER13字段/IDS12→13/packDesc+ids('whac')白名单加diner；全18语自带、复用RC557 sbagh_diner.png、不改玩法/AI/计分/日志。
 *   · RC566 把 RC557 的 diner「茶餐厅·伙记手记」原创全龄茶餐厅宇宙跨到第三款风格游戏 Bagh-Chal 虎羊棋：新题「茶餐厅·虎纹挞棋」四只焦糖虎纹蛋挞守茶桌、瓷青云朵羊客来叹茶；BaghStyle.ets新增DINER29字段/IDS12→13/packDesc/hintIcon🍮+ids('bagh_chal')白名单加diner；全18语自带、复用RC557 sbagh_diner.png、不改规则/AI/计分/线索why/日志。
 *   · RC567 风格包扩到第四款游戏 OneLine 一笔画（one_line）：新宿主 OneLineStyle.ets，仅开放 standard + diner，新题「茶餐厅·一笔拉花」亮奶泡起点一笔拉完焦糖线、撤回一笔/换杯重来/再来一杯；全18语自带、复用sbagh_diner.png；只换展示层，不改Euler图/走边/撤销/通关/计分/ONELINE日志。
 *   · RC568 风格包扩到第五款游戏 GBeatTrack 节奏轨道（beat_track，音乐节奏）：新宿主 BeatTrackStyle.ets，仅开放 standard + tide，新题「潮汐手记·四线浪谱」四道海光沿夜浪轨道落下、守夜人跟潮拍敲四色海玻璃浪鼓接光；全18语自带、复用RC562 sbagh_tide.png；只换展示层，不改谱面/下落/判定/计分/生命/BEAT日志。
 *   · RC569 在第五宿主 GBeatTrack 增加 diner 第二非标准包（standard/tide/diner）：新题「茶餐厅·四轨出餐铃」四色餐单光牌沿暖焙出餐轨下滑，伙记跟拍按响四盏出餐铃；全18语自带、复用RC557 sbagh_diner.png；仍纯展示层，不改节奏判定/计分/奶茶生命/BEAT日志。
 *   · RC570 在第五宿主 GBeatTrack 扩展既有全局原创风格 chuuni（「中二·羁绊解放」，standard/tide/diner/chuuni）：节奏专属新题「星海四重奏」四重星辉化光之音符沿星轨坠落，星海指挥以羁绊为拍叩响四色星键；全18语自带、复用sbagh_chuuni.png；仍纯展示层，不改节奏判定/计分/星之护盾/BEAT日志。
 *   · RC571 在第五宿主 GBeatTrack 扩展既有全局原创风格 cyber（「赛博·霓虹协议」，standard/tide/diner/chuuni/cyber）：节奏专属新题「霓虹协议·四轨脉冲」四霓虹数据流沿冷光通道坠落，操作员在扫描线敲同色端口握手；全18语自带、复用sbagh_cyber.png；仍纯展示层，不改节奏判定/计分/缓存护盾/BEAT日志。
 *   · RC583 在同一宿主 OneLine 扩既有全局原创全龄软萌风 chibi（共享名「Q版软萌治愈」，standard/diner/cyber/tide/maid/jianghu/buzz/nonsense/jungle/chibi十选一）：Q版小团子糖果手账新题「Q版软萌·一笔小团子」，胖乎乎r24厚2.0、葡萄蓝莓夜盘、香草奶油已连/薄荷汽水起点/草莓粉当前/薰衣草环；全18语自带、复用原创sbagh_chibi.png；纯展示不改玩法/判定/日志。
 *   · RC582 在同一宿主 OneLine 扩既有全局原创全龄治愈雨林风 jungle（共享名「雨林手记·绿野寻踪」，standard/diner/cyber/tide/maid/jianghu/buzz/nonsense/jungle九选一）：夜雨林冠萤光藤径新题「雨林手记·萤光藤径」，圆润厚边、灰绿待连藤点亮蜜金丝；全18语自带、复用原创sbagh_jungle.png；纯展示不改玩法/判定/日志。
 *   · RC581 在同一宿主 OneLine 扩既有全局原创全龄无厘头风格 nonsense（共享名「废话文学」，standard/diner/cyber/tide/maid/jianghu/buzz/nonsense八选一）：自嘲同义反复新题「废话文学·一笔就是一笔」，靛蓝稿纸/夜校与低饱和粉彩，规则正文保持清晰；全18语自带、复用原创sbagh_nonsense.png；纯展示不改玩法/判定/日志。
 *   · RC578 在同一宿主 OneLine 扩既有全局原创全龄轻松互联网职场梗风 buzz（共享名「互联网黑话·对齐颗粒度」，standard/diner/cyber/tide/maid/jianghu/buzz七选一）：纯虚构全龄玩梗新题「互联网黑话·闭环一笔」把Euler一笔说成拉通链路、对齐颗粒度、沉淀闭环；全18语自带、复用原创sbagh_buzz.png；纯展示不改玩法/判定/日志。
 *   · RC576 在同一宿主 OneLine 继续扩既有全局原创风格 jianghu（共享名「古风江湖」，standard/diner/cyber/tide/maid/jianghu六选一）：专属新题「古风江湖·一笔游丝」朱砂起点、未走石青墨线点亮描金、灯金当前/青玉环；全18语自带、复用原创sbagh_jianghu.png；纯展示不改玩法/判定/日志。
 *   · RC575 在第四宿主 OneLine 一笔画扩展既有全局原创风格 maid（「猫娘女仆·茶歇对弈」，standard/diner/cyber/tide/maid五选一）：专属新题「猫娘女仆·绒线一笔」从亮起青柠绒球起笔，一笔绕完全部软绒花边；全18语自带、复用原创sbagh_maid.png；仍纯展示层，不改Euler生成、相邻未用边判定、撤销、通关、计分、日志。
 *   · RC593 把原创全年龄虚构纸艺手作风 origami「折纸风铃·四季手帖」扩到第五也是最后一个现有风格宿主 Bagh-Chal 虎羊棋（bagh_chal）：原十三选 standard/brat/nonsense/chibi/chuuni/jianghu/cyber/maid/buzz/bulletin/jungle/tide/diner 增 origami 为十四选，新题「折纸风铃·虎羊折阵」。亮和纸奶油/淡蜜桃面板/靛蓝accent，暗深靛/蓝靛面板/珊瑚accent；固定暖米和纸盘，朱红折纸虎/靛蓝纸羊，紫圈可走/青绿圈可跃/琥珀圈标羊/深靛选中；r6计数按钮芯片，和纸暖字；全18语29字段授权DeepSeek草稿＋EN/DE人工精校与自然德语；纯展示不改棋规/AI搜索/提示落点/计分/围困和棋/BAGH日志；虚构手作无真实品牌认证或第三方IP赌博。
 *   · RC592 把原创全年龄虚构纸艺手作风 origami「折纸风铃·四季手帖」从 GMemory 原生、GBeatTrack 节奏、OneLine 一笔画扩到 THIRD 风格宿主 GWhac 打地鼠（whac）：原十三选 standard/brat/nonsense/chibi/bulletin/chuuni/jianghu/cyber/maid/buzz/jungle/tide/diner 增 origami 为十四选，新题「折纸风铃·九窝探头」。亮外壳奶油和纸/淡蜜桃纸面板/靛蓝accent，暗外壳深靛/蓝靛面板/珊瑚accent；九只r14圆润纸窝待命浅桃或蓝靛案台、探头整格点亮accent并保留卡通小仓鼠；r6计数胶囊/按钮、原红鹤风铃徽章；全18语授权DeepSeek草稿，德语拾海重写为自然Papiernest/Briefchen等；纯展示不改随机九窝/30秒/命中空点/目标/计分/WHACKTEST日志；虚构纸艺全龄轻松落印，无真实品牌认证课程商业安全/赌博第三方IP。
 *   · RC591 把原创全年龄虚构纸艺手作风 origami「折纸风铃·四季手帖」从翻牌/节奏扩到第二宿主 OneLine 一笔画（one_line）：原十选 standard/diner/cyber/tide/maid/jianghu/buzz/nonsense/jungle/chibi 增 origami 为十一选，新题「折纸风铃·一笔折笺」。固定暖米奶油和纸纸笺舞台、烟靛灰未折线/茜红加粗已折线、若竹绿起点/琥珀当前/浅桃待命纸角深靛烟蓝描边；r6圆润纸笺钮/r8纸屏边1.8；亮壳奶油和纸靛蓝title，暗壳深靛珊瑚title；全18语自带、授权DeepSeek草稿拾海重写自然德语/审校；原红鹤蓝风铃徽章，纯展示不改Euler图/走线/撤销/通关/计分/ONELINE日志；不对应真实品牌设计师商品展览第三方角色，不提供真实认证课程商业安全或现实承诺/赌博。
 *   · RC590 在同一宿主 GBeatTrack 扩既有全局原创全年龄手作风 origami（折纸风铃·四季手帖，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense/brat/bulletin/pixel/steel/bauhaus/starship/origami十六选一）：新题「折纸风铃·四拍折笺」固定暖米和纸屏、两亮和纸栏、深靛判线、红鹤琥珀若竹藤紫四折纸色与分色符号；亮和纸靛蓝accent、暗深靛珊瑚accent，r6圆润纸笺/r8屏边1.8、tracking0.8、ROUNDED_RECTANGLE使r6生效；全18语自带、原创卡通红鹤蓝风铃不对应真实品牌设计师商品展览第三方角色/无真实认证课程商业安全或现实承诺赌博IP；复用原创sbagh_origami.png；纯展示不改玩法日志。
 *   · RC589 在同一宿主 GBeatTrack 扩既有全局原创虚构星航日志 starship（晨星号·翻牌航行日志，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense/brat/bulletin/pixel/steel/bauhaus/starship十五选一）：新题「晨星号·四拍航行」深空夜蓝/冰蓝仪表与晨星橙、导航青accent、圆润r10舱钟键与r8屏边1.6、tracking1.6、金玫青紫四星轨光；全18语自带、虚构晨星号不对应真实航天器任务机构公司天文台科研，无真实飞行导航科研指令或现实承诺、赌博第三方科幻IP；复用原创sbagh_starship.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
 *   · RC588 在同一宿主 GBeatTrack 扩既有全局原创几何现代极简 bauhaus（包豪斯极简·翻牌构成，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense/brat/bulletin/pixel/steel/bauhaus十四选一）：新题「包豪斯·四拍构成」固定暖米印刷纸屏、亮象牙栏、炭黑判线、朱红赭橙钴蓝孔雀青四油墨块与分色符号；浅象牙红/暗炭黑钴蓝黄UI、r0屏与键、tracking1.4、Normal使r0生效；全18语自带、仅一般几何现代灵感不对应真实院校品牌艺术家具体作品；复用原创sbagh_bauhaus.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
 *   · RC587 在同一宿主 GBeatTrack 扩既有全局原创全年龄虚构工业卡通风 steel（实干工业·滚木钢铁厂，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense/brat/bulletin/pixel/steel十三选一）：新题「滚木钢铁厂·四拍开工」深钢蓝/旧工单米色/警示橙与四色火花、r2铆钉键与r6炉膛屏、tracking1.2、Normal使r2圆角生效；全18语自带，虚构厂不对应真实企业机构认证安全标准，虚拟产量螺丝仅游戏内比喻；复用原创sbagh_steel.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
 *   · RC586 在同一宿主 GBeatTrack 扩既有全局原创全年龄 pixel（霓虹像素街机，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense/brat/bulletin/pixel十二选一）：新题「像素街机·四键通关」夜街机靛/薰衣草纸、电光紫与荧绿高光、方正r0胶囊/按钮与r2屏边2.0、tracking1.0、四色像素光点；全18语自带；虚拟游戏币仅游戏内三次机会，无真钱购买/抽奖/赌博/兑换/第三方IP品牌角色；复用原创sbagh_pixel.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
 *   · RC585 在同一宿主 GBeatTrack 扩既有全局原创虚构戏仿 bulletin（共享名「滚木政府·红头通报」，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense/brat/bulletin十一选一）：新题「整活通报·四拍到齐」旧稿纸米黄/朱红抬头、四色档案印泥、r4纸片与r8板、正体tracking1.0；全18语自带每语明确纯属戏仿/虚构声明，不冒充真实机关公文；复用原创sbagh_bulletin.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
 *   · RC584 在同一宿主 GBeatTrack 扩既有全局原创PG-13成年轻松斗嘴风 brat（共享名「雌小鬼·杂鱼挑逗」；RC695去除展示名/说明的年龄标注；standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense/brat十选一）：节奏技能傲娇嘴硬新题「雌小鬼·杂鱼节拍」黑樱桃苏打夜/草莓牛奶纸与四色霓虹糖果轨，r14弹润、斜体标签、规范规则与日志；无性化下流或真人辱骂；全18语自带、复用原创sbagh_brat.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
 *   · RC580 在同一宿主 GBeatTrack 扩既有全局原创全龄无厘头风格 nonsense（共享名「废话文学」，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid/nonsense九选一）：轻松自嘲同义反复新题「废话文学·四拍如约而至」靛蓝稿纸与低饱和粉彩四轨；规则正文保持规范清晰；全18语自带、复用原创sbagh_nonsense.png；纯展示不改谱面/判定/计分/生命/BEAT日志。
 *   · RC579 在同一宿主 GBeatTrack 扩既有全局原创全龄风格 maid（共享名「猫娘女仆·茶歇对弈」，standard/tide/diner/chuuni/cyber/jungle/jianghu/maid八选一）：节奏专属新题「猫娘女仆·四拍茶铃」粉奶霜莓果可可午茶会，四色糖露落向香草奶油判线，轻敲草莓/抹茶/弹珠汽水/薰衣草奶铃杯接甜拍，三枚猫爪糖守场；全18语自带、复用原创sbagh_maid.png；纯展示层不改谱面/判定/计分/生命/BEAT日志。
 *   · RC577 在同一宿主 GBeatTrack 扩展既有全局原创古风风格 jianghu（共享名「古风江湖」，standard/tide/diner/chuuni/cyber/jungle/jianghu七选一）：节奏专属新题「古风江湖·四音落墨」松烟琴亭中四色灵墨沿玉弦落向描金判音线，轻叩朱砂/青玉/石青/紫藤四枚玉磬接音，三盏心灯守夜；全18语自带、复用原创sbagh_jianghu.png；仍纯展示层，不改谱面、判定、计分、生命、BEAT日志。
 *   · RC574 在第五宿主 GBeatTrack 节奏轨道扩展既有全局原创风格 jungle（「雨林手记·绿野寻踪」，standard/tide/diner/chuuni/cyber/jungle六选一）：节奏专属新题「雨林手记·四叶雨鼓」四色雨珠沿露水藤轨滑落，跟林间节拍轻敲同色叶鼓接雨音，三盏萤火守夜；全18语自带、复用原创sbagh_jungle.png；仍纯展示层，不改四轨谱面、判定、计分、生命、BEAT日志。
 *   · RC573 在第四宿主 OneLine 一笔画扩展既有全局原创风格 tide（「潮汐手记·灯塔守夜」，standard/diner/cyber/tide）：专属新题「潮汐手记·一线拾光」从亮起的海玻璃起点一笔串完所有夜潮线；全18语自带、复用sbagh_tide.png；仍纯展示层，不改Euler生成、相邻未用边判定、撤销、通关、计分、日志。
 *   · RC572 在第四宿主 OneLine 一笔画扩展既有全局原创风格 cyber（「赛博·霓虹协议」，standard/diner/cyber）：专属新题「霓虹线迹·一笔通路」从亮起信号起点一笔接通整张霓虹电路；全18语自带、复用sbagh_cyber.png；仍纯展示层，不改Euler生成、相邻未用边判定、撤销、通关、日志。
 */
import { ProgressStore } from './ProgressStore';

export class GameStyle {
  static readonly DEFAULT: string = 'standard';

  /** 该游戏开放的全部风格包 ID（顺序即选择器展示顺序；standard 永远第一且默认） */
  static ids(gameId: string): string[] {
    if (gameId === 'bagh_chal') {
      return ['standard', 'brat', 'nonsense', 'chibi', 'chuuni', 'jianghu', 'cyber', 'maid', 'buzz', 'bulletin', 'jungle', 'tide', 'diner', 'origami'];
    }
    if (gameId === 'whac') {
      return ['standard', 'brat', 'nonsense', 'chibi', 'bulletin', 'chuuni', 'jianghu', 'cyber', 'maid', 'buzz', 'jungle', 'tide', 'diner', 'origami'];
    }
    if (gameId === 'memory') {
      return ['standard', 'brat', 'nonsense', 'chibi', 'bulletin', 'steel', 'anime', 'pixel', 'abyss', 'detective', 'bauhaus', 'starship', 'fairytale', 'steampunk', 'origami', 'inkwash', 'diner', 'jungle', 'tide'];
    }
    if (gameId === 'one_line') {
      return ['standard', 'diner', 'cyber', 'tide', 'maid', 'jianghu', 'buzz', 'nonsense', 'jungle', 'chibi', 'origami'];
    }
    if (gameId === 'beat_track') {
      return ['standard', 'tide', 'diner', 'chuuni', 'cyber', 'jungle', 'jianghu', 'maid', 'nonsense', 'brat', 'bulletin', 'pixel', 'steel', 'bauhaus', 'starship', 'origami'];
    }
    return ['standard'];
  }

  /** AppStorage / preferences 的 key（每游戏独立记忆） */
  static key(gameId: string): string {
    return 'style_' + gameId;
  }

  /** 归一：未知 ID 或未开放该游戏 → standard */
  static normalize(gameId: string, id: string): string {
    const arr: string[] = GameStyle.ids(gameId);
    for (let i = 0; i < arr.length; i++) {
      if (arr[i] === id) {
        return id;
      }
    }
    return GameStyle.DEFAULT;
  }

  /** 当前生效的风格包（读 AppStorage；未设置/损坏 → standard） */
  static of(gameId: string): string {
    const raw: string = AppStorage.get<string>(GameStyle.key(gameId)) ?? '';
    return GameStyle.normalize(gameId, raw !== '' ? raw : GameStyle.DEFAULT);
  }

  /** 切换并持久化；只改动展示层选择，不触发任何玩法状态变化 */
  static set(gameId: string, id: string): void {
    const v: string = GameStyle.normalize(gameId, id);
    AppStorage.setOrCreate(GameStyle.key(gameId), v);
    ProgressStore.saveStyle(gameId, v);
    console.info('STYLEPACK game=' + gameId + ' pack=' + v);
  }
}

/**
 * RC694：豆包CLI生成的24套原创风格场景主插画（assets/doubao-style-art，1024×1024原图）。
 * 仅展示层资源映射：未知/未上线ID回落standard场景，不参与规则、AI、计分、日志或风格持久化。
 */
export class StyleSceneArt {
  static of(pid: string): Resource {
    if (pid === 'brat') { return $r('app.media.style_scene_brat'); }
    if (pid === 'nonsense') { return $r('app.media.style_scene_nonsense'); }
    if (pid === 'chibi') { return $r('app.media.style_scene_chibi'); }
    if (pid === 'chuuni') { return $r('app.media.style_scene_chuuni'); }
    if (pid === 'jianghu') { return $r('app.media.style_scene_jianghu'); }
    if (pid === 'cyber') { return $r('app.media.style_scene_cyber'); }
    if (pid === 'maid') { return $r('app.media.style_scene_maid'); }
    if (pid === 'buzz') { return $r('app.media.style_scene_buzz'); }
    if (pid === 'bulletin') { return $r('app.media.style_scene_bulletin'); }
    if (pid === 'jungle') { return $r('app.media.style_scene_jungle'); }
    if (pid === 'origami') { return $r('app.media.style_scene_origami'); }
    if (pid === 'tide') { return $r('app.media.style_scene_tide'); }
    if (pid === 'diner') { return $r('app.media.style_scene_diner'); }
    if (pid === 'steel') { return $r('app.media.style_scene_steel'); }
    if (pid === 'anime') { return $r('app.media.style_scene_anime'); }
    if (pid === 'pixel') { return $r('app.media.style_scene_pixel'); }
    if (pid === 'abyss') { return $r('app.media.style_scene_abyss'); }
    if (pid === 'detective') { return $r('app.media.style_scene_detective'); }
    if (pid === 'bauhaus') { return $r('app.media.style_scene_bauhaus'); }
    if (pid === 'fairytale') { return $r('app.media.style_scene_fairytale'); }
    if (pid === 'starship') { return $r('app.media.style_scene_starship'); }
    if (pid === 'inkwash') { return $r('app.media.style_scene_inkwash'); }
    if (pid === 'steampunk') { return $r('app.media.style_scene_steampunk'); }
    return $r('app.media.style_scene_standard');
  }
}
