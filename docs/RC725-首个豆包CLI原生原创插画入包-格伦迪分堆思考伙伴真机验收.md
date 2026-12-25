# RC725 真机验收：豆包CLI恢复生图，首个原生原创插画真实入包

> **RC728 更正（2026-12-26）**：本文当时按 UIA/缩略联系表判断“完整圆角”过宽。RC728 最终包原尺寸复测 `out/verify/rc728b_attempt_clipped`发现本图底部约56px被 Scroll 视口裁切（可见520/576px）。RC728 已改为168×168vp并重新真机浅/深像素测量完整（504px，底边2097<2113）；历史RC725包数值与记录保留，此更正不追溯修改旧包。

> 2026-12-25｜最终包RC725｜回应奥森“积分充足/过剩，能用图处多用豆包CLI原创图放进游戏”的长期指令：**本轮豆包官方CLI不再返回`710022004`，实际生成并保存原创PNG，已成为游戏中真实显示的素材。这是首个豆包原生作品，不是Pollinations备用，也不是本地Pillow绘图。**

## 一、从持续限流到真正出图：必须如实记录的转折

- RC714–RC724历次豆包CLI请求均真实返回`Too many requests (error code 710022004)`、零文件；RC717/718交付的两张插画是透明标注的Pollinations FLUX备用，从未冒充豆包。历史失败记录保留，不追认成豆包作品。
- RC1725先按官方入口实际请求（`node run.cjs -C D:\work\out\art_rc725 -p <prompt>`）。第一次等待45秒超时，stdout/stderr出现`{"type":"session","session_id":"38462006318930946"}`且尚无文件——不是立即限流，也不把超时冒充成功。
- **第二次延长等待并落盘日志**：约**61秒**、退出码**0**，stdout返回文件路径与尺寸，stderr为`{"type":"session","session_id":"38462038245486594"}`，工作目录真实出现`rc725_original.png`。完整转录在`out/doubao_rc725_stage2_stdout.txt`、`out/doubao_rc725_stage2_stderr.txt`，过程记录`out/free_image_rc725_attempt.json`。

### 原始生成文件（未裁剪）

- `out/art_rc725/rc725_original.png`：**真PNG RGB**（magic `89504e470d0a1a0a`，Pillow确认format PNG mode RGB），**1536×1536**，**3,505,155B**，SHA-256 `155a22baba8b0a46194ef708e20d93124726a87e7eb0ee4a11d7cc41d41312ae`；PNG元数据含`AIGC`键。
- 请求prompt：一只圆滚滚的紫色小猫头鹰和橙色小狐狸并排玩九宫格棋，小星星与绿叶环绕，奶油白干净背景，无任何文字字母数字水印商标或现有动漫角色；主体居中留白，要求只回复路径和像素。
- **实际看图**：紫罗兰色水粉猫头鹰与暖橙色小狐狸，围坐一只木色棋子盘，盘面棋子有奶油/深棕、星形/旋涡/同心圆纹样，四周绿叶、小花与淡金星点，奶油水粉底带纸纹。配色正对应用紫罗兰与琥珀；无任何可读文字、字母、数字、标志或可见水印，画风统一、主体清晰、边缘留白充足。盘子并非严格几何九宫格，属于原创动物棋友形象；**明确作为格伦迪分堆的思考伙伴装饰，不声称它解释石子拆分规则**。

## 二、派生进包资源（不改源图，完整方图保留）

- 由Pillow对1536原图加圆角alpha掩码（源尺寸半径144），LANCZOS缩至**600×600 RGBA PNG**，无需裁水印（原图已无可见水印、无文字）。
- 游戏资源`entry/src/main/resources/base/media/grundy_strategy_friends_art.png`：**641,201B**，SHA-256 `696cc01d0be97dfd3add0ebaf3f2d0031a83242c9a8018235cddf32293e0208e`，PNG 600×600 RGBA。600px在3x屏显示192vp足够清晰，不浪费4GB预算也不牺牲观感。
- 来源、prompt、原图/派生hash、处理步骤、CLI记录完整保存在`out/art_rc725/PROVENANCE.json`；原始1536 PNG原样保留可复核。

## 三、UI接入：只做紧凑态纯装饰

`GGrundy.build`在原操作按钮和规则条件之后新增：

```ets
if (!this.showHelp) {
  Image($r('app.media.grundy_strategy_friends_art'))
    .width(192).height(192).objectFit(ImageFit.Contain).borderRadius(26)
    .margin({ top: Space.xs })
    .accessibilityLevel('no')
}
```

- 仅已读紧凑态`!showHelp`显示，位于提示/重开按钮下方，利用原先大片留白；圆角26、RGBA alpha透明圆角与奶油底在浅色/深色都成立。`accessibilityLevel('no')`纯装饰，无文字、点击、音效、状态或网络；首次展开规则或手动点开规则时隐藏，不挤冗长规则、不改变按钮高度或位置逻辑。
- 未新增任何词条：界面仍用既有全18语字符串，标题/规则/提示/重开均未动；无新权限/网络/SDK。图像内无文字因此语言无关，不伪造图内本地化问题；当前支持的18语保持不变。

## 四、最终包与真机验收

- [RC725 HAP](../release/onemore-2.1.0-rc725-debug-signed.hap)：**209,289,964 B≈199.594 MiB**，SHA-256 `5D190191813AB693ADF8DA709FD13FAFD5C42A63384E65449BDCE799551EFB81`。
- 构建2026-12-25 20:57:13.18→21:15:21.67，约**18分08.5秒**，`HVIGOR_EXIT=0`，release与entry同SHA；较RC724增加**650,011B**，其中新派生RGBA资源641,201B，其余为包封装差。无新词条/权限/网络，I18N keys7180／placeholderKeys2036／18语不变。
- onemore7安装最终包：versionName `2.1.0`/versionCode `2100001`，`updateTime=1798204762487`。

### 中文浅色：插画真实显示、不挤操作

- 真机启动最终包`gameId=grundy lang=zh theme=light diff=hard`；已读紧凑态日志`RULESINTRO game=grundy plays=0 introSeen=true showHelp=false`，`GRUNDYTEST self=PASS t1..t8`。
- UIA真实装饰Image节点`[252,1593][828,2113]`，576px=192vp；截图`out/verify/rc725_grundy_zh_light_doubao_art.png`（873,936B）目视：标题/已走手数/回合/怎么玩▾、20堆、SG XOR、即时说明、九枚合法拆分按钮、提示(1)/重开全部完整且未被插画挤动；水粉猫头鹰与小狐狸圆角卡片在按钮下居中，无文字/水印、无截断、无重叠。

### 展开规则时隐藏、收起后回来

- 最终包真实点`怎么玩▾`→`怎么玩▴`：长规则节点恢复，Image节点只剩顶栏三个小图标，装饰图消失；实拍`out/verify/rc725_grundy_zh_light_expanded_no_art.png`（457,130B），展开树存`out/verify/rc725_expanded_ui.json`。证明插画不会挤占首访长规则。
- 再点收起→`怎么玩▾`，规则节点消失，装饰Image回到`[252,1593][828,2113]`；`out/verify/rc725_recollapsed_ui.json`。RC720已读收起逻辑保持。

### 中文深色：奶油画卡与深色界面协调

- 真机最终包`theme=dark`：日志`THEMEDBG game=grundy dark=true forcedTheme=dark`、`RULESINTRO … introSeen=true showHelp=false`、`GRUNDYTEST PASS t1..t8`；Image同样`[252,1593][828,2113]`。
- 截图`out/verify/rc725_grundy_zh_dark_doubao_art.png`（861,110B）目视：黑底上奶油水粉画卡圆角干净、对比清晰，琥珀/紫罗兰控件与插画呼应，无文字遮挡/触底。总证`out/verify/rc725_final_evidence.json`。

## 五、门禁、边界与后续

- 永久自检升级**RC725_GUARDRAIL_SELFCHECK 72/72**：新增豆包原生资源hash/600尺寸/PNG签名、GGrundy唯一引用/192圆角/无交互/仅紧凑态显示护栏；RC720首读、RC723按钮fit、RC724吹牛骰两行等旧护栏全部保留。最终GATES/AICHECK/I18NPH/DOCCHECK见收尾，预期GATES51/51、keys7180/placeholderKeys2036不变；模拟器已停并恢复`hw.ramSize=3072`。
- **里程碑诚实口径**：首个豆包CLI原生原创图已真实交付并显示。RC717/718两张仍是历史备用，不改为豆包；也没有把本次星点/纹样说成严格规则示意。
- 目前只给格伦迪分堆紧凑态新加这一张豆包图；文本无字所以不逐语重拍其他语言，中文浅/深色是实拍范围。其他游戏/风格/留白、更多豆包图（图标、横幅、卡背、徽章等）仍可继续用刚恢复的CLI扩产，每张需看图、来源记录、真机复核。
- RC725代码包含HEAD的RC723/724界面修复，本轮只重测本次豆包图与触发隐藏；未重跑RC723全18语按钮矩阵或RC720全14款首读生命周期（均未改）。豆包额度和条款仍按奥森授权；若再遇限流继续诚实记录，不拿备用图冒名。
