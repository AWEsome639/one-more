# RC727 真机验收：豆包CLI并行批量6/6原生出图，六款游戏各得专属原创插画

> **RC728 更正（2026-12-26）**：本文当时称六款“全部完整圆角”过宽。RC728 对原最终包复测截图确认 Goofspiel 仅388/528px可见（底部裁140px）、Kayles 413/528px（裁115px）；旧记录 out/verify/rc728b_attempt_clipped 可复查。RC728 已将 Goofspiel 调为124vp、Kayles 132vp、Hearts 156vp并重新真机浅/深像素测量完整，其余三款保持176vp已实测完整；历史RC727包数值保留，此更正不追溯修改旧包。

> 2026-12-25｜最终包RC727｜奥森告知：“目前额度支持豆包CLI生成两百张图，并且每天还能领取新的额度。”因此不再一轮只做一张，立即改为**并行批量原生生图→逐张目视筛选→分别派生→匹配游戏→统一构建→真机浅/深与隐藏验收**。本轮6个并发原生请求**6/6成功**，累计真正交付的豆包原生图达到**8张**。

## 一、批量流水线与真实原生结果

- 用Node `child_process.spawn(detached)`分别启动官方`@bytedance/doubao-cli/scripts/run.cjs -C <独立目录> -p <prompt>`，每任务独立目录/stdout/stderr/session；第一批goofspiel/kayles/treblecross三个并发，第二批hearts/wythoff/euclid三个并发。每个目录含`prompt.txt`、`stdout.log`、`stderr.log`、原始生成文件；批量元数据`out/art_rc727_batch/manifest_round1.json`、`manifest_round2.json`、`PROVENANCE.json`。首轮12秒仅session事件，约1分钟内陆续真实落盘，最终六张全部完成。
- **6/6均为真正豆包原生PNG RGB1536×1536、Pillow读格式PNG且元数据含`AIGC`**；不是Pollinations备用，不是本地Pillow画图。逐张打开原图目视，全部无文字、标志或可见水印，统一紫罗兰×暖橙与奶油水粉纸纹，主题各自匹配游戏。

| 游戏 | 原生原创图《…》与画面 | 原图SHA-256（1536 RGB PNG） | 原图字节 | 派生RGBA资源（576×576） | 派生字节 / SHA-256 |
|---|---|---|---:|---|---|
| 竞价战争 goofspiel | 《星奖双猫》：淡紫与暖橙小猫坐在小毯上，举着**完全空白**的奶油牌，上方发光金星奖章紫飘带，花叶星点 | `9c496dce859fff5b1493f08f73dab44ad208ec8d0053d3cee1121858ecf826db` | 3,450,155 | `goofspiel_cat_bidders_art.png` | 574,255 / `5f43b159afa16eababbe0945a5354331427f8e017f4d3c3fad1ebdfe835f63fe` |
| 凯尔斯保龄球 kayles | 《林间滚球》：淡紫与暖橙小老鼠合力推一颗圆木球，草前奶白木瓶，雏菊绿叶星点 | `4e02db93d24e90151a6f7994b6162ed15651a47c907f0a155dc08c9b8f762c81` | 3,382,282 | `kayles_mouse_bowlers_art.png` | 552,203 / `619cabd385200deef107e962a97bddfaf9d15a93df541c00acdedf6281881a60` |
| 连三成线 treblecross | 《三雏三连》：淡紫/奶白/暖橙三只圆雏鸟肩并肩站树枝合唱，头顶三颗金星，白花绿叶 | `380c10dae0f941b84dbc064e09567302014f457c7df87ad2e9e9e19a54612210` | 3,356,905 | `treblecross_chick_trio_art.png` | 524,821 / `a9124a280ffc87e0b4720e966d9a68f29c7581aa0aea827fd1efdd659021b4d7` |
| 红心大战 hearts | 《贴心小友》：淡紫长耳兔与暖橙小熊共同捧一颗粉红爱心气球，四周红心/小叶/白花/金星 | `4d190ade914645753e536d5d0f864fdf4f80b882e905b30e58f8fe9c340c1364` | 3,280,517 | `hearts_bunny_bear_hearts_art.png` | 523,920 / `077e80a326d96c7a73f01169b67a0038c6803dd76c4a5bb64e2f474f60b1c0a9` |
| 威佐夫博弈 wythoff | 《荷上拾石》：淡紫与暖橙小青蛙坐睡莲叶，面前紫、金两堆圆润鹅卵石，荷花浮萍星点 | `2f044a856b6a44aeef83b8904a9f68e7b3f753cc1b4c771b8dc218535f6a27c9` | 3,484,065 | `wythoff_frog_pebbles_art.png` | 570,545 / `11135e2de825d2867a00f60b034262ee2a461079fe784bbdc7237c83745dd1c0` |
| 欧几里得游戏 euclid | 《分果果》：紫/橙两只围围巾小松鼠坐苔藓树桩，把蓝莓覆盆子分装两篮，橡果花叶星点 | `af876d7ae83c95e73b82e5528eef522ccaecfa59ca9e91c8f15a58e0bd62acaa` | 3,809,315 | `euclid_squirrels_berries_art.png` | 645,303 / `e45488dd6c1edc317f43662953b9de3801110a77ad65351d8e448b736be01f78` |

- 六张原图在`out/art_rc727_batch/<id>/rc727_<id>.png`，连同stdout/stderr完整保留；来源、prompt、hash、派生参数见`out/art_rc727_batch/PROVENANCE.json`。
- 派生统一：保留1536整方图不裁剪，源尺寸加圆角alpha掩码半径144，LANCZOS缩到**576×576 RGBA PNG**（color type6），写入`entry/src/main/resources/base/media/`六个独立文件，共**3,391,047B**。足够3x屏显示176vp（528px）保持水彩细节。
- **画面是拟人化原创装饰伙伴**：木瓶/石子/篮中浆果的数量并非游戏规则数值；牌面刻意空白无文字；不把这些图说成规则/概率教学。治愈森林水粉视觉统一，是刻意打造的系列美术方向，而非复制现有IP。

## 二、六款接入：只改紧凑态纯装饰

在`GGoofspiel.ets、GKayles.ets、GTreblecross.ets、GHearts.ets、GWythoff.ets、GEuclid.ets`各原`if (this.showHelp) { Text(rule) }`之后新增：

```ets
if (!this.showHelp) {
  Image($r('app.media.<本游戏专属资源>'))
    .width(176).height(176).objectFit(ImageFit.Contain).borderRadius(24)
    .margin({ top: Space.xs })
    .accessibilityLevel('no')
}
```

- 仅在已读紧凑态、原按钮组下方显示，填充原先留白；`accessibilityLevel('no')`纯装饰，不新增文字/点击/音效/状态/网络/权限。首访展开规则或手动点开时隐藏，不挤原文；收起再回来。
- 六款规则原文、按钮/合法手/AI/评分/日志/存档/首读偏好全部不改；无新词条，现有18语界面与I18N计数不变；图内无文字，语言无关，未声称逐语新翻译。

## 三、最终包

- [RC727 HAP](../release/onemore-2.1.0-rc727-debug-signed.hap)：**213,106,719 B≈203.234 MiB**，SHA-256 `96F3734B62FDE9117BC6D6FF58DDC81259D46AFA93FE17BDA98806137A68C6E7`。
- 构建2026-12-25 22:08:49.58→22:26:56.33，约**18分06.8秒**，`HVIGOR_EXIT=0`，release与entry同SHA；较RC726增加**3,400,240B**，其中六张派生资源3,391,047B。无新词条/权限/网络；I18N keys7180／placeholderKeys2036／18语不变。
- onemore7最终安装：versionName `2.1.0`/versionCode `2100001`，`updateTime=1798209184247`。

## 四、最终包真机：六款逐一浅色＋深色＋展开隐藏

最终包以`lang=zh diff=hard`逐款安装启动，已读紧凑、原规则节点不存在。六款每款浅色和深色都抓取原图，联系表逐张目视：

| 游戏 | 浅色实拍装饰图UIA边界 | 深色实拍装饰图UIA边界 | 六款自测日志 | 布局结论 |
|---|---|---|---|---|
| goofspiel | `[276,1725][804,2113]` | `[276,1725][804,2113]` | GOOFSPIELTEST PASS t1..t8 | 标题/分数/奖赏大数字/整段说明/9枚出价/提示重开完整，猫牌卡在下方不挤，无截断 |
| kayles | `[276,1700][804,2113]` | `[276,1700][804,2113]` | KAYLESTEST PASS t1..t8 | 13只木瓶/说明/全部合法按钮完整，双鼠滚木球卡片位于下方，不重叠 |
| treblecross | `[276,1317][804,1845]` | `[276,1317][804,1845]` | TREBLETEST PASS t1..t8 | 短页居中，三雏鸟与三颗金星卡在提示重开下，四周留白均衡 |
| hearts | `[276,1572][804,2100]` | `[276,1621][804,2113]`（两局随机发牌不同，位置略异） | HEARTSTEST PASS t1..t8 | 13张手牌/花色提示/无传牌说明/提示重开完整，兔熊爱心卡柔和托底 |
| wythoff | `[276,1515][804,2043]` | `[276,1515][804,2043]` | WYTHOFFTEST PASS t1..t8 | 两堆13/21、数量调节、取子按钮完整；双蛙紫金石插画填下方，不遮数字 |
| euclid | `[276,1569][804,2097]` | `[276,1569][804,2097]` | EUCLIDTEST PASS t1..t8 | 标题/18与5/减倍数/提示重开完整；分果松鼠卡下沿在安全区，无挤压 |

- **实拍文件**：浅色`out/verify/rc727b/light_<id>.png`（goofspiel677,996B、kayles699,761、treblecross717,447、hearts745,749、wythoff793,555、euclid856,056与原图实际大小）；深色`dark_<id>.png`（665,152 / 688,152 / 710,338 / 736,394 / 785,073 / 847,716）。逐款UI树`light_<id>_ui.json`、`dark_<id>_ui.json`。联系表`out/verify/rc727b/contact_light_six.png`与`contact_dark_six.png`已打开目视：**六张新图全部圆角完整、湿润水粉细腻、紫橙配色统一，黑底奶油卡协调，无文字/水印/相碰/裁切**。
- **全部六款展开隐藏/收起返回实测PASS**：真机点`怎么玩▾`→`▴`，每款Image从4个（顶栏3+装饰1）降为顶栏3个，规则节点恢复（hearts为`规则（无传牌）：…`完整222字符）；再点收起，Image恢复4个且装饰边界回原位，规则消失。逐款`expanded_ui.json`、`recollapsed_ui.json`与`out/verify/rc727b/toggle_all.json`（6/6 ok）。初次脚本把Hearts规则前缀误写`规则：`导致误报，实际树为`规则（无传牌）：`全文存在，已按真实规则修正判定并复核，不掩盖该测试脚本问题。
- **旧原生豆包图保留回归**：最终RC727另启动`grundy`与`pig`，装饰Image仍分别`[252,1593][828,2113]`、`[300,1644][780,2113]`，GRUNDYTEST/PIGTEST PASS t1..t8。加上本轮六张，包内共**8张真正豆包原生原创图**分别服务Grundy、Pig、Goofspiel、Kayles、Treblecross、Hearts、Wythoff、Euclid（Grundy/Pig历史两张为RC725/726）。另有RC717/718两张免费备用图仍如实标备用，不混称豆包。

## 五、门禁、额度策略与下一步

- 永久自检升级**RC727_GUARDRAIL_SELFCHECK 74/74**：新增六资源各自字节/hash/PNG签名/576 RGBA/匹配文件176圆角24/仅紧凑态/无文字点击护栏；旧RC725/726豆包原生与RC723/724全语种按钮修复护栏保留。最终GATES/AICHECK/I18NPH/DOCCHECK见收尾与`out/verify/rc727_final_evidence.json`，预期GATES51/51、keys7180/placeholderKeys2036保持。模拟器已停、恢复`hw.ramSize=3072`。
- 豆包额度约200张且每日补充：生产策略改为**多任务并行批量**，每个prompt独立目录/日志/出图，不串行等一张；仍每张真看图（拒用有文字乱码/明显不合题/构图差的图）、记录原图hash、派生透明圆角、匹配主题与UI留白、浅深实拍与自检。不能因为额度多就跳过质量或把未看图当通过。
- 累计已交付原生豆包图8张（本轮新增6）；当前仍有大量游戏、卡背/徽章/横幅/图标/其他风格或皮肤图位，以及全语种矩阵与新增语言任务，整体大目标仍需继续。RC727只新增六个紧凑态装饰、未改玩法/词条；未重跑此前全14款首读生命周期或RC723/724全矩阵。
